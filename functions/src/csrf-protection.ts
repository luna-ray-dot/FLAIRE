import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import * as crypto from 'crypto';

// Initialize Firestore if not already initialized
if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

/**
 * CSRF Token data interface
 */
interface CsrfToken {
  token: string;
  userId: string;
  sessionId: string;
  createdAt: admin.firestore.Timestamp;
  expiresAt: admin.firestore.Timestamp;
  used: boolean;
}

/**
 * Generate a new CSRF token
 * Called by clients when they need a fresh token
 */
export const generateCsrfToken = functions.https.onCall(async (data, context) => {
  // Ensure user is authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated to generate CSRF token'
    );
  }

  const userId = context.auth.uid;
  const sessionId = data.sessionId;

  if (!sessionId) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Session ID is required'
    );
  }

  try {
    // Generate random token
    const tokenBytes = crypto.randomBytes(32);
    const timestamp = Date.now();
    const tokenData = `${userId}:${sessionId}:${timestamp}:${tokenBytes.toString('base64')}`;
    const tokenHash = crypto.createHash('sha256').update(tokenData).digest('hex');

    // Token expires in 30 minutes
    const expiresAt = admin.firestore.Timestamp.fromDate(
      new Date(Date.now() + 30 * 60 * 1000)
    );

    // Store token in Firestore
    const tokenDoc: CsrfToken = {
      token: tokenHash,
      userId,
      sessionId,
      createdAt: admin.firestore.Timestamp.now(),
      expiresAt,
      used: false,
    };

    await db.collection('csrf_tokens').doc(tokenHash).set(tokenDoc);

    // Clean up old tokens for this session (keep only last 10)
    await cleanupOldTokens(userId, sessionId);

    console.log(`Generated CSRF token for user ${userId}`);

    return {
      token: tokenHash,
      expiresAt: expiresAt.toMillis(),
    };
  } catch (error) {
    console.error('Error generating CSRF token:', error);
    throw new functions.https.HttpsError(
      'internal',
      'Failed to generate CSRF token'
    );
  }
});

/**
 * Validate a CSRF token
 * Called by server-side functions to validate tokens
 */
export const validateCsrfToken = functions.https.onCall(async (data, context) => {
  // Ensure user is authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const { token, sessionId, consumeToken = true } = data;

  if (!token || !sessionId) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Token and session ID are required'
    );
  }

  const userId = context.auth.uid;

  try {
    const tokenDoc = await db.collection('csrf_tokens').doc(token).get();

    if (!tokenDoc.exists) {
      console.warn(`Token not found: ${token}`);
      return { valid: false, reason: 'Token not found' };
    }

    const tokenData = tokenDoc.data() as CsrfToken;

    // Check if token expired
    const now = admin.firestore.Timestamp.now();
    if (now.toMillis() > tokenData.expiresAt.toMillis()) {
      console.warn(`Token expired: ${token}`);
      await tokenDoc.ref.delete();
      return { valid: false, reason: 'Token expired' };
    }

    // Check if token already used
    if (tokenData.used) {
      console.warn(`Token already used: ${token}`);
      return { valid: false, reason: 'Token already used' };
    }

    // Check if user ID matches
    if (tokenData.userId !== userId) {
      console.warn(`User ID mismatch for token: ${token}`);
      return { valid: false, reason: 'User ID mismatch' };
    }

    // Check if session ID matches
    if (tokenData.sessionId !== sessionId) {
      console.warn(`Session ID mismatch for token: ${token}`);
      return { valid: false, reason: 'Session ID mismatch' };
    }

    // Mark token as used if consumeToken is true (single-use tokens)
    if (consumeToken) {
      await tokenDoc.ref.update({ used: true });
      console.log(`Token consumed: ${token}`);
    }

    return { valid: true };
  } catch (error) {
    console.error('Error validating CSRF token:', error);
    throw new functions.https.HttpsError(
      'internal',
      'Failed to validate CSRF token'
    );
  }
});

/**
 * Invalidate all tokens for a session
 * Called when user logs out or session ends
 */
export const invalidateSession = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const { sessionId } = data;

  if (!sessionId) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Session ID is required'
    );
  }

  const userId = context.auth.uid;

  try {
    const tokensSnapshot = await db
      .collection('csrf_tokens')
      .where('userId', '==', userId)
      .where('sessionId', '==', sessionId)
      .get();

    const batch = db.batch();
    tokensSnapshot.docs.forEach((doc) => {
      batch.delete(doc.ref);
    });

    await batch.commit();

    console.log(`Invalidated ${tokensSnapshot.size} tokens for session ${sessionId}`);

    return { success: true, tokensInvalidated: tokensSnapshot.size };
  } catch (error) {
    console.error('Error invalidating session:', error);
    throw new functions.https.HttpsError(
      'internal',
      'Failed to invalidate session'
    );
  }
});

/**
 * Clean up expired tokens
 * Scheduled to run every hour
 */
export const cleanupExpiredTokens = functions.pubsub
  .schedule('every 1 hours')
  .onRun(async (context) => {
    try {
      const now = admin.firestore.Timestamp.now();
      
      const expiredTokens = await db
        .collection('csrf_tokens')
        .where('expiresAt', '<', now)
        .get();

      if (expiredTokens.empty) {
        console.log('No expired tokens to clean up');
        return null;
      }

      const batch = db.batch();
      expiredTokens.docs.forEach((doc) => {
        batch.delete(doc.ref);
      });

      await batch.commit();

      console.log(`Cleaned up ${expiredTokens.size} expired tokens`);

      return { tokensDeleted: expiredTokens.size };
    } catch (error) {
      console.error('Error cleaning up expired tokens:', error);
      throw error;
    }
  });

/**
 * Helper function to clean up old tokens for a session
 * Keeps only the most recent 10 tokens
 */
async function cleanupOldTokens(userId: string, sessionId: string): Promise<void> {
  const tokensSnapshot = await db
    .collection('csrf_tokens')
    .where('userId', '==', userId)
    .where('sessionId', '==', sessionId)
    .orderBy('createdAt', 'desc')
    .get();

  if (tokensSnapshot.size <= 10) {
    return; // No cleanup needed
  }

  const batch = db.batch();
  tokensSnapshot.docs.slice(10).forEach((doc) => {
    batch.delete(doc.ref);
  });

  await batch.commit();

  console.log(`Cleaned up ${tokensSnapshot.size - 10} old tokens for session ${sessionId}`);
}
