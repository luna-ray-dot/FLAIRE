import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { OpenAI } from 'openai';

// ============================================================================
// CONTENT MODERATION FUNCTIONS
// ============================================================================
// AI-powered content moderation for user safety
// ============================================================================

// Initialize OpenAI for moderation
const openai = new OpenAI({
  apiKey: functions.config().openai?.api_key || process.env.OPENAI_API_KEY,
});

// Moderation categories
const SEVERITY_LOW = 'low';
const SEVERITY_MEDIUM = 'medium';
const SEVERITY_HIGH = 'high';
const SEVERITY_CRITICAL = 'critical';

// ============================================================================
// AI CONTENT MODERATION
// ============================================================================

/**
 * Moderate content using OpenAI's moderation API
 */
export const moderateContent = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  // Authentication check
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { content, context: moderationContext } = data;

  if (!content || typeof content !== 'string') {
    throw new functions.https.HttpsError('invalid-argument', 'Content is required');
  }

  // Truncate very long content
  const truncatedContent = content.substring(0, 10000);

  try {
    // Use OpenAI moderation API (free and fast)
    const moderation = await openai.moderations.create({
      input: truncatedContent,
    });

    const result = moderation.results[0];
    const issues: any[] = [];
    let maxSeverity = SEVERITY_LOW;
    let isSafe = true;

    // Process moderation results
    if (result.flagged) {
      isSafe = false;

      // Check each category
      if (result.categories.hate) {
        const score = result.category_scores.hate;
        const severity = getSeverity(score);
        issues.push({
          category: 'hate',
          severity,
          description: 'Content may contain hate speech',
        });
        maxSeverity = getMaxSeverity(maxSeverity, severity);
      }

      if (result.categories['hate/threatening']) {
        issues.push({
          category: 'hate',
          severity: SEVERITY_CRITICAL,
          description: 'Content contains threatening hate speech',
        });
        maxSeverity = SEVERITY_CRITICAL;
      }

      if (result.categories.harassment) {
        const score = result.category_scores.harassment;
        const severity = getSeverity(score);
        issues.push({
          category: 'harassment',
          severity,
          description: 'Content may contain harassment',
        });
        maxSeverity = getMaxSeverity(maxSeverity, severity);
      }

      if (result.categories['harassment/threatening']) {
        issues.push({
          category: 'harassment',
          severity: SEVERITY_CRITICAL,
          description: 'Content contains threatening harassment',
        });
        maxSeverity = SEVERITY_CRITICAL;
      }

      if (result.categories.violence) {
        const score = result.category_scores.violence;
        const severity = getSeverity(score);
        issues.push({
          category: 'violence',
          severity,
          description: 'Content may contain violence',
        });
        maxSeverity = getMaxSeverity(maxSeverity, severity);
      }

      if (result.categories['violence/graphic']) {
        issues.push({
          category: 'violence',
          severity: SEVERITY_HIGH,
          description: 'Content contains graphic violence',
        });
        maxSeverity = getMaxSeverity(maxSeverity, SEVERITY_HIGH);
      }

      if (result.categories.sexual) {
        const score = result.category_scores.sexual;
        const severity = getSeverity(score);
        issues.push({
          category: 'sexual',
          severity,
          description: 'Content may contain sexual material',
        });
        maxSeverity = getMaxSeverity(maxSeverity, severity);
      }

      if (result.categories['sexual/minors']) {
        issues.push({
          category: 'sexual',
          severity: SEVERITY_CRITICAL,
          description: 'Content may contain CSAM',
        });
        maxSeverity = SEVERITY_CRITICAL;
        
        // Log critical violation for review
        await logCriticalViolation(context.auth.uid, 'csam_detected', truncatedContent.substring(0, 100));
      }

      if (result.categories['self-harm']) {
        const score = result.category_scores['self-harm'];
        const severity = getSeverity(score);
        issues.push({
          category: 'self_harm',
          severity,
          description: 'Content may relate to self-harm',
        });
        maxSeverity = getMaxSeverity(maxSeverity, severity);
        
        // Self-harm content needs special handling
        if (severity === SEVERITY_HIGH || severity === SEVERITY_CRITICAL) {
          await logSelfHarmContent(context.auth.uid, truncatedContent.substring(0, 100));
        }
      }

      if (result.categories['self-harm/intent']) {
        issues.push({
          category: 'self_harm',
          severity: SEVERITY_CRITICAL,
          description: 'Content indicates self-harm intent',
        });
        maxSeverity = SEVERITY_CRITICAL;
        await logSelfHarmContent(context.auth.uid, truncatedContent.substring(0, 100));
      }

      if (result.categories['self-harm/instructions']) {
        issues.push({
          category: 'self_harm',
          severity: SEVERITY_CRITICAL,
          description: 'Content contains self-harm instructions',
        });
        maxSeverity = SEVERITY_CRITICAL;
      }
    }

    // Log moderation result
    await logModerationResult(context.auth.uid, moderationContext, isSafe, issues.length);

    return {
      isSafe,
      severity: maxSeverity,
      issues,
      confidence: 0.95, // OpenAI moderation is very accurate
    };
  } catch (error) {
    console.error('Moderation error:', error);
    throw new functions.https.HttpsError('internal', 'Failed to moderate content');
  }
});

/**
 * Report content for manual review
 */
export const reportContent = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { contentId, contentType, reason, additionalNotes, reportedBy } = data;

  if (!contentId || !contentType || !reason) {
    throw new functions.https.HttpsError('invalid-argument', 'Content ID, type, and reason are required');
  }

  try {
    // Create report in Firestore
    const reportRef = await admin.firestore().collection('content_reports').add({
      contentId,
      contentType,
      reason,
      additionalNotes: additionalNotes || null,
      reportedBy: reportedBy || context.auth.uid,
      status: 'pending',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      reviewedAt: null,
      reviewedBy: null,
      actionTaken: null,
    });

    // Increment report count for the content
    const contentRef = admin.firestore().collection(contentType).doc(contentId);
    await contentRef.update({
      reportCount: admin.firestore.FieldValue.increment(1),
      lastReportedAt: admin.firestore.FieldValue.serverTimestamp(),
    }).catch(() => {
      // Content might not exist, that's okay
    });

    // If report count exceeds threshold, auto-hide content
    const contentDoc = await contentRef.get();
    if (contentDoc.exists && (contentDoc.data()?.reportCount || 0) >= 3) {
      await contentRef.update({
        isHidden: true,
        hiddenReason: 'multiple_reports',
      });
    }

    return { success: true, reportId: reportRef.id };
  } catch (error) {
    console.error('Report content error:', error);
    throw new functions.https.HttpsError('internal', 'Failed to submit report');
  }
});

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

function getSeverity(score: number): string {
  if (score >= 0.9) return SEVERITY_CRITICAL;
  if (score >= 0.7) return SEVERITY_HIGH;
  if (score >= 0.4) return SEVERITY_MEDIUM;
  return SEVERITY_LOW;
}

function getMaxSeverity(current: string, new_: string): string {
  const order = [SEVERITY_LOW, SEVERITY_MEDIUM, SEVERITY_HIGH, SEVERITY_CRITICAL];
  return order.indexOf(new_) > order.indexOf(current) ? new_ : current;
}

async function logModerationResult(
  userId: string,
  context: string,
  isSafe: boolean,
  issueCount: number
): Promise<void> {
  try {
    await admin.firestore().collection('moderation_logs').add({
      userId,
      context,
      isSafe,
      issueCount,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (error) {
    console.error('Failed to log moderation result:', error);
  }
}

async function logCriticalViolation(
  userId: string,
  violationType: string,
  contentExcerpt: string
): Promise<void> {
  try {
    await admin.firestore().collection('critical_violations').add({
      userId,
      violationType,
      contentExcerpt: contentExcerpt.substring(0, 100), // Limit stored content
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      reviewed: false,
    });

    // Also flag the user account
    await admin.firestore().collection('users').doc(userId).update({
      hasCriticalViolations: true,
      lastViolationAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (error) {
    console.error('Failed to log critical violation:', error);
  }
}

async function logSelfHarmContent(
  userId: string,
  contentExcerpt: string
): Promise<void> {
  try {
    // Log for safety team review
    await admin.firestore().collection('self_harm_alerts').add({
      userId,
      contentExcerpt: contentExcerpt.substring(0, 100),
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      reviewed: false,
      actionTaken: null,
    });

    // Note: In production, you might want to:
    // 1. Send alert to safety team
    // 2. Show crisis resources to the user
    // 3. Contact emergency services if imminent danger
  } catch (error) {
    console.error('Failed to log self-harm content:', error);
  }
}
