import * as admin from 'firebase-admin';

export interface RateLimitConfig {
  maxRequests: number;
  windowMs: number;
}

const DEFAULT_LIMIT: RateLimitConfig = { maxRequests: 30, windowMs: 60_000 };

export async function checkRateLimit(
  userId: string,
  endpoint: string,
  config: RateLimitConfig = DEFAULT_LIMIT
): Promise<{ allowed: boolean; remaining: number; resetAt: number }> {
  const now = Date.now();
  const windowStart = now - config.windowMs;

  const ref = admin.firestore()
    .collection('rate_limits')
    .doc(userId)
    .collection('endpoints')
    .doc(`browse_${endpoint}`);

  const doc = await ref.get();
  const data = doc.data() as any | undefined;

  if (!data || typeof data.windowStart !== 'number' || data.windowStart < windowStart) {
    await ref.set({
      count: 1,
      windowStart: now,
      windowEnd: now + config.windowMs,
    });
    return { allowed: true, remaining: config.maxRequests - 1, resetAt: now + config.windowMs };
  }

  if (data.count >= config.maxRequests) {
    return { allowed: false, remaining: 0, resetAt: data.windowEnd };
  }

  await ref.update({ count: admin.firestore.FieldValue.increment(1) });

  return {
    allowed: true,
    remaining: config.maxRequests - data.count - 1,
    resetAt: data.windowEnd,
  };
}
