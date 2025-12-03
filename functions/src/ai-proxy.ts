import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { OpenAI } from 'openai';

// ============================================================================
// AI PROXY SERVICE - SECURE BACKEND FOR ALL AI API CALLS
// ============================================================================
// This module proxies all AI API calls through Firebase Functions
// to keep API keys secure on the server and enable rate limiting.
// ============================================================================

// Initialize clients (API keys from Firebase config - NOT exposed to client)
const openai = new OpenAI({
  apiKey: functions.config().openai?.api_key || process.env.OPENAI_API_KEY,
});

// Claude/Anthropic configuration
const claudeConfig = {
  apiKey: functions.config().anthropic?.api_key || process.env.CLAUDE_API_KEY,
  baseUrl: 'https://api.anthropic.com/v1',
  version: '2023-06-01',
};

// Gemini configuration
const geminiConfig = {
  apiKey: functions.config().google?.gemini_api_key || process.env.GEMINI_API_KEY,
  baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
};

// SendGrid configuration (for future email proxy functions)
const _sendgridConfig = {
  apiKey: functions.config().sendgrid?.api_key || process.env.SENDGRID_API_KEY,
};

// Export for use in email functions
export { _sendgridConfig as sendgridConfig };

// ============================================================================
// RATE LIMITING CONFIGURATION
// ============================================================================
interface RateLimitConfig {
  maxRequests: number;
  windowMs: number;
}

const rateLimits: Record<string, RateLimitConfig> = {
  'chat': { maxRequests: 50, windowMs: 60000 },           // 50 requests per minute
  'generate': { maxRequests: 20, windowMs: 60000 },       // 20 generations per minute
  'image': { maxRequests: 10, windowMs: 60000 },          // 10 images per minute
  'video': { maxRequests: 3, windowMs: 300000 },          // 3 videos per 5 minutes
  'default': { maxRequests: 100, windowMs: 60000 },       // 100 requests per minute default
};

// Rate limit check function
async function checkRateLimit(
  userId: string,
  endpoint: string
): Promise<{ allowed: boolean; remaining: number; resetAt: number }> {
  const config = rateLimits[endpoint] || rateLimits['default'];
  const now = Date.now();
  const windowStart = now - config.windowMs;
  
  const rateLimitRef = admin.firestore()
    .collection('rate_limits')
    .doc(userId)
    .collection('endpoints')
    .doc(endpoint);
  
  const doc = await rateLimitRef.get();
  const data = doc.data();
  
  if (!data || data.windowStart < windowStart) {
    // New window - reset counter
    await rateLimitRef.set({
      count: 1,
      windowStart: now,
      windowEnd: now + config.windowMs,
    });
    return { allowed: true, remaining: config.maxRequests - 1, resetAt: now + config.windowMs };
  }
  
  if (data.count >= config.maxRequests) {
    // Rate limited
    return { allowed: false, remaining: 0, resetAt: data.windowEnd };
  }
  
  // Increment counter
  await rateLimitRef.update({
    count: admin.firestore.FieldValue.increment(1),
  });
  
  return { 
    allowed: true, 
    remaining: config.maxRequests - data.count - 1, 
    resetAt: data.windowEnd 
  };
}

// Log AI usage for billing/analytics
async function logAIUsage(
  userId: string,
  service: string,
  model: string,
  inputTokens: number,
  outputTokens: number,
  cost: number
): Promise<void> {
  await admin.firestore().collection('ai_usage').add({
    userId,
    service,
    model,
    inputTokens,
    outputTokens,
    cost,
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
  });
}

// ============================================================================
// CLAUDE API PROXY
// ============================================================================
export const claudeChat = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  // Authentication check
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  // Rate limit check
  const rateLimit = await checkRateLimit(context.auth.uid, 'chat');
  if (!rateLimit.allowed) {
    throw new functions.https.HttpsError(
      'resource-exhausted',
      `Rate limit exceeded. Try again at ${new Date(rateLimit.resetAt).toISOString()}`
    );
  }

  const { messages, model, maxTokens, temperature, systemPrompt } = data;

  if (!messages || !Array.isArray(messages)) {
    throw new functions.https.HttpsError('invalid-argument', 'Messages array is required');
  }

  if (!claudeConfig.apiKey) {
    throw new functions.https.HttpsError('failed-precondition', 'Claude API key not configured');
  }

  try {
    const response = await fetch(`${claudeConfig.baseUrl}/messages`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': claudeConfig.apiKey,
        'anthropic-version': claudeConfig.version,
      },
      body: JSON.stringify({
        model: model || 'claude-sonnet-4-20250514',
        max_tokens: maxTokens || 4096,
        temperature: temperature || 0.7,
        system: systemPrompt || 'You are an AI tutor for the Flaire study platform. Help students learn effectively.',
        messages: messages,
      }),
    });

    if (!response.ok) {
      const error = await response.text();
      console.error('Claude API error:', error);
      throw new functions.https.HttpsError('internal', 'Claude API request failed');
    }

    const result = await response.json() as any;

    // Log usage
    const inputTokens = result.usage?.input_tokens || 0;
    const outputTokens = result.usage?.output_tokens || 0;
    const cost = (inputTokens * 0.000003) + (outputTokens * 0.000015); // Sonnet 4 pricing
    await logAIUsage(context.auth.uid, 'claude', model || 'claude-sonnet-4', inputTokens, outputTokens, cost);

    return {
      content: result.content[0]?.text || '',
      usage: result.usage,
      model: result.model,
      rateLimitRemaining: rateLimit.remaining,
    };
  } catch (error) {
    console.error('Claude proxy error:', error);
    throw new functions.https.HttpsError('internal', 'Failed to process Claude request');
  }
});

// ============================================================================
// OPENAI API PROXY
// ============================================================================
export const openaiChat = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const rateLimit = await checkRateLimit(context.auth.uid, 'chat');
  if (!rateLimit.allowed) {
    throw new functions.https.HttpsError(
      'resource-exhausted',
      `Rate limit exceeded. Try again at ${new Date(rateLimit.resetAt).toISOString()}`
    );
  }

  const { messages, model, maxTokens, temperature, functions: funcs } = data;

  if (!messages || !Array.isArray(messages)) {
    throw new functions.https.HttpsError('invalid-argument', 'Messages array is required');
  }

  try {
    const completion = await openai.chat.completions.create({
      model: model || 'gpt-4-turbo-preview',
      messages: messages,
      max_tokens: maxTokens || 4096,
      temperature: temperature || 0.7,
      ...(funcs && { functions: funcs }),
    });

    const inputTokens = completion.usage?.prompt_tokens || 0;
    const outputTokens = completion.usage?.completion_tokens || 0;
    const cost = (inputTokens * 0.00001) + (outputTokens * 0.00003); // GPT-4 Turbo pricing
    await logAIUsage(context.auth.uid, 'openai', model || 'gpt-4-turbo', inputTokens, outputTokens, cost);

    return {
      content: completion.choices[0]?.message?.content || '',
      functionCall: completion.choices[0]?.message?.function_call,
      usage: completion.usage,
      model: completion.model,
      rateLimitRemaining: rateLimit.remaining,
    };
  } catch (error) {
    console.error('OpenAI proxy error:', error);
    throw new functions.https.HttpsError('internal', 'Failed to process OpenAI request');
  }
});

// ============================================================================
// GEMINI TEXT API PROXY
// ============================================================================
export const geminiChat = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const rateLimit = await checkRateLimit(context.auth.uid, 'chat');
  if (!rateLimit.allowed) {
    throw new functions.https.HttpsError(
      'resource-exhausted',
      `Rate limit exceeded. Try again at ${new Date(rateLimit.resetAt).toISOString()}`
    );
  }

  const { contents, model, maxTokens, temperature } = data;

  if (!contents || !Array.isArray(contents)) {
    throw new functions.https.HttpsError('invalid-argument', 'Contents array is required');
  }

  if (!geminiConfig.apiKey) {
    throw new functions.https.HttpsError('failed-precondition', 'Gemini API key not configured');
  }

  try {
    const modelName = model || 'gemini-2.0-flash-exp';
    const response = await fetch(
      `${geminiConfig.baseUrl}/models/${modelName}:generateContent?key=${geminiConfig.apiKey}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents,
          generationConfig: {
            maxOutputTokens: maxTokens || 4096,
            temperature: temperature || 0.7,
          },
        }),
      }
    );

    if (!response.ok) {
      const error = await response.text();
      console.error('Gemini API error:', error);
      throw new functions.https.HttpsError('internal', 'Gemini API request failed');
    }

    const result = await response.json() as any;
    const text = result.candidates?.[0]?.content?.parts?.[0]?.text || '';

    // Log usage (estimate tokens)
    const inputTokens = JSON.stringify(contents).length / 4;
    const outputTokens = text.length / 4;
    const cost = (inputTokens + outputTokens) * 0.0000001; // Gemini pricing
    await logAIUsage(context.auth.uid, 'gemini', modelName, inputTokens, outputTokens, cost);

    return {
      content: text,
      model: modelName,
      rateLimitRemaining: rateLimit.remaining,
    };
  } catch (error) {
    console.error('Gemini proxy error:', error);
    throw new functions.https.HttpsError('internal', 'Failed to process Gemini request');
  }
});

// ============================================================================
// GEMINI IMAGE GENERATION PROXY (Imagen 3)
// ============================================================================
export const geminiGenerateImage = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const rateLimit = await checkRateLimit(context.auth.uid, 'image');
  if (!rateLimit.allowed) {
    throw new functions.https.HttpsError(
      'resource-exhausted',
      `Rate limit exceeded. Try again at ${new Date(rateLimit.resetAt).toISOString()}`
    );
  }

  const { prompt, aspectRatio, numberOfImages } = data;

  if (!prompt) {
    throw new functions.https.HttpsError('invalid-argument', 'Prompt is required');
  }

  if (!geminiConfig.apiKey) {
    throw new functions.https.HttpsError('failed-precondition', 'Gemini API key not configured');
  }

  try {
    const response = await fetch(
      `${geminiConfig.baseUrl}/models/imagen-3.0-generate-002:generateImages?key=${geminiConfig.apiKey}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          prompt: { text: prompt },
          sampleCount: numberOfImages || 1,
          aspectRatio: aspectRatio || '1:1',
          safetyFilterLevel: 'block_some',
          personGeneration: 'allow_adult',
        }),
      }
    );

    if (!response.ok) {
      const error = await response.text();
      console.error('Imagen API error:', error);
      throw new functions.https.HttpsError('internal', 'Image generation failed');
    }

    const result = await response.json() as any;

    // Log usage
    const cost = 0.02 * (numberOfImages || 1); // ~$0.02 per image
    await logAIUsage(context.auth.uid, 'gemini-imagen', 'imagen-3', 0, 0, cost);

    return {
      images: result.images || [],
      rateLimitRemaining: rateLimit.remaining,
    };
  } catch (error) {
    console.error('Imagen proxy error:', error);
    throw new functions.https.HttpsError('internal', 'Failed to generate images');
  }
});

// ============================================================================
// GEMINI VIDEO GENERATION PROXY (Veo 3)
// ============================================================================
export const geminiGenerateVideo = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const rateLimit = await checkRateLimit(context.auth.uid, 'video');
  if (!rateLimit.allowed) {
    throw new functions.https.HttpsError(
      'resource-exhausted',
      `Rate limit exceeded. Try again at ${new Date(rateLimit.resetAt).toISOString()}`
    );
  }

  const { prompt, duration, aspectRatio } = data;

  if (!prompt) {
    throw new functions.https.HttpsError('invalid-argument', 'Prompt is required');
  }

  if (!geminiConfig.apiKey) {
    throw new functions.https.HttpsError('failed-precondition', 'Gemini API key not configured');
  }

  try {
    // Start video generation (async operation)
    const response = await fetch(
      `${geminiConfig.baseUrl}/models/veo-3.0-generate-preview:generateVideo?key=${geminiConfig.apiKey}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          prompt: { text: prompt },
          videoConfig: {
            aspectRatio: aspectRatio || '16:9',
            durationSec: duration || 5,
          },
        }),
      }
    );

    if (!response.ok) {
      const error = await response.text();
      console.error('Veo API error:', error);
      throw new functions.https.HttpsError('internal', 'Video generation failed');
    }

    const result = await response.json() as any;

    // Log usage
    const cost = 0.05; // ~$0.05 per video
    await logAIUsage(context.auth.uid, 'gemini-veo', 'veo-3', 0, 0, cost);

    return {
      operationId: result.name,
      status: 'processing',
      rateLimitRemaining: rateLimit.remaining,
    };
  } catch (error) {
    console.error('Veo proxy error:', error);
    throw new functions.https.HttpsError('internal', 'Failed to generate video');
  }
});

// ============================================================================
// CHECK VIDEO GENERATION STATUS
// ============================================================================
export const checkVideoStatus = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { operationId } = data;

  if (!operationId) {
    throw new functions.https.HttpsError('invalid-argument', 'Operation ID is required');
  }

  if (!geminiConfig.apiKey) {
    throw new functions.https.HttpsError('failed-precondition', 'Gemini API key not configured');
  }

  try {
    const response = await fetch(
      `${geminiConfig.baseUrl}/${operationId}?key=${geminiConfig.apiKey}`,
      { method: 'GET' }
    );

    if (!response.ok) {
      throw new functions.https.HttpsError('internal', 'Failed to check video status');
    }

    const result = await response.json() as any;

    return {
      done: result.done || false,
      video: result.response?.video,
      error: result.error,
    };
  } catch (error) {
    console.error('Video status check error:', error);
    throw new functions.https.HttpsError('internal', 'Failed to check video status');
  }
});

// ============================================================================
// GENERIC AI COMPLETION ENDPOINT (Routes to best available model)
// ============================================================================
export const aiCompletion = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const rateLimit = await checkRateLimit(context.auth.uid, 'chat');
  if (!rateLimit.allowed) {
    throw new functions.https.HttpsError(
      'resource-exhausted',
      `Rate limit exceeded. Try again at ${new Date(rateLimit.resetAt).toISOString()}`
    );
  }

  const { prompt, systemPrompt, preferredProvider, maxTokens, temperature } = data;

  if (!prompt) {
    throw new functions.https.HttpsError('invalid-argument', 'Prompt is required');
  }

  // Try providers in order of preference
  const providers = preferredProvider 
    ? [preferredProvider, 'claude', 'openai', 'gemini']
    : ['claude', 'openai', 'gemini'];

  for (const provider of providers) {
    try {
      switch (provider) {
        case 'claude':
          if (claudeConfig.apiKey) {
            const claudeResponse = await fetch(`${claudeConfig.baseUrl}/messages`, {
              method: 'POST',
              headers: {
                'Content-Type': 'application/json',
                'x-api-key': claudeConfig.apiKey,
                'anthropic-version': claudeConfig.version,
              },
              body: JSON.stringify({
                model: 'claude-sonnet-4-20250514',
                max_tokens: maxTokens || 4096,
                temperature: temperature || 0.7,
                system: systemPrompt || 'You are a helpful AI assistant.',
                messages: [{ role: 'user', content: prompt }],
              }),
            });
            
            if (claudeResponse.ok) {
              const result = await claudeResponse.json() as any;
              const inputTokens = result.usage?.input_tokens || 0;
              const outputTokens = result.usage?.output_tokens || 0;
              await logAIUsage(context.auth.uid, 'claude', 'claude-sonnet-4', inputTokens, outputTokens, 
                (inputTokens * 0.000003) + (outputTokens * 0.000015));
              
              return {
                content: result.content[0]?.text || '',
                provider: 'claude',
                model: result.model,
                rateLimitRemaining: rateLimit.remaining,
              };
            }
          }
          break;

        case 'openai':
          if (openai) {
            const completion = await openai.chat.completions.create({
              model: 'gpt-4-turbo-preview',
              messages: [
                { role: 'system', content: systemPrompt || 'You are a helpful AI assistant.' },
                { role: 'user', content: prompt },
              ],
              max_tokens: maxTokens || 4096,
              temperature: temperature || 0.7,
            });
            
            const inputTokens = completion.usage?.prompt_tokens || 0;
            const outputTokens = completion.usage?.completion_tokens || 0;
            await logAIUsage(context.auth.uid, 'openai', 'gpt-4-turbo', inputTokens, outputTokens,
              (inputTokens * 0.00001) + (outputTokens * 0.00003));
            
            return {
              content: completion.choices[0]?.message?.content || '',
              provider: 'openai',
              model: completion.model,
              rateLimitRemaining: rateLimit.remaining,
            };
          }
          break;

        case 'gemini':
          if (geminiConfig.apiKey) {
            const geminiResponse = await fetch(
              `${geminiConfig.baseUrl}/models/gemini-2.0-flash-exp:generateContent?key=${geminiConfig.apiKey}`,
              {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                  contents: [{ role: 'user', parts: [{ text: prompt }] }],
                  systemInstruction: { parts: [{ text: systemPrompt || 'You are a helpful AI assistant.' }] },
                  generationConfig: {
                    maxOutputTokens: maxTokens || 4096,
                    temperature: temperature || 0.7,
                  },
                }),
              }
            );
            
            if (geminiResponse.ok) {
              const result = await geminiResponse.json() as any;
              const text = result.candidates?.[0]?.content?.parts?.[0]?.text || '';
              await logAIUsage(context.auth.uid, 'gemini', 'gemini-2.0-flash', 
                prompt.length / 4, text.length / 4, 0.0001);
              
              return {
                content: text,
                provider: 'gemini',
                model: 'gemini-2.0-flash-exp',
                rateLimitRemaining: rateLimit.remaining,
              };
            }
          }
          break;
      }
    } catch (error) {
      console.error(`${provider} failed:`, error);
      continue;
    }
  }

  throw new functions.https.HttpsError('unavailable', 'All AI providers are currently unavailable');
});

// ============================================================================
// GET USER AI USAGE STATS
// ============================================================================
export const getAIUsageStats = functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { startDate, endDate } = data;

  try {
    let query = admin.firestore()
      .collection('ai_usage')
      .where('userId', '==', context.auth.uid);

    if (startDate) {
      query = query.where('timestamp', '>=', new Date(startDate));
    }
    if (endDate) {
      query = query.where('timestamp', '<=', new Date(endDate));
    }

    const snapshot = await query.get();
    
    const stats = {
      totalRequests: 0,
      totalCost: 0,
      byService: {} as Record<string, { requests: number; cost: number; tokens: number }>,
    };

    snapshot.docs.forEach(doc => {
      const usage = doc.data();
      stats.totalRequests++;
      stats.totalCost += usage.cost || 0;
      
      if (!stats.byService[usage.service]) {
        stats.byService[usage.service] = { requests: 0, cost: 0, tokens: 0 };
      }
      stats.byService[usage.service].requests++;
      stats.byService[usage.service].cost += usage.cost || 0;
      stats.byService[usage.service].tokens += (usage.inputTokens || 0) + (usage.outputTokens || 0);
    });

    return stats;
  } catch (error) {
    console.error('Error getting AI usage stats:', error);
    throw new functions.https.HttpsError('internal', 'Failed to get usage stats');
  }
});
