import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import * as express from 'express';

/**
 * FLUTTERWAVE WEBHOOK HANDLER
 * 
 * Handles all Flutterwave webhook events for payment processing
 * Optimized for African markets (Nigeria, Ghana, Kenya, etc.)
 * 
 * Supported Events:
 * - charge.completed (successful payment)
 * - charge.failed (failed payment)
 * - transfer.completed (payout completed)
 * - refund.completed (refund processed)
 * 
 * Security:
 * - Hash verification using Flutterwave secret key (prevents spoofing)
 * - Idempotency handling (prevents duplicate processing)
 * - Transaction verification via API
 * - Error logging to Firestore
 * 
 * Environment Variables Required:
 * - FLUTTERWAVE_SECRET_KEY: Your Flutterwave secret key
 * - FLUTTERWAVE_WEBHOOK_HASH: Webhook verification hash
 * 
 * Webhook URL: https://YOUR_REGION-YOUR_PROJECT.cloudfunctions.net/flutterwaveWebhook
 */

const app = express();
app.use(express.json());

// Flutterwave configuration
const flutterwaveSecretKey = functions.config().flutterwave?.secret_key || process.env.FLUTTERWAVE_SECRET_KEY;
const webhookHash = functions.config().flutterwave?.webhook_hash || process.env.FLUTTERWAVE_WEBHOOK_HASH;

if (!flutterwaveSecretKey) {
  console.error('❌ FLUTTERWAVE_SECRET_KEY is not configured');
}

/**
 * Main webhook endpoint
 * POST /flutterwave-webhook
 */
app.post('/flutterwave-webhook', async (req, res) => {
  try {
    // Verify webhook signature
    const hash = req.headers['verif-hash'];
    
    if (!hash) {
      console.error('❌ No verification hash in headers');
      return res.status(401).json({ status: 'error', message: 'No verification hash' });
    }

    // Verify hash matches configured webhook hash
    if (webhookHash && hash !== webhookHash) {
      console.error('❌ Invalid webhook hash');
      return res.status(401).json({ status: 'error', message: 'Invalid hash' });
    }

    const event = req.body;
    
    if (!event || !event.event) {
      console.error('❌ Invalid webhook payload');
      return res.status(400).json({ status: 'error', message: 'Invalid payload' });
    }

    console.log(`📥 Received Flutterwave webhook: ${event.event}`);

    // Check for duplicate processing (idempotency)
    const eventId = event.id || event.data?.id || `${event.event}_${Date.now()}`;
    const processedEventRef = admin.firestore()
      .collection('processed_webhook_events')
      .doc(`flutterwave_${eventId}`);

    const processedEvent = await processedEventRef.get();
    if (processedEvent.exists) {
      console.log(`⚠️  Event already processed: ${eventId}`);
      return res.json({ status: 'success', message: 'already_processed' });
    }

    // Process the event
    await processFlutterwaveEvent(event);

    // Mark event as processed
    await processedEventRef.set({
      eventId,
      eventType: event.event,
      processedAt: admin.firestore.FieldValue.serverTimestamp(),
      success: true,
    });

    console.log(`✅ Successfully processed ${event.event} event`);
    return res.json({ status: 'success' });
  } catch (error: any) {
    console.error(`❌ Error processing Flutterwave webhook: ${error.message}`);

    // Log error to Firestore
    await admin.firestore().collection('webhook_errors').add({
      provider: 'flutterwave',
      error: error.message,
      stack: error.stack,
      payload: req.body,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });

    return res.status(500).json({ 
      status: 'error', 
      message: error.message 
    });
  }
});

/**
 * Process Flutterwave webhook events
 */
async function processFlutterwaveEvent(event: any): Promise<void> {
  const eventType = event.event;
  const data = event.data || event;

  console.log(`📥 Processing Flutterwave event: ${eventType}`);

  switch (eventType) {
    case 'charge.completed':
      await handleChargeCompleted(data);
      break;

    case 'charge.failed':
      await handleChargeFailed(data);
      break;

    case 'transfer.completed':
      await handleTransferCompleted(data);
      break;

    case 'refund.completed':
      await handleRefundCompleted(data);
      break;

    default:
      console.log(`ℹ️  Unhandled Flutterwave event type: ${eventType}`);
  }
}

// ============================================================================
// CHARGE EVENT HANDLERS
// ============================================================================

/**
 * Handle successful payment
 */
async function handleChargeCompleted(data: any): Promise<void> {
  const transactionId = data.id;
  const txRef = data.tx_ref;
  const amount = data.amount;
  const currency = data.currency;
  const customerEmail = data.customer?.email;
  const customerName = data.customer?.name;

  console.log(`✅ Charge completed: ${transactionId}, amount: ${amount} ${currency}`);

  // Verify transaction with Flutterwave API
  const isValid = await verifyTransaction(transactionId);
  
  if (!isValid) {
    console.error(`❌ Transaction verification failed: ${transactionId}`);
    throw new Error('Transaction verification failed');
  }

  // Extract userId from metadata
  const userId = data.meta?.userId || data.metadata?.userId;

  if (!userId) {
    console.error('❌ No userId in transaction metadata');
    // Try to find user by email
    const userQuery = await admin.firestore()
      .collection('users')
      .where('email', '==', customerEmail)
      .limit(1)
      .get();

    if (userQuery.empty) {
      throw new Error(`No user found for email: ${customerEmail}`);
    }
  }

  const finalUserId = userId || (await getUserIdByEmail(customerEmail));

  // Check if this is a subscription payment
  const isSubscription = data.meta?.subscription === 'true' || txRef.includes('subscription');
  const planId = data.meta?.planId;

  if (isSubscription && planId) {
    await handleSubscriptionPayment(finalUserId, transactionId, txRef, amount, currency, planId);
  } else {
    await handleOneTimePayment(finalUserId, transactionId, txRef, amount, currency, data);
  }

  // Record payment in Firestore
  await admin.firestore().collection('payments').add({
    userId: finalUserId,
    provider: 'flutterwave',
    transactionId,
    txRef,
    amount,
    currency: currency.toUpperCase(),
    status: 'succeeded',
    customerEmail,
    customerName,
    paymentMethod: data.payment_type,
    metadata: data.meta || data.metadata,
    paidAt: new Date(data.created_at || Date.now()),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  console.log(`✅ Payment processed for user: ${finalUserId}`);
}

/**
 * Handle failed payment
 */
async function handleChargeFailed(data: any): Promise<void> {
  const transactionId = data.id;
  const txRef = data.tx_ref;
  const customerEmail = data.customer?.email;

  console.error(`❌ Charge failed: ${transactionId}`);

  const userId = data.meta?.userId || data.metadata?.userId || await getUserIdByEmail(customerEmail);

  // Record failed payment
  await admin.firestore().collection('payments').add({
    userId,
    provider: 'flutterwave',
    transactionId,
    txRef,
    amount: data.amount,
    currency: data.currency?.toUpperCase() || 'NGN',
    status: 'failed',
    failureReason: data.processor_response || 'Payment failed',
    customerEmail,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Update subscription status if applicable
  const isSubscription = data.meta?.subscription === 'true';
  if (isSubscription) {
    await admin.firestore().collection('subscriptions').doc(userId).update({
      status: 'payment_failed',
      paymentFailed: true,
      lastPaymentError: data.processor_response || 'Payment failed',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  // TODO: Send payment failed notification
  console.log(`📧 TODO: Send payment failed notification to user ${userId}`);
}

// ============================================================================
// SUBSCRIPTION PAYMENT HANDLER
// ============================================================================

async function handleSubscriptionPayment(
  userId: string,
  transactionId: string,
  txRef: string,
  amount: number,
  currency: string,
  planId: string
): Promise<void> {
  console.log(`💳 Processing subscription payment for user: ${userId}, plan: ${planId}`);

  // Check if subscription exists
  const subscriptionRef = admin.firestore().collection('subscriptions').doc(userId);
  const subscriptionDoc = await subscriptionRef.get();

  if (!subscriptionDoc.exists) {
    // Create new subscription
    await subscriptionRef.set({
      userId,
      provider: 'flutterwave',
      planId,
      status: 'active',
      amount,
      currency: currency.toUpperCase(),
      currentPeriodStart: admin.firestore.FieldValue.serverTimestamp(),
      currentPeriodEnd: calculatePeriodEnd(planId),
      lastPaymentDate: admin.firestore.FieldValue.serverTimestamp(),
      lastTransactionId: transactionId,
      totalPaid: amount,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  } else {
    // Update existing subscription
    await subscriptionRef.update({
      status: 'active',
      currentPeriodStart: admin.firestore.FieldValue.serverTimestamp(),
      currentPeriodEnd: calculatePeriodEnd(planId),
      lastPaymentDate: admin.firestore.FieldValue.serverTimestamp(),
      lastTransactionId: transactionId,
      totalPaid: admin.firestore.FieldValue.increment(amount),
      paymentFailed: false,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  // Grant premium access
  await admin.firestore().collection('users').doc(userId).update({
    isPremium: true,
    subscriptionStatus: 'active',
    subscriptionProvider: 'flutterwave',
    subscriptionPlan: planId,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // TODO: Send subscription confirmation email
  console.log(`📧 TODO: Send subscription confirmation to user ${userId}`);
}

// ============================================================================
// ONE-TIME PAYMENT HANDLER
// ============================================================================

async function handleOneTimePayment(
  userId: string,
  transactionId: string,
  txRef: string,
  amount: number,
  currency: string,
  data: any
): Promise<void> {
  console.log(`💰 Processing one-time payment for user: ${userId}`);

  // Process any special actions based on metadata
  const action = data.meta?.action || data.metadata?.action;
  
  if (action === 'unlock_content') {
    const contentId = data.meta?.contentId || data.metadata?.contentId;
    if (contentId) {
      await unlockContentForUser(userId, contentId);
    }
  } else if (action === 'purchase_credits') {
    const credits = parseInt(data.meta?.credits || data.metadata?.credits || '0');
    if (credits > 0) {
      await addCreditsToUser(userId, credits);
    }
  } else if (action === 'purchase_course') {
    const courseId = data.meta?.courseId || data.metadata?.courseId;
    if (courseId) {
      await enrollUserInCourse(userId, courseId);
    }
  }
}

// ============================================================================
// TRANSFER EVENT HANDLER
// ============================================================================

async function handleTransferCompleted(data: any): Promise<void> {
  const transferId = data.id;
  const amount = data.amount;
  const currency = data.currency;
  const recipientEmail = data.account_number; // For email transfers

  console.log(`💸 Transfer completed: ${transferId}, amount: ${amount} ${currency}`);

  // Record transfer in Firestore
  await admin.firestore().collection('transfers').add({
    provider: 'flutterwave',
    transferId,
    amount,
    currency: currency.toUpperCase(),
    recipientEmail,
    status: 'completed',
    completedAt: admin.firestore.FieldValue.serverTimestamp(),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

// ============================================================================
// REFUND EVENT HANDLER
// ============================================================================

async function handleRefundCompleted(data: any): Promise<void> {
  const refundId = data.id;
  const transactionId = data.tx_id;
  const amount = data.amount;

  console.log(`💰 Refund completed: ${refundId}, amount: ${amount}`);

  // Find original payment
  const paymentQuery = await admin.firestore()
    .collection('payments')
    .where('provider', '==', 'flutterwave')
    .where('transactionId', '==', transactionId)
    .limit(1)
    .get();

  if (paymentQuery.empty) {
    console.log('ℹ️  No payment record found for refund');
    return;
  }

  const paymentDoc = paymentQuery.docs[0];
  const userId = paymentDoc.data().userId;

  // Update payment record
  await paymentDoc.ref.update({
    refunded: true,
    refundedAmount: amount,
    refundId,
    refundedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // If this was a subscription payment, handle subscription
  const isSubscription = paymentDoc.data().metadata?.subscription === 'true';
  if (isSubscription) {
    await admin.firestore().collection('subscriptions').doc(userId).update({
      status: 'refunded',
      refundedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Revoke premium access
    await admin.firestore().collection('users').doc(userId).update({
      isPremium: false,
      subscriptionStatus: 'refunded',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  // TODO: Send refund confirmation email
  console.log(`📧 TODO: Send refund confirmation to user ${userId}`);
}

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Verify transaction with Flutterwave API
 */
async function verifyTransaction(transactionId: string): Promise<boolean> {
  try {
    const https = await import('https');
    
    return new Promise((resolve, reject) => {
      const options = {
        hostname: 'api.flutterwave.com',
        path: `/v3/transactions/${transactionId}/verify`,
        method: 'GET',
        headers: {
          'Authorization': `Bearer ${flutterwaveSecretKey}`,
          'Content-Type': 'application/json',
        },
      };

      const req = https.request(options, (res) => {
        let data = '';

        res.on('data', (chunk) => {
          data += chunk;
        });

        res.on('end', () => {
          try {
            const response = JSON.parse(data);
            const isValid = response.status === 'success' && 
                           response.data?.status === 'successful';
            console.log(`✅ Transaction verification: ${isValid}`);
            resolve(isValid);
          } catch (error) {
            console.error('❌ Error parsing verification response:', error);
            resolve(false);
          }
        });
      });

      req.on('error', (error) => {
        console.error('❌ Error verifying transaction:', error);
        resolve(false);
      });

      req.end();
    });
  } catch (error) {
    console.error('❌ Error in verifyTransaction:', error);
    return false;
  }
}

/**
 * Get user ID by email
 */
async function getUserIdByEmail(email: string): Promise<string> {
  const userQuery = await admin.firestore()
    .collection('users')
    .where('email', '==', email)
    .limit(1)
    .get();

  if (userQuery.empty) {
    throw new Error(`No user found for email: ${email}`);
  }

  return userQuery.docs[0].id;
}

/**
 * Calculate subscription period end date
 */
function calculatePeriodEnd(planId: string): Date {
  const now = new Date();
  
  // Extract duration from plan ID (e.g., 'monthly', 'yearly')
  if (planId.includes('monthly') || planId.includes('month')) {
    now.setMonth(now.getMonth() + 1);
  } else if (planId.includes('yearly') || planId.includes('year')) {
    now.setFullYear(now.getFullYear() + 1);
  } else if (planId.includes('weekly') || planId.includes('week')) {
    now.setDate(now.getDate() + 7);
  } else {
    // Default to monthly
    now.setMonth(now.getMonth() + 1);
  }

  return now;
}

/**
 * Unlock content for user
 */
async function unlockContentForUser(userId: string, contentId: string): Promise<void> {
  console.log(`🔓 Unlocking content ${contentId} for user ${userId}`);

  await admin.firestore().collection('user_unlocked_content').add({
    userId,
    contentId,
    unlockedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

/**
 * Add credits to user account
 */
async function addCreditsToUser(userId: string, credits: number): Promise<void> {
  console.log(`💰 Adding ${credits} credits to user ${userId}`);

  await admin.firestore().collection('users').doc(userId).update({
    credits: admin.firestore.FieldValue.increment(credits),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

/**
 * Enroll user in course
 */
async function enrollUserInCourse(userId: string, courseId: string): Promise<void> {
  console.log(`📚 Enrolling user ${userId} in course ${courseId}`);

  await admin.firestore().collection('course_enrollments').add({
    userId,
    courseId,
    enrolledAt: admin.firestore.FieldValue.serverTimestamp(),
    status: 'active',
  });
}

// Export the webhook handler
export const flutterwaveWebhook = functions.https.onRequest(app);
