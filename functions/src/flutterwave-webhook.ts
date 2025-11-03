import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import * as crypto from 'crypto';

/**
 * Flutterwave Webhook Handler
 * 
 * Handles all Flutterwave webhook events for payment processing
 * Events handled:
 * - charge.completed
 * - subscription.activated
 * - subscription.cancelled
 * - transfer.completed
 */
export const flutterwaveWebhook = functions.https.onRequest(async (req, res) => {
  try {
    // Verify webhook signature
    const secretHash = functions.config().flutterwave?.webhook_secret || process.env.FLUTTERWAVE_WEBHOOK_SECRET || '';
    const signature = req.headers['verif-hash'];

    if (!signature || signature !== secretHash) {
      console.error('Invalid webhook signature');
      return res.status(401).send('Unauthorized');
    }

    const event = req.body;
    console.log(`Received Flutterwave event: ${event.event}`);

    // Handle the event
    switch (event.event) {
      case 'charge.completed':
        await handleChargeCompleted(event.data);
        break;

      case 'subscription.activated':
        await handleSubscriptionActivated(event.data);
        break;

      case 'subscription.cancelled':
        await handleSubscriptionCancelled(event.data);
        break;

      case 'transfer.completed':
        await handleTransferCompleted(event.data);
        break;

      default:
        console.log(`Unhandled event type: ${event.event}`);
    }

    // Return a 200 response
    res.json({ received: true });
  } catch (error) {
    console.error('Error processing Flutterwave webhook:', error);
    res.status(500).send('Webhook Error: Processing failed');
  }
});

/**
 * Handle charge completed event
 */
async function handleChargeCompleted(data: any) {
  try {
    const userId = data.customer?.email || data.meta?.userId;

    if (!userId) {
      console.error('No user identifier in charge data');
      return;
    }

    // Get actual user ID if we have an email
    let actualUserId = userId;
    if (userId.includes('@')) {
      const userSnapshot = await admin.firestore()
        .collection('users')
        .where('email', '==', userId)
        .limit(1)
        .get();

      if (!userSnapshot.empty) {
        actualUserId = userSnapshot.docs[0].id;
      } else {
        console.error(`No user found with email: ${userId}`);
        return;
      }
    }

    // Create payment record
    await admin.firestore()
      .collection('payments')
      .add({
        userId: actualUserId,
        transactionId: data.id,
        flutterwaveRef: data.tx_ref,
        amount: data.amount,
        currency: data.currency,
        status: data.status === 'successful' ? 'succeeded' : 'failed',
        provider: 'flutterwave',
        paymentType: data.payment_type,
        customer: {
          email: data.customer?.email,
          name: data.customer?.name,
          phoneNumber: data.customer?.phone_number,
        },
        meta: data.meta,
        paidAt: new Date(data.created_at),
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    // If this is a subscription payment, update subscription status
    if (data.meta?.subscriptionType) {
      await admin.firestore()
        .collection('subscriptions')
        .doc(actualUserId)
        .set({
          flutterwaveRef: data.tx_ref,
          status: 'active',
          tier: data.meta.subscriptionType,
          amount: data.amount,
          currency: data.currency,
          paymentProvider: 'flutterwave',
          lastPaymentDate: new Date(data.created_at),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });

      // Update user document
      await admin.firestore()
        .collection('users')
        .doc(actualUserId)
        .update({
          subscriptionStatus: 'active',
          subscriptionTier: data.meta.subscriptionType,
          flutterwaveCustomerId: data.customer?.id,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
    }

    console.log(`Charge completed for user: ${actualUserId}, amount: ${data.amount}`);

    // Generate and save receipt
    await generateFlutterwaveReceipt(actualUserId, data);

    // Send payment receipt email
    await sendFlutterwaveReceiptEmail(actualUserId, data);
  } catch (error) {
    console.error('Error handling charge completed:', error);
    throw error;
  }
}

/**
 * Handle subscription activated event
 */
async function handleSubscriptionActivated(data: any) {
  try {
    const userId = data.customer?.email || data.meta?.userId;

    if (!userId) {
      console.error('No user identifier in subscription data');
      return;
    }

    // Get actual user ID if we have an email
    let actualUserId = userId;
    if (userId.includes('@')) {
      const userSnapshot = await admin.firestore()
        .collection('users')
        .where('email', '==', userId)
        .limit(1)
        .get();

      if (!userSnapshot.empty) {
        actualUserId = userSnapshot.docs[0].id;
      } else {
        console.error(`No user found with email: ${userId}`);
        return;
      }
    }

    const subscriptionData = {
      flutterwaveSubscriptionId: data.id,
      flutterwaveRef: data.tx_ref,
      status: 'active',
      tier: data.plan?.name || 'premium',
      amount: data.amount,
      currency: data.currency,
      interval: data.plan?.interval || 'monthly',
      paymentProvider: 'flutterwave',
      activatedAt: new Date(data.created_at),
      nextBillingDate: data.next_due_date ? new Date(data.next_due_date) : null,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    // Create/update subscription document
    await admin.firestore()
      .collection('subscriptions')
      .doc(actualUserId)
      .set(subscriptionData, { merge: true });

    // Update user document
    await admin.firestore()
      .collection('users')
      .doc(actualUserId)
      .update({
        subscriptionStatus: 'active',
        subscriptionTier: subscriptionData.tier,
        flutterwaveSubscriptionId: data.id,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    console.log(`Subscription activated for user: ${actualUserId}`);

    // Send welcome email
    await sendFlutterwaveSubscriptionWelcomeEmail(actualUserId, subscriptionData.tier);
  } catch (error) {
    console.error('Error handling subscription activated:', error);
    throw error;
  }
}

/**
 * Handle subscription cancelled event
 */
async function handleSubscriptionCancelled(data: any) {
  try {
    const userId = data.customer?.email || data.meta?.userId;

    if (!userId) {
      console.error('No user identifier in subscription data');
      return;
    }

    // Get actual user ID if we have an email
    let actualUserId = userId;
    if (userId.includes('@')) {
      const userSnapshot = await admin.firestore()
        .collection('users')
        .where('email', '==', userId)
        .limit(1)
        .get();

      if (!userSnapshot.empty) {
        actualUserId = userSnapshot.docs[0].id;
      } else {
        console.error(`No user found with email: ${userId}`);
        return;
      }
    }

    // Update subscription document
    await admin.firestore()
      .collection('subscriptions')
      .doc(actualUserId)
      .update({
        status: 'canceled',
        canceledAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    // Update user document
    await admin.firestore()
      .collection('users')
      .doc(actualUserId)
      .update({
        subscriptionStatus: 'canceled',
        subscriptionTier: 'free',
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    console.log(`Subscription cancelled for user: ${actualUserId}`);

    // Send cancellation confirmation email
    await sendFlutterwaveSubscriptionCancelledEmail(actualUserId);
  } catch (error) {
    console.error('Error handling subscription cancelled:', error);
    throw error;
  }
}

/**
 * Handle transfer completed event (for payouts/refunds)
 */
async function handleTransferCompleted(data: any) {
  try {
    console.log(`Transfer completed: ${data.id}, amount: ${data.amount}`);

    // Create transfer record
    await admin.firestore()
      .collection('transfers')
      .add({
        transferId: data.id,
        reference: data.reference,
        amount: data.amount,
        currency: data.currency,
        status: data.status,
        provider: 'flutterwave',
        recipient: {
          bankCode: data.bank_code,
          accountNumber: data.account_number,
          fullName: data.full_name,
        },
        meta: data.meta,
        completedAt: new Date(data.created_at),
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    console.log('Transfer record created');
  } catch (error) {
    console.error('Error handling transfer completed:', error);
    throw error;
  }
}

/**
 * Helper: Generate Flutterwave receipt
 */
async function generateFlutterwaveReceipt(userId: string, data: any) {
  try {
    const receiptData = {
      userId,
      transactionId: data.id,
      reference: data.tx_ref,
      amount: data.amount,
      currency: data.currency,
      paymentType: data.payment_type,
      customer: {
        email: data.customer?.email,
        name: data.customer?.name,
        phoneNumber: data.customer?.phone_number,
      },
      paidAt: new Date(data.created_at),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    await admin.firestore()
      .collection('receipts')
      .add(receiptData);

    console.log(`Flutterwave receipt generated for user: ${userId}`);
  } catch (error) {
    console.error('Error generating Flutterwave receipt:', error);
  }
}

/**
 * Email functions (to be implemented with your email service)
 */
async function sendFlutterwaveReceiptEmail(userId: string, data: any) {
  // TODO: Implement with SendGrid or your email service
  console.log(`Sending Flutterwave receipt to user: ${userId}`);
}

async function sendFlutterwaveSubscriptionWelcomeEmail(userId: string, tier: string) {
  // TODO: Implement with SendGrid or your email service
  console.log(`Sending Flutterwave subscription welcome email to user: ${userId}, tier: ${tier}`);
}

async function sendFlutterwaveSubscriptionCancelledEmail(userId: string) {
  // TODO: Implement with SendGrid or your email service
  console.log(`Sending Flutterwave subscription cancelled email to user: ${userId}`);
}
