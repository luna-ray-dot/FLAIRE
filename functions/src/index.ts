import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { OpenAI } from 'openai';
import * as cors from 'cors';
import * as express from 'express';

// Initialize Firebase Admin
admin.initializeApp();

// Initialize OpenAI
const openai = new OpenAI({
  apiKey: functions.config().openai?.api_key || process.env.OPENAI_API_KEY,
});

// CORS middleware
const corsHandler = cors({ origin: true });

// Express app for HTTP functions
const app = express();
app.use(corsHandler);
app.use(express.json());

// ============================================================================
// AI TUTOR FUNCTIONS
// ============================================================================

/**
 * Generate study content using ChatGPT
 */
export const generateStudyContent = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  try {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
    }

    const { prompt, subject, difficulty } = data;

    if (!prompt || !subject) {
      throw new functions.https.HttpsError('invalid-argument', 'Prompt and subject are required');
    }

    // Generate content using OpenAI
    const completion = await openai.chat.completions.create({
      model: 'gpt-4',
      messages: [
        {
          role: 'system',
          content: `You are an AI tutor for the Flaire study platform. Generate educational content for ${subject} at ${difficulty || 'intermediate'} level.`
        },
        {
          role: 'user',
          content: prompt
        }
      ],
      max_tokens: 1000,
      temperature: 0.7,
    });

    const generatedContent = completion.choices[0]?.message?.content || '';

    // Log the interaction
    await admin.firestore().collection('ai_interactions').add({
      userId: context.auth.uid,
      prompt,
      subject,
      difficulty,
      response: generatedContent,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });

    return {
      content: generatedContent,
      subject,
      difficulty,
    };
  } catch (error) {
    console.error('Error generating study content:', error);
    throw new functions.https.HttpsError('internal', 'Failed to generate study content');
  }
});

/**
 * Generate exam questions using ChatGPT
 */
export const generateExamQuestions = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  try {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
    }

    const { subject, topic, difficulty, questionCount } = data;

    if (!subject || !topic || !questionCount) {
      throw new functions.https.HttpsError('invalid-argument', 'Subject, topic, and question count are required');
    }

    const prompt = `Generate ${questionCount} ${difficulty || 'medium'} difficulty exam questions about ${topic} in ${subject}. 
    Format each question as JSON with: question, options (array of 4), correctAnswer (index), explanation.`;

    const completion = await openai.chat.completions.create({
      model: 'gpt-4',
      messages: [
        {
          role: 'system',
          content: 'You are an expert exam question generator. Create high-quality, educational exam questions.'
        },
        {
          role: 'user',
          content: prompt
        }
      ],
      max_tokens: 2000,
      temperature: 0.5,
    });

    const response = completion.choices[0]?.message?.content || '';
    
    // Parse the response (assuming it's JSON)
    let questions;
    try {
      questions = JSON.parse(response);
    } catch (parseError) {
      // If parsing fails, create a simple structure
      questions = [{
        question: response,
        options: ['Option A', 'Option B', 'Option C', 'Option D'],
        correctAnswer: 0,
        explanation: 'Generated question'
      }];
    }

    // Save the generated questions
    const examRef = await admin.firestore().collection('generated_exams').add({
      userId: context.auth.uid,
      subject,
      topic,
      difficulty,
      questionCount,
      questions,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return {
      examId: examRef.id,
      questions,
      subject,
      topic,
      difficulty,
    };
  } catch (error) {
    console.error('Error generating exam questions:', error);
    throw new functions.https.HttpsError('internal', 'Failed to generate exam questions');
  }
});

// ============================================================================
// NOTIFICATION FUNCTIONS
// ============================================================================

/**
 * Send push notification to user
 */
export const sendNotification = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  try {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
    }

    const { userId, title, body, data: notificationData } = data;

    if (!userId || !title || !body) {
      throw new functions.https.HttpsError('invalid-argument', 'User ID, title, and body are required');
    }

    // Get user's FCM token
    const userDoc = await admin.firestore().collection('users').doc(userId).get();
    const fcmToken = userDoc.data()?.fcmToken;

    if (!fcmToken) {
      throw new functions.https.HttpsError('not-found', 'User FCM token not found');
    }

    // Send notification
    const message = {
      token: fcmToken,
      notification: {
        title,
        body,
      },
      data: notificationData || {},
    };

    const response = await admin.messaging().send(message);

    // Save notification to database
    await admin.firestore().collection('notifications').add({
      userId,
      title,
      body,
      data: notificationData,
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
      fcmResponse: response,
    });

    return { success: true, messageId: response };
  } catch (error) {
    console.error('Error sending notification:', error);
    throw new functions.https.HttpsError('internal', 'Failed to send notification');
  }
});

// ============================================================================
// ANALYTICS FUNCTIONS
// ============================================================================

/**
 * Process user analytics
 */
export const processAnalytics = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  try {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
    }

    const { eventType, eventData } = data;

    if (!eventType) {
      throw new functions.https.HttpsError('invalid-argument', 'Event type is required');
    }

    // Process analytics based on event type
    const analyticsRef = await admin.firestore().collection('processed_analytics').add({
      userId: context.auth.uid,
      eventType,
      eventData,
      processedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { success: true, analyticsId: analyticsRef.id };
  } catch (error) {
    console.error('Error processing analytics:', error);
    throw new functions.https.HttpsError('internal', 'Failed to process analytics');
  }
});

// ============================================================================
// TRIGGER FUNCTIONS
// ============================================================================

/**
 * Triggered when a new user signs up
 */
export const onUserCreate = functions.auth.user().onCreate(async (user: admin.auth.UserRecord) => {
  try {
    // Create user document
    await admin.firestore().collection('users').doc(user.uid).set({
      email: user.email,
      displayName: user.displayName,
      photoURL: user.photoURL,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      lastLoginAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Create student profile
    await admin.firestore().collection('student_profiles').doc(user.uid).set({
      userId: user.uid,
      subjects: [],
      studyGoals: [],
      preferences: {
        notifications: true,
        darkMode: false,
        language: 'en',
      },
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log('User created:', user.uid);
  } catch (error) {
    console.error('Error creating user:', error);
  }
});

/**
 * Triggered when a study session is completed
 */
export const onStudySessionComplete = functions.firestore
  .document('study_sessions/{sessionId}')
  .onUpdate(async (change: functions.Change<functions.firestore.DocumentSnapshot>, context: functions.EventContext) => {
    try {
      const before = change.before.data();
      const after = change.after.data();

      // Check if session was just completed
      if (!before || !after) {
        return;
      }

      if (before.status !== 'completed' && after.status === 'completed') {
        const userId = after.userId;
        const sessionData = after;

        // Update user statistics
        await admin.firestore().collection('users').doc(userId).update({
          totalStudyTime: admin.firestore.FieldValue.increment(sessionData.duration || 0),
          totalSessions: admin.firestore.FieldValue.increment(1),
          lastStudySession: admin.firestore.FieldValue.serverTimestamp(),
        });

        // Check for achievements
        await checkAchievements(userId, sessionData);

        console.log('Study session completed:', context.params.sessionId);
      }
    } catch (error) {
      console.error('Error processing study session completion:', error);
    }
  });

/**
 * Check and award achievements
 */
async function checkAchievements(userId: string, sessionData: any): Promise<void> {
  try {
    const userDoc = await admin.firestore().collection('users').doc(userId).get();
    const userData = userDoc.data();

    if (!userData) return;

    const achievements = [];

    // Check for study streak achievement
    if (userData.studyStreak >= 7) {
      achievements.push('study_streak_7');
    }

    // Check for total study time achievement
    if (userData.totalStudyTime >= 1000) { // 1000 minutes
      achievements.push('study_time_1000');
    }

    // Award achievements
    for (const achievementId of achievements) {
      await admin.firestore().collection('user_achievements').add({
        userId,
        achievementId,
        awardedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  } catch (error) {
    console.error('Error checking achievements:', error);
  }
}

// ============================================================================
// HTTP FUNCTIONS
// ============================================================================

/**
 * Health check endpoint
 */
app.get('/health', (req, res) => {
  res.status(200).json({ status: 'healthy', timestamp: new Date().toISOString() });
});

/**
 * AI chat endpoint
 */
app.post('/chat', async (req, res) => {
  try {
    const { message, userId, context: chatContext } = req.body;

    if (!message || !userId) {
      return res.status(400).json({ error: 'Message and userId are required' });
    }

    const completion = await openai.chat.completions.create({
      model: 'gpt-4',
      messages: [
        {
          role: 'system',
          content: 'You are an AI tutor for the Flaire study platform. Help students learn effectively.'
        },
        {
          role: 'user',
          content: message
        }
      ],
      max_tokens: 500,
      temperature: 0.7,
    });

    const response = completion.choices[0]?.message?.content || '';

    // Save chat interaction
    await admin.firestore().collection('chat_interactions').add({
      userId,
      message,
      response,
      context: chatContext,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });

    return res.json({ response });
  } catch (error) {
    console.error('Error in chat endpoint:', error);
    return res.status(500).json({ error: 'Internal server error' });
  }
});

export const api = functions.https.onRequest(app);

// ============================================================================
// PAYMENT WEBHOOKS
// ============================================================================

// Import and export webhook handlers
export { stripeWebhook } from './stripe-webhook';
export { flutterwaveWebhook } from './flutterwave-webhook';

// ============================================================================
// AI PROXY FUNCTIONS (Secure backend for AI API calls)
// ============================================================================
export {
  claudeChat,
  openaiChat,
  geminiChat,
  geminiGenerateImage,
  geminiGenerateVideo,
  checkVideoStatus,
  aiCompletion,
  getAIUsageStats,
} from './ai-proxy';

// ============================================================================
// CONTENT MODERATION FUNCTIONS (User safety)
// ============================================================================
export {
  moderateContent,
  reportContent,
} from './content-moderation';
