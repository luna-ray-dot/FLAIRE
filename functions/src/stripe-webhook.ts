import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import * as express from 'express';
import Stripe from 'stripe';

/**
 * STRIPE WEBHOOK HANDLER
 * 
 * Handles all Stripe webhook events for payment processing
 * Implements secure signature verification and comprehensive event handling
 * 
 * Supported Events:
 * - customer.subscription.created
 * - customer.subscription.updated
 * - customer.subscription.deleted
 * - invoice.paid
 * - invoice.payment_failed
 * - payment_intent.succeeded
 * - payment_intent.payment_failed
 * - charge.refunded
 * - customer.created
 * - customer.updated
 * 
 * Security:
 * - Webhook signature verification (prevents spoofing)
 * - Idempotency handling (prevents duplicate processing)
 * - Error logging to Firestore
 * 
 * Environment Variables Required:
 * - STRIPE_SECRET_KEY: Your Stripe secret key
 * - STRIPE_WEBHOOK_SECRET: Webhook signing secret from Stripe dashboard
 */

// Initialize Stripe
const stripeSecretKey = functions.config().stripe?.secret_key || process.env.STRIPE_SECRET_KEY;
const webhookSecret = functions.config().stripe?.webhook_secret || process.env.STRIPE_WEBHOOK_SECRET;

if (!stripeSecretKey) {
  console.error('❌ STRIPE_SECRET_KEY is not configured');
}

const stripe = new Stripe(stripeSecretKey || 'sk_test_placeholder', {
  apiVersion: '2023-10-16',
});

const app = express();

/**
 * Main webhook endpoint
 * POST /stripe-webhook
 */
app.post('/stripe-webhook', express.raw({ type: 'application/json' }), async (req, res) => {
  const sig = req.headers['stripe-signature'];

  if (!sig) {
    console.error('❌ No Stripe signature found in headers');
    return res.status(400).send('No signature found');
  }

  if (!webhookSecret) {
    console.error('❌ STRIPE_WEBHOOK_SECRET is not configured');
    return res.status(500).send('Webhook secret not configured');
  }

  let event: Stripe.Event;

  try {
    // Verify webhook signature
    event = stripe.webhooks.constructEvent(req.body, sig, webhookSecret);
    console.log(`✅ Webhook signature verified: ${event.type}`);
  } catch (err: any) {
    console.error(`❌ Webhook signature verification failed: ${err.message}`);
    return res.status(400).send(`Webhook Error: ${err.message}`);
  }

  // Check for duplicate processing (idempotency)
  const eventId = event.id;
  const processedEventRef = admin.firestore()
    .collection('processed_webhook_events')
    .doc(`stripe_${eventId}`);

  const processedEvent = await processedEventRef.get();
  if (processedEvent.exists) {
    console.log(`⚠️  Event already processed: ${eventId}`);
    return res.json({ received: true, status: 'already_processed' });
  }

  try {
    // Process the event based on type
    await processStripeEvent(event);

    // Mark event as processed
    await processedEventRef.set({
      eventId,
      eventType: event.type,
      processedAt: admin.firestore.FieldValue.serverTimestamp(),
      success: true,
    });

    console.log(`✅ Successfully processed ${event.type} event`);
    return res.json({ received: true, status: 'processed' });
  } catch (error: any) {
    console.error(`❌ Error processing webhook event: ${error.message}`);

    // Log error to Firestore
    await admin.firestore().collection('webhook_errors').add({
      provider: 'stripe',
      eventId,
      eventType: event.type,
      error: error.message,
      stack: error.stack,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });

    return res.status(500).json({ 
      received: true, 
      status: 'error', 
      error: error.message 
    });
  }
});

/**
 * Process Stripe webhook events
 */
async function processStripeEvent(event: Stripe.Event): Promise<void> {
  const eventType = event.type;
  const data = event.data.object as any;

  console.log(`📥 Processing Stripe event: ${eventType}`);

  switch (eventType) {
    // ============================================================================
    // SUBSCRIPTION EVENTS
    // ============================================================================

    case 'customer.subscription.created':
      await handleSubscriptionCreated(data as Stripe.Subscription);
      break;

    case 'customer.subscription.updated':
      await handleSubscriptionUpdated(data as Stripe.Subscription);
      break;

    case 'customer.subscription.deleted':
      await handleSubscriptionDeleted(data as Stripe.Subscription);
      break;

    // ============================================================================
    // INVOICE EVENTS
    // ============================================================================

    case 'invoice.paid':
      await handleInvoicePaid(data as Stripe.Invoice);
      break;

    case 'invoice.payment_failed':
      await handleInvoicePaymentFailed(data as Stripe.Invoice);
      break;

    // ============================================================================
    // PAYMENT INTENT EVENTS
    // ============================================================================

    case 'payment_intent.succeeded':
      await handlePaymentIntentSucceeded(data as Stripe.PaymentIntent);
      break;

    case 'payment_intent.payment_failed':
      await handlePaymentIntentFailed(data as Stripe.PaymentIntent);
      break;

    // ============================================================================
    // CHARGE EVENTS
    // ============================================================================

    case 'charge.refunded':
      await handleChargeRefunded(data as Stripe.Charge);
      break;

    // ============================================================================
    // CUSTOMER EVENTS
    // ============================================================================

    case 'customer.created':
      await handleCustomerCreated(data as Stripe.Customer);
      break;

    case 'customer.updated':
      await handleCustomerUpdated(data as Stripe.Customer);
      break;

    default:
      console.log(`ℹ️  Unhandled event type: ${eventType}`);
  }
}

// ============================================================================
// SUBSCRIPTION EVENT HANDLERS
// ============================================================================

async function handleSubscriptionCreated(subscription: Stripe.Subscription): Promise<void> {
  const customerId = subscription.customer as string;
  const userId = subscription.metadata?.userId;

  if (!userId) {
    console.error('❌ No userId in subscription metadata');
    return;
  }

  console.log(`✅ Subscription created for user: ${userId}`);

  // Update user's subscription in Firestore
  await admin.firestore().collection('subscriptions').doc(userId).set({
    userId,
    stripeCustomerId: customerId,
    stripeSubscriptionId: subscription.id,
    status: subscription.status,
    planId: subscription.items.data[0]?.price.id || null,
    currentPeriodStart: new Date(subscription.current_period_start * 1000),
    currentPeriodEnd: new Date(subscription.current_period_end * 1000),
    cancelAtPeriodEnd: subscription.cancel_at_period_end,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  // Update user's premium status
  await admin.firestore().collection('users').doc(userId).update({
    isPremium: subscription.status === 'active' || subscription.status === 'trialing',
    subscriptionStatus: subscription.status,
    subscriptionProvider: 'stripe',
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Send welcome email (placeholder - implement with SendGrid)
  console.log(`📧 TODO: Send subscription welcome email to user ${userId}`);
}

async function handleSubscriptionUpdated(subscription: Stripe.Subscription): Promise<void> {
  const userId = subscription.metadata?.userId;

  if (!userId) {
    console.error('❌ No userId in subscription metadata');
    return;
  }

  console.log(`✅ Subscription updated for user: ${userId}, status: ${subscription.status}`);

  // Update subscription in Firestore
  await admin.firestore().collection('subscriptions').doc(userId).update({
    status: subscription.status,
    currentPeriodStart: new Date(subscription.current_period_start * 1000),
    currentPeriodEnd: new Date(subscription.current_period_end * 1000),
    cancelAtPeriodEnd: subscription.cancel_at_period_end,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Update user's premium status
  const isPremium = subscription.status === 'active' || subscription.status === 'trialing';
  await admin.firestore().collection('users').doc(userId).update({
    isPremium,
    subscriptionStatus: subscription.status,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // If subscription was canceled
  if (subscription.cancel_at_period_end) {
    console.log(`⚠️  Subscription will cancel at period end: ${userId}`);
    // TODO: Send cancellation confirmation email
  }
}

async function handleSubscriptionDeleted(subscription: Stripe.Subscription): Promise<void> {
  const userId = subscription.metadata?.userId;

  if (!userId) {
    console.error('❌ No userId in subscription metadata');
    return;
  }

  console.log(`❌ Subscription deleted for user: ${userId}`);

  // Update subscription in Firestore
  await admin.firestore().collection('subscriptions').doc(userId).update({
    status: 'canceled',
    canceledAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Revoke premium access
  await admin.firestore().collection('users').doc(userId).update({
    isPremium: false,
    subscriptionStatus: 'canceled',
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // TODO: Send subscription canceled email
  console.log(`📧 TODO: Send subscription canceled email to user ${userId}`);
}

// ============================================================================
// INVOICE EVENT HANDLERS
// ============================================================================

async function handleInvoicePaid(invoice: Stripe.Invoice): Promise<void> {
  const customerId = invoice.customer as string;
  const subscriptionId = invoice.subscription as string;

  console.log(`✅ Invoice paid: ${invoice.id}, amount: ${invoice.amount_paid / 100} ${invoice.currency}`);

  // Find user by Stripe customer ID
  const userQuery = await admin.firestore()
    .collection('users')
    .where('stripeCustomerId', '==', customerId)
    .limit(1)
    .get();

  if (userQuery.empty) {
    console.error(`❌ No user found for customer: ${customerId}`);
    return;
  }

  const userId = userQuery.docs[0].id;

  // Record payment in Firestore
  await admin.firestore().collection('payments').add({
    userId,
    provider: 'stripe',
    invoiceId: invoice.id,
    subscriptionId,
    amount: invoice.amount_paid / 100,
    currency: invoice.currency.toUpperCase(),
    status: 'succeeded',
    paidAt: new Date(invoice.status_transitions.paid_at! * 1000),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Extend subscription period
  if (subscriptionId) {
    await admin.firestore().collection('subscriptions').doc(userId).update({
      lastPaymentDate: admin.firestore.FieldValue.serverTimestamp(),
      totalPaid: admin.firestore.FieldValue.increment(invoice.amount_paid / 100),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  // TODO: Send payment receipt email
  console.log(`📧 TODO: Send payment receipt to user ${userId}`);
}

async function handleInvoicePaymentFailed(invoice: Stripe.Invoice): Promise<void> {
  const customerId = invoice.customer as string;

  console.error(`❌ Invoice payment failed: ${invoice.id}`);

  // Find user by Stripe customer ID
  const userQuery = await admin.firestore()
    .collection('users')
    .where('stripeCustomerId', '==', customerId)
    .limit(1)
    .get();

  if (userQuery.empty) {
    console.error(`❌ No user found for customer: ${customerId}`);
    return;
  }

  const userId = userQuery.docs[0].id;

  // Record failed payment
  await admin.firestore().collection('payments').add({
    userId,
    provider: 'stripe',
    invoiceId: invoice.id,
    amount: invoice.amount_due / 100,
    currency: invoice.currency.toUpperCase(),
    status: 'failed',
    failureReason: invoice.last_finalization_error?.message || 'Payment failed',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Update subscription status
  await admin.firestore().collection('subscriptions').doc(userId).update({
    status: 'past_due',
    paymentFailed: true,
    lastPaymentError: invoice.last_finalization_error?.message || 'Payment failed',
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // TODO: Send payment failed notification
  console.log(`📧 TODO: Send payment failed notification to user ${userId}`);
}

// ============================================================================
// PAYMENT INTENT EVENT HANDLERS
// ============================================================================

async function handlePaymentIntentSucceeded(paymentIntent: Stripe.PaymentIntent): Promise<void> {
  const userId = paymentIntent.metadata?.userId;

  if (!userId) {
    console.log('ℹ️  No userId in payment intent metadata');
    return;
  }

  console.log(`✅ Payment intent succeeded: ${paymentIntent.id}, amount: ${paymentIntent.amount / 100}`);

  // Record one-time payment
  await admin.firestore().collection('payments').add({
    userId,
    provider: 'stripe',
    paymentIntentId: paymentIntent.id,
    amount: paymentIntent.amount / 100,
    currency: paymentIntent.currency.toUpperCase(),
    status: 'succeeded',
    paymentMethod: paymentIntent.payment_method,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Process any special actions based on metadata
  const action = paymentIntent.metadata?.action;
  if (action === 'unlock_content') {
    const contentId = paymentIntent.metadata?.contentId;
    if (contentId) {
      await unlockContentForUser(userId, contentId);
    }
  }
}

async function handlePaymentIntentFailed(paymentIntent: Stripe.PaymentIntent): Promise<void> {
  const userId = paymentIntent.metadata?.userId;

  if (!userId) {
    console.log('ℹ️  No userId in payment intent metadata');
    return;
  }

  console.error(`❌ Payment intent failed: ${paymentIntent.id}`);

  // Record failed payment attempt
  await admin.firestore().collection('payments').add({
    userId,
    provider: 'stripe',
    paymentIntentId: paymentIntent.id,
    amount: paymentIntent.amount / 100,
    currency: paymentIntent.currency.toUpperCase(),
    status: 'failed',
    failureReason: paymentIntent.last_payment_error?.message || 'Payment failed',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

// ============================================================================
// CHARGE EVENT HANDLERS
// ============================================================================

async function handleChargeRefunded(charge: Stripe.Charge): Promise<void> {
  console.log(`💰 Charge refunded: ${charge.id}, amount: ${charge.amount_refunded / 100}`);

  // Find payment record
  const paymentQuery = await admin.firestore()
    .collection('payments')
    .where('provider', '==', 'stripe')
    .where('chargeId', '==', charge.id)
    .limit(1)
    .get();

  if (paymentQuery.empty) {
    console.log('ℹ️  No payment record found for charge');
    return;
  }

  const paymentDoc = paymentQuery.docs[0];
  const userId = paymentDoc.data().userId;

  // Update payment record
  await paymentDoc.ref.update({
    refunded: true,
    refundedAmount: charge.amount_refunded / 100,
    refundedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // TODO: Send refund confirmation email
  console.log(`📧 TODO: Send refund confirmation to user ${userId}`);
}

// ============================================================================
// CUSTOMER EVENT HANDLERS
// ============================================================================

async function handleCustomerCreated(customer: Stripe.Customer): Promise<void> {
  const userId = customer.metadata?.userId;

  if (!userId) {
    console.log('ℹ️  No userId in customer metadata');
    return;
  }

  console.log(`✅ Stripe customer created: ${customer.id} for user ${userId}`);

  // Update user with Stripe customer ID
  await admin.firestore().collection('users').doc(userId).update({
    stripeCustomerId: customer.id,
    stripeEmail: customer.email,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

async function handleCustomerUpdated(customer: Stripe.Customer): Promise<void> {
  const userId = customer.metadata?.userId;

  if (!userId) {
    console.log('ℹ️  No userId in customer metadata');
    return;
  }

  console.log(`✅ Stripe customer updated: ${customer.id}`);

  // Update user's Stripe info
  await admin.firestore().collection('users').doc(userId).update({
    stripeEmail: customer.email,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

async function unlockContentForUser(userId: string, contentId: string): Promise<void> {
  console.log(`🔓 Unlocking content ${contentId} for user ${userId}`);

  await admin.firestore().collection('user_unlocked_content').add({
    userId,
    contentId,
    unlockedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

// Export the webhook handler
export const stripeWebhook = functions.https.onRequest(app);
