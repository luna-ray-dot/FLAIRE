import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

const db = admin.firestore();

// ============================================================================
// ESCROW AUTO-RELEASE SYSTEM
// ============================================================================

/**
 * Automatically release escrow funds after 7-day review period
 * Runs every hour to check for expired escrow transactions
 */
export const autoReleaseEscrow = functions.pubsub
  .schedule('every 1 hours')
  .timeZone('UTC')
  .onRun(async (context) => {
    const now = admin.firestore.Timestamp.now();
    
    console.log('🔄 Starting escrow auto-release check...');
    
    try {
      // Find all escrow transactions that are held and past review period
      const snapshot = await db.collection('escrow_transactions')
        .where('status', '==', 'held')
        .where('reviewPeriodEnds', '<=', now)
        .get();
      
      if (snapshot.empty) {
        console.log('✅ No escrows to release');
        return null;
      }
      
      console.log(`📦 Found ${snapshot.size} escrow(s) to release`);
      
      // Process each escrow transaction
      const releasePromises = snapshot.docs.map(doc => 
        releaseEscrowTransaction(doc.id, doc.data())
      );
      
      const results = await Promise.allSettled(releasePromises);
      
      // Count successes and failures
      const successes = results.filter(r => r.status === 'fulfilled').length;
      const failures = results.filter(r => r.status === 'rejected').length;
      
      console.log(`✅ Released ${successes} escrow(s), ${failures} failed`);
      
      return { released: successes, failed: failures };
      
    } catch (error) {
      console.error('❌ Error in autoReleaseEscrow:', error);
      throw error;
    }
  });

/**
 * Release a single escrow transaction
 */
async function releaseEscrowTransaction(
  escrowId: string, 
  escrowData: admin.firestore.DocumentData
): Promise<void> {
  try {
    console.log(`💰 Releasing escrow: ${escrowId}`);
    
    const { buyerId, itemId, amount } = escrowData;
    
    // Use transaction for atomicity
    await db.runTransaction(async (transaction) => {
      // Get item to find seller
      const itemDoc = await transaction.get(
        db.collection('marketplace_items').doc(itemId)
      );
      
      if (!itemDoc.exists) {
        throw new Error(`Item ${itemId} not found`);
      }
      
      const itemData = itemDoc.data()!;
      const sellerId = itemData.creatorId;
      
      // Update escrow status
      transaction.update(db.collection('escrow_transactions').doc(escrowId), {
        status: 'released',
        releasedAt: admin.firestore.FieldValue.serverTimestamp(),
        releaseMethod: 'auto', // auto vs manual (buyer confirmed)
      });
      
      // Release LP from buyer's escrow hold
      transaction.update(db.collection('users').doc(buyerId), {
        lpHeldInEscrow: admin.firestore.FieldValue.increment(-amount),
      });
      
      // Transfer LP to seller
      transaction.update(db.collection('users').doc(sellerId), {
        learningPoints: admin.firestore.FieldValue.increment(amount),
      });
      
      // Confirm access (change from temporary to confirmed)
      const accessDocId = `${buyerId}_${itemId}`;
      transaction.update(db.collection('marketplace_access').doc(accessDocId), {
        status: 'confirmed',
        confirmedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      console.log(`✅ Escrow ${escrowId} released: ${amount} LP to ${sellerId}`);
    });
    
  } catch (error) {
    console.error(`❌ Failed to release escrow ${escrowId}:`, error);
    throw error;
  }
}

// ============================================================================
// PLAGIARISM MONITORING SYSTEM
// ============================================================================

/**
 * Monitor new marketplace items for plagiarism
 * Triggered when an item's status changes to 'approved'
 */
export const onItemApproved = functions.firestore
  .document('marketplace_items/{itemId}')
  .onUpdate(async (change, context) => {
    const itemId = context.params.itemId;
    const newData = change.after.data();
    const oldData = change.before.data();
    
    // Only trigger if status changed to approved
    if (oldData.status !== 'approved' && newData.status === 'approved') {
      console.log(`🔍 Item approved, starting plagiarism check: ${itemId}`);
      
      try {
        await monitorNewUpload(itemId, newData);
        console.log(`✅ Plagiarism check complete: ${itemId}`);
      } catch (error) {
        console.error(`❌ Plagiarism check failed for ${itemId}:`, error);
        // Don't throw - we don't want to block the approval
      }
    }
    
    return null;
  });

/**
 * Check new item against existing content for plagiarism
 */
async function monitorNewUpload(
  itemId: string, 
  itemData: admin.firestore.DocumentData
): Promise<void> {
  const { contentHash, subject, type, createdAt } = itemData;
  
  if (!contentHash) {
    console.log(`⚠️ No content hash for item ${itemId}, skipping`);
    return;
  }
  
  // Get all existing items with same subject and type (excluding this one)
  const existingItems = await db.collection('marketplace_items')
    .where('subject', '==', subject)
    .where('type', '==', type)
    .where('status', 'in', ['approved', 'pending'])
    .get();
  
  const newItemCreatedAt = createdAt.toDate();
  
  // Check each existing item
  for (const existingDoc of existingItems.docs) {
    if (existingDoc.id === itemId) continue; // Skip self
    
    const existingData = existingDoc.data();
    const existingCreatedAt = existingData.createdAt.toDate();
    
    // Only check items uploaded BEFORE this one
    if (existingCreatedAt > newItemCreatedAt) continue;
    
    const existingHash = existingData.contentHash;
    if (!existingHash) continue;
    
    // Calculate similarity
    const similarity = calculateHashSimilarity(contentHash, existingHash);
    
    if (similarity > 0.80) {
      console.log(`🚨 High similarity detected: ${itemId} vs ${existingDoc.id} (${similarity.toFixed(2)})`);
      
      // Flag for review
      await flagPlagiarismSuspicion({
        suspectedItemId: itemId,
        originalItemId: existingDoc.id,
        similarityScore: similarity,
        detectionMethod: 'continuous_monitoring',
      });
    }
  }
  
  // Record that monitoring was completed
  await db.collection('marketplace_items').doc(itemId).update({
    lastPlagiarismCheck: admin.firestore.FieldValue.serverTimestamp(),
    plagiarismMonitored: true,
  });
}

/**
 * Calculate similarity between two content hashes
 */
function calculateHashSimilarity(hash1: string, hash2: string): number {
  if (hash1 === hash2) return 1.0;
  
  // Simple character-based similarity
  let matches = 0;
  const minLength = Math.min(hash1.length, hash2.length);
  
  for (let i = 0; i < minLength; i++) {
    if (hash1[i] === hash2[i]) matches++;
  }
  
  return matches / minLength;
}

/**
 * Flag potential plagiarism for admin review
 */
async function flagPlagiarismSuspicion(params: {
  suspectedItemId: string;
  originalItemId: string;
  similarityScore: number;
  detectionMethod: string;
}): Promise<void> {
  const { suspectedItemId, originalItemId, similarityScore, detectionMethod } = params;
  
  const flagId = `flag_${Date.now()}`;
  
  await db.collection('plagiarism_flags').doc(flagId).set({
    suspectedItemId,
    originalItemId,
    similarityScore,
    detectionMethod,
    status: 'pending',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    reviewedAt: null,
    reviewerNote: null,
    action: null,
  });
  
  // Temporarily suspend suspected item
  await db.collection('marketplace_items').doc(suspectedItemId).update({
    status: 'flagged',
    flaggedReason: `High similarity to existing content (${(similarityScore * 100).toFixed(0)}%)`,
    flaggedAt: admin.firestore.FieldValue.serverTimestamp(),
    plagiarismFlagId: flagId,
  });
  
  console.log(`🚩 Plagiarism flag created: ${flagId}`);
}

// ============================================================================
// CLEANUP TASKS
// ============================================================================

/**
 * Clean up expired rate limit records
 * Runs daily to keep the database clean
 */
export const cleanRateLimits = functions.pubsub
  .schedule('every 24 hours')
  .timeZone('UTC')
  .onRun(async (context) => {
    console.log('🧹 Starting rate limit cleanup...');
    
    try {
      // Rate limits expire after 1 hour
      const oneHourAgo = admin.firestore.Timestamp.fromDate(
        new Date(Date.now() - 60 * 60 * 1000)
      );
      
      const snapshot = await db.collection('social_rate_limits')
        .where('windowStart', '<', oneHourAgo)
        .get();
      
      if (snapshot.empty) {
        console.log('✅ No expired rate limits to clean');
        return null;
      }
      
      console.log(`🗑️ Deleting ${snapshot.size} expired rate limit record(s)`);
      
      // Delete in batches of 500 (Firestore limit)
      const batch = db.batch();
      snapshot.docs.forEach(doc => batch.delete(doc.ref));
      await batch.commit();
      
      console.log(`✅ Cleaned up ${snapshot.size} rate limit record(s)`);
      return { deleted: snapshot.size };
      
    } catch (error) {
      console.error('❌ Error cleaning rate limits:', error);
      throw error;
    }
  });

/**
 * Clean up old refund requests (after 90 days)
 * Keeps the database tidy
 */
export const cleanOldRefundRequests = functions.pubsub
  .schedule('every sunday 00:00')
  .timeZone('UTC')
  .onRun(async (context) => {
    console.log('🧹 Starting old refund request cleanup...');
    
    try {
      // Keep refund requests for 90 days
      const ninetyDaysAgo = admin.firestore.Timestamp.fromDate(
        new Date(Date.now() - 90 * 24 * 60 * 60 * 1000)
      );
      
      const snapshot = await db.collection('refund_requests')
        .where('status', 'in', ['approved', 'denied'])
        .where('processedAt', '<', ninetyDaysAgo)
        .get();
      
      if (snapshot.empty) {
        console.log('✅ No old refund requests to clean');
        return null;
      }
      
      console.log(`🗑️ Archiving ${snapshot.size} old refund request(s)`);
      
      // Move to archive collection instead of deleting
      const batch = db.batch();
      snapshot.docs.forEach(doc => {
        const archiveRef = db.collection('refund_requests_archive').doc(doc.id);
        batch.set(archiveRef, { ...doc.data(), archivedAt: admin.firestore.FieldValue.serverTimestamp() });
        batch.delete(doc.ref);
      });
      await batch.commit();
      
      console.log(`✅ Archived ${snapshot.size} refund request(s)`);
      return { archived: snapshot.size };
      
    } catch (error) {
      console.error('❌ Error cleaning refund requests:', error);
      throw error;
    }
  });

// ============================================================================
// MANUAL TRIGGER FUNCTIONS (for testing)
// ============================================================================

/**
 * Manually trigger escrow release check (for testing)
 */
export const manualReleaseEscrow = functions.https.onCall(async (data, context) => {
  // Verify admin
  if (!context.auth || !context.auth.token.admin) {
    throw new functions.https.HttpsError('permission-denied', 'Admin only');
  }
  
  const { escrowId } = data;
  
  if (!escrowId) {
    throw new functions.https.HttpsError('invalid-argument', 'escrowId required');
  }
  
  try {
    const escrowDoc = await db.collection('escrow_transactions').doc(escrowId).get();
    
    if (!escrowDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Escrow not found');
    }
    
    const escrowData = escrowDoc.data()!;
    
    if (escrowData.status !== 'held') {
      throw new functions.https.HttpsError('failed-precondition', `Escrow already ${escrowData.status}`);
    }
    
    await releaseEscrowTransaction(escrowId, escrowData);
    
    return { success: true, message: `Escrow ${escrowId} released` };
    
  } catch (error: any) {
    console.error('Error in manual release:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

/**
 * Manually trigger plagiarism check (for testing)
 */
export const manualPlagiarismCheck = functions.https.onCall(async (data, context) => {
  // Verify admin
  if (!context.auth || !context.auth.token.admin) {
    throw new functions.https.HttpsError('permission-denied', 'Admin only');
  }
  
  const { itemId } = data;
  
  if (!itemId) {
    throw new functions.https.HttpsError('invalid-argument', 'itemId required');
  }
  
  try {
    const itemDoc = await db.collection('marketplace_items').doc(itemId).get();
    
    if (!itemDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Item not found');
    }
    
    await monitorNewUpload(itemId, itemDoc.data()!);
    
    return { success: true, message: `Plagiarism check completed for ${itemId}` };
    
  } catch (error: any) {
    console.error('Error in manual plagiarism check:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});
