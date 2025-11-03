import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import Stripe from 'stripe';

// Initialize Stripe
const stripe = new Stripe(
  functions.config().stripe?.secret_key || process.env.STRIPE_SECRET_KEY || '',
  {
    apiVersion: '2023-10-16',
  }
);

// Webhook secret for signature verification
const endpointSecret = functions.config().stripe?.webhook_secret || process.env.STRIPE_WEBHOOK_SECRET || '';

/**
 * Stripe Webhook Handler
 * 
 * Handles all Stripe webhook events for payment processing
 * Events handled:
 * - customer.subscription.created
 * - customer.subscription.updated
 * - customer.subscription.deleted
 * - invoice.payment_succeeded
 * - invoice.payment_failed
 * - checkout.session.completed
 * - payment_intent.succeeded
 * - payment_intent.payment_failed
 */
export const stripeWebhook = functions.https.onRequest(async (req, res) => {
  try {
    const sig = req.headers['stripe-signature'];

    if (!sig) {
      console.error('No stripe-signature header found');
      return res.status(400).send('Webhook Error: No signature');
    }

    let event: Stripe.Event;

    try {
      // Verify webhook signature
      event = stripe.webhooks.constructEvent(
        req.rawBody,
        sig,
        endpointSecret
      );
    } catch (err: any) {
      console.error(`Webhook signature verification failed: ${err.message}`);
      return res.status(400).send(`Webhook Error: ${err.message}`);
    }

    console.log(`Received Stripe event: ${event.type}`);

    // Handle the event
    switch (event.type) {
      case 'customer.subscription.created':
        await handleSubscriptionCreated(event.data.object as Stripe.Subscription);
        break;

      case 'customer.subscription.updated':
        await handleSubscriptionUpdated(event.data.object as Stripe.Subscription);
        break;

      case 'customer.subscription.deleted':
        await handleSubscriptionDeleted(event.data.object as Stripe.Subscription);
        break;

      case 'invoice.payment_succeeded':
        await handleInvoicePaymentSucceeded(event.data.object as Stripe.Invoice);
        break;

      case 'invoice.payment_failed':
        await handleInvoicePaymentFailed(event.data.object as Stripe.Invoice);
        break;

      case 'checkout.session.completed':
        await handleCheckoutSessionCompleted(event.data.object as Stripe.Checkout.Session);
        break;

      case 'payment_intent.succeeded':
        await handlePaymentIntentSucceeded(event.data.object as Stripe.PaymentIntent);
        break;

      case 'payment_intent.payment_failed':
        await handlePaymentIntentFailed(event.data.object as Stripe.PaymentIntent);
        break;

      default:
        console.log(`Unhandled event type: ${event.type}`);
    }

    // Return a 200 response to acknowledge receipt of the event
    res.json({ received: true });
  } catch (error) {
    console.error('Error processing Stripe webhook:', error);
    res.status(500).send('Webhook Error: Processing failed');
  }
});

/**
 * Handle subscription created event
 */
async function handleSubscriptionCreated(subscription: Stripe.Subscription) {
  try {
    const customerId = subscription.customer as string;
    const userId = await getUserIdFromCustomer(customerId);

    if (!userId) {
      console.error(`No user found for customer: ${customerId}`);
      return;
    }

    const subscriptionData = {
      subscriptionId: subscription.id,
      customerId,
      status: subscription.status,
      currentPeriodStart: new Date(subscription.current_period_start * 1000),
      currentPeriodEnd: new Date(subscription.current_period_end * 1000),
      cancelAtPeriodEnd: subscription.cancel_at_period_end,
      tier: getPlanTierFromPriceId(subscription.items.data[0]?.price.id),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    // Create subscription document
    await admin.firestore()
      .collection('subscriptions')
      .doc(userId)
      .set(subscriptionData, { merge: true });

    // Update user document
    await admin.firestore()
      .collection('users')
      .doc(userId)
      .update({
        subscriptionStatus: subscription.status,
        subscriptionTier: subscriptionData.tier,
        subscriptionId: subscription.id,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    console.log(`Subscription created for user: ${userId}`);

    // Send welcome email
    await sendSubscriptionWelcomeEmail(userId, subscriptionData.tier);
  } catch (error) {
    console.error('Error handling subscription created:', error);
    throw error;
  }
}

/**
 * Handle subscription updated event
 */
async function handleSubscriptionUpdated(subscription: Stripe.Subscription) {
  try {
    const customerId = subscription.customer as string;
    const userId = await getUserIdFromCustomer(customerId);

    if (!userId) {
      console.error(`No user found for customer: ${customerId}`);
      return;
    }

    const subscriptionData = {
      status: subscription.status,
      currentPeriodStart: new Date(subscription.current_period_start * 1000),
      currentPeriodEnd: new Date(subscription.current_period_end * 1000),
      cancelAtPeriodEnd: subscription.cancel_at_period_end,
      tier: getPlanTierFromPriceId(subscription.items.data[0]?.price.id),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    // Update subscription document
    await admin.firestore()
      .collection('subscriptions')
      .doc(userId)
      .update(subscriptionData);

    // Update user document
    await admin.firestore()
      .collection('users')
      .doc(userId)
      .update({
        subscriptionStatus: subscription.status,
        subscriptionTier: subscriptionData.tier,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    console.log(`Subscription updated for user: ${userId}`);

    // Send email if subscription is about to cancel
    if (subscription.cancel_at_period_end) {
      await sendSubscriptionCancellationEmail(userId, subscriptionData.currentPeriodEnd);
    }
  } catch (error) {
    console.error('Error handling subscription updated:', error);
    throw error;
  }
}

/**
 * Handle subscription deleted event
 */
async function handleSubscriptionDeleted(subscription: Stripe.Subscription) {
  try {
    const customerId = subscription.customer as string;
    const userId = await getUserIdFromCustomer(customerId);

    if (!userId) {
      console.error(`No user found for customer: ${customerId}`);
      return;
    }

    // Update subscription document
    await admin.firestore()
      .collection('subscriptions')
      .doc(userId)
      .update({
        status: 'canceled',
        canceledAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    // Update user document
    await admin.firestore()
      .collection('users')
      .doc(userId)
      .update({
        subscriptionStatus: 'canceled',
        subscriptionTier: 'free',
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    console.log(`Subscription deleted for user: ${userId}`);

    // Send cancellation confirmation email
    await sendSubscriptionDeletedEmail(userId);
  } catch (error) {
    console.error('Error handling subscription deleted:', error);
    throw error;
  }
}

/**
 * Handle invoice payment succeeded event
 */
async function handleInvoicePaymentSucceeded(invoice: Stripe.Invoice) {
  try {
    const customerId = invoice.customer as string;
    const userId = await getUserIdFromCustomer(customerId);

    if (!userId) {
      console.error(`No user found for customer: ${customerId}`);
      return;
    }

    // Create payment record
    await admin.firestore()
      .collection('payments')
      .add({
        userId,
        invoiceId: invoice.id,
        subscriptionId: invoice.subscription as string,
        amount: invoice.amount_paid / 100, // Convert from cents
        currency: invoice.currency,
        status: 'succeeded',
        provider: 'stripe',
        paidAt: new Date(invoice.status_transitions.paid_at! * 1000),
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    // Generate and save receipt
    await generateReceipt(userId, invoice);

    console.log(`Payment succeeded for user: ${userId}, amount: ${invoice.amount_paid / 100}`);

    // Send payment receipt email
    await sendPaymentReceiptEmail(userId, invoice);
  } catch (error) {
    console.error('Error handling invoice payment succeeded:', error);
    throw error;
  }
}

/**
 * Handle invoice payment failed event
 */
async function handleInvoicePaymentFailed(invoice: Stripe.Invoice) {
  try {
    const customerId = invoice.customer as string;
    const userId = await getUserIdFromCustomer(customerId);

    if (!userId) {
      console.error(`No user found for customer: ${customerId}`);
      return;
    }

    // Create payment record with failed status
    await admin.firestore()
      .collection('payments')
      .add({
        userId,
        invoiceId: invoice.id,
        subscriptionId: invoice.subscription as string,
        amount: invoice.amount_due / 100,
        currency: invoice.currency,
        status: 'failed',
        provider: 'stripe',
        failureReason: invoice.last_finalization_error?.message || 'Payment failed',
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    console.log(`Payment failed for user: ${userId}`);

    // Send payment failed email
    await sendPaymentFailedEmail(userId, invoice);

    // If this is a subscription payment, handle subscription status
    if (invoice.subscription) {
      const subscription = await stripe.subscriptions.retrieve(invoice.subscription as string);
      if (subscription.status === 'past_due' || subscription.status === 'unpaid') {
        await admin.firestore()
          .collection('users')
          .doc(userId)
          .update({
            subscriptionStatus: subscription.status,
            paymentIssue: true,
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          });
      }
    }
  } catch (error) {
    console.error('Error handling invoice payment failed:', error);
    throw error;
  }
}

/**
 * Handle checkout session completed event
 */
async function handleCheckoutSessionCompleted(session: Stripe.Checkout.Session) {
  try {
    const userId = session.metadata?.userId;

    if (!userId) {
      console.error('No userId in checkout session metadata');
      return;
    }

    // Update user with customer ID
    if (session.customer) {
      await admin.firestore()
        .collection('users')
        .doc(userId)
        .update({
          stripeCustomerId: session.customer,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
    }

    // If this was a subscription checkout, the subscription.created event will handle the rest
    // If this was a one-time payment, create a payment record
    if (session.mode === 'payment' && session.payment_intent) {
      await admin.firestore()
        .collection('payments')
        .add({
          userId,
          sessionId: session.id,
          paymentIntentId: session.payment_intent,
          amount: session.amount_total! / 100,
          currency: session.currency!,
          status: 'succeeded',
          provider: 'stripe',
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
    }

    console.log(`Checkout session completed for user: ${userId}`);
  } catch (error) {
    console.error('Error handling checkout session completed:', error);
    throw error;
  }
}

/**
 * Handle payment intent succeeded event
 */
async function handlePaymentIntentSucceeded(paymentIntent: Stripe.PaymentIntent) {
  try {
    console.log(`Payment intent succeeded: ${paymentIntent.id}`);
    
    // Payment intent success is usually handled by invoice.payment_succeeded
    // This is mainly for logging and verification
    const userId = paymentIntent.metadata?.userId;
    
    if (userId) {
      console.log(`Payment intent succeeded for user: ${userId}, amount: ${paymentIntent.amount / 100}`);
    }
  } catch (error) {
    console.error('Error handling payment intent succeeded:', error);
    throw error;
  }
}

/**
 * Handle payment intent failed event
 */
async function handlePaymentIntentFailed(paymentIntent: Stripe.PaymentIntent) {
  try {
    console.log(`Payment intent failed: ${paymentIntent.id}`);
    
    const userId = paymentIntent.metadata?.userId;
    
    if (userId) {
      console.log(`Payment intent failed for user: ${userId}`);
      
      // Notify user of payment failure
      await admin.firestore()
        .collection('notifications')
        .add({
          userId,
          type: 'payment_failed',
          title: 'Payment Failed',
          body: 'Your payment could not be processed. Please update your payment method.',
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          read: false,
        });
    }
  } catch (error) {
    console.error('Error handling payment intent failed:', error);
    throw error;
  }
}

/**
 * Helper: Get user ID from Stripe customer ID
 */
async function getUserIdFromCustomer(customerId: string): Promise<string | null> {
  try {
    const usersSnapshot = await admin.firestore()
      .collection('users')
      .where('stripeCustomerId', '==', customerId)
      .limit(1)
      .get();

    if (usersSnapshot.empty) {
      return null;
    }

    return usersSnapshot.docs[0].id;
  } catch (error) {
    console.error('Error getting user from customer:', error);
    return null;
  }
}

/**
 * Helper: Get plan tier from price ID
 */
function getPlanTierFromPriceId(priceId?: string): string {
  if (!priceId) return 'free';
  
  // Map price IDs to tiers (these should match your Stripe configuration)
  const priceToTierMap: { [key: string]: string } = {
    // Add your actual Stripe price IDs here
    'price_monthly_premium': 'premium',
    'price_yearly_premium': 'premium',
    'price_monthly_student': 'student',
    'price_yearly_student': 'student',
    'price_monthly_pro': 'pro',
    'price_yearly_pro': 'pro',
  };

  return priceToTierMap[priceId] || 'free';
}

/**
 * Helper: Generate receipt
 */
async function generateReceipt(userId: string, invoice: Stripe.Invoice) {
  try {
    const receiptData = {
      userId,
      invoiceId: invoice.id,
      invoiceNumber: invoice.number,
      amount: invoice.amount_paid / 100,
      currency: invoice.currency,
      paidAt: new Date(invoice.status_transitions.paid_at! * 1000),
      receiptUrl: invoice.invoice_pdf,
      hostedInvoiceUrl: invoice.hosted_invoice_url,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    await admin.firestore()
      .collection('receipts')
      .add(receiptData);

    console.log(`Receipt generated for user: ${userId}`);
  } catch (error) {
    console.error('Error generating receipt:', error);
  }
}

/**
 * Email functions (to be implemented with your email service)
 */
async function sendSubscriptionWelcomeEmail(userId: string, tier: string) {
  // TODO: Implement with SendGrid or your email service
  console.log(`Sending welcome email to user: ${userId}, tier: ${tier}`);
}

async function sendSubscriptionCancellationEmail(userId: string, endDate: Date) {
  // TODO: Implement with SendGrid or your email service
  console.log(`Sending cancellation email to user: ${userId}, end date: ${endDate}`);
}

async function sendSubscriptionDeletedEmail(userId: string) {
  // TODO: Implement with SendGrid or your email service
  console.log(`Sending subscription deleted email to user: ${userId}`);
}

async function sendPaymentReceiptEmail(userId: string, invoice: Stripe.Invoice) {
  // TODO: Implement with SendGrid or your email service
  console.log(`Sending payment receipt to user: ${userId}`);
}

async function sendPaymentFailedEmail(userId: string, invoice: Stripe.Invoice) {
  // TODO: Implement with SendGrid or your email service
  console.log(`Sending payment failed email to user: ${userId}`);
}
