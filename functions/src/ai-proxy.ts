import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { OpenAI } from 'openai';
import { File } from 'node:buffer';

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
export const geminiGenerateImage = functions
  .runWith({
    enforceAppCheck: false, // Temporarily disabled for development
    memory: "512MB",
    timeoutSeconds: 120,
  })
  .https.onCall(async (data: any, context: functions.https.CallableContext) => {
  // Authentication check - temporarily relaxed for development
  // if (!context.auth) {
  //   throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  // }

  const userId = context.auth?.uid || 'anonymous';
  const rateLimit = await checkRateLimit(userId, 'image');
  if (!rateLimit.allowed) {
    throw new functions.https.HttpsError(
      'resource-exhausted',
      `Rate limit exceeded. Try again at ${new Date(rateLimit.resetAt).toISOString()}`
    );
  }

  const { prompt, width, height, enhance } = data;

  if (!prompt) {
    throw new functions.https.HttpsError('invalid-argument', 'Prompt is required');
  }

  // FIXED: This function now delegates to generateImageWithImagen (Vertex AI)
  // The old endpoint (imagen-3.0-generate-002:generateImages) does not exist in public Gemini API
  // Imagen models are ONLY available via Vertex AI, not generativelanguage.googleapis.com
  
  try {
    functions.logger.info('geminiGenerateImage delegating to Vertex AI implementation...');
    
    // Import the proper Vertex AI function
    const { generateImageWithImagen } = require('./generateImageWithImagen');
    
    // Call the function directly (same project context)
    const result = await generateImageWithImagen.run({ prompt, width, height, enhance }, { auth: { uid: userId } });
    
    // Log usage
    const cost = 0.04; // Imagen 4 cost per image
    await logAIUsage(userId, 'gemini-imagen', 'imagen-4', 0, 0, cost);

    return {
      imageUrl: result.imageUrl,
      rateLimitRemaining: rateLimit.remaining,
    };
  } catch (error) {
    console.error('Imagen proxy error:', error);
    throw new functions.https.HttpsError('internal', 'Failed to generate images');
  }
});

// ============================================================================
// OPENAI IMAGE GENERATION PROXY (GPT Image)
// ============================================================================

type GptImageQuality = 'low' | 'medium' | 'high' | 'auto';
type GptImageSize = '1024x1024' | '1536x1024' | '1024x1536' | 'auto';
type GptImageFormat = 'png' | 'jpeg' | 'webp';
type GptImageBackground = 'transparent' | 'opaque' | 'auto';

/**
 * Generate an image from a text prompt using GPT Image models.
 * Returns base64 image data (data[0].b64_json) + some metadata.
 */
export const openaiGenerateImage = functions
  .runWith({
    enforceAppCheck: false, // Temporarily disabled for development
    memory: '1GB',
    timeoutSeconds: 180,
  })
  .https.onCall(async (data: any, context: functions.https.CallableContext) => {
    const userId = context.auth?.uid || 'anonymous';
    const rateLimit = await checkRateLimit(userId, 'image');
    if (!rateLimit.allowed) {
      throw new functions.https.HttpsError(
        'resource-exhausted',
        `Rate limit exceeded. Try again at ${new Date(rateLimit.resetAt).toISOString()}`
      );
    }

    const {
      prompt,
      model,
      n,
      size,
      quality,
      outputFormat,
      background,
      // Optional client-provided context
      requestId,
    } = data ?? {};

    if (!prompt || typeof prompt !== 'string' || !prompt.trim()) {
      throw new functions.https.HttpsError('invalid-argument', 'prompt is required');
    }

    const selectedModel = (model as string) || 'gpt-image-1';
    const selectedN = Math.min(Math.max(Number(n ?? 1), 1), 4);
    const selectedSize: GptImageSize = (size as GptImageSize) || 'auto';
    // CRITICAL: Default to 'high' quality for better educational diagrams
    const selectedQuality: GptImageQuality = (quality as GptImageQuality) || 'high';
    const selectedOutputFormat: GptImageFormat = (outputFormat as GptImageFormat) || 'png';
    const selectedBackground: GptImageBackground = (background as GptImageBackground) || 'auto';
    // Note: outputCompression and moderation are deprecated - not used with dall-e-3

    // Enhanced logging for debugging
    console.log('🎨 OpenAI Image Generation Request:', {
      userId,
      model: selectedModel,
      size: selectedSize,
      quality: selectedQuality,
      promptPreview: prompt.substring(0, 120) + (prompt.length > 120 ? '...' : ''),
      promptLength: prompt.length,
      requestId: requestId || 'none',
    });

    try {
      // Use dall-e-3 which is widely available; gpt-image-1 requires org verification
      const actualModel = selectedModel === 'gpt-image-1' ? 'dall-e-3' : selectedModel;
      
      // For DALL-E 3, the Images API returns base64 by default when using response_format: b64_json
      const result = await openai.images.generate({
        model: actualModel,
        prompt,
        n: selectedN,
        size: selectedSize,
        quality: selectedQuality,
        response_format: 'b64_json', // Request base64 format
        // Note: do not send unsupported params like `output_format`/`output_compression`
      } as any);

      const first = result.data?.[0] as any;
      const b64 = first?.b64_json;

      if (!b64) {
        console.error('❌ OpenAI returned no b64_json data');
        throw new Error('OpenAI image generation returned no b64_json');
      }

      console.log('✅ Image generated successfully:', {
        model: actualModel,
        size: selectedSize,
        quality: selectedQuality,
        base64Length: b64.length,
      });

      // Log usage (best-effort; pricing may differ by model)
      const inputTokens = (result as any).usage?.input_tokens || 0;
      const outputTokens = (result as any).usage?.output_tokens || 0;
      const cost = 0; // TODO: optionally compute based on your pricing config
      await logAIUsage(userId, 'openai-image', actualModel, inputTokens, outputTokens, cost);

      return {
        imageBase64: b64,
        outputFormat: (result as any).output_format || selectedOutputFormat,
        size: (result as any).size || selectedSize,
        quality: (result as any).quality || selectedQuality,
        background: (result as any).background || selectedBackground,
        requestId: requestId || null,
        rateLimitRemaining: rateLimit.remaining,
      };
    } catch (error: any) {
      console.error('❌ OpenAI image generation failed:', {
        userId,
        error: error?.message || error,
        errorType: error?.type,
        errorCode: error?.code,
        promptPreview: prompt?.substring(0, 100),
      });
      
      // Surface detailed error to client for better debugging
      const errorMessage = error?.response?.data?.error?.message 
        || error?.message 
        || 'Failed to generate image';
      
      throw new functions.https.HttpsError('internal', errorMessage);
    }
  });

/**
 * Edit an image (optionally with a mask) using GPT Image models.
 * Input images are passed as base64 (no data URL prefix required).
 */
export const openaiEditImage = functions
  .runWith({
    enforceAppCheck: false, // Temporarily disabled for development
    memory: '1GB',
    timeoutSeconds: 180,
  })
  .https.onCall(async (data: any, context: functions.https.CallableContext) => {
    const userId = context.auth?.uid || 'anonymous';
    const rateLimit = await checkRateLimit(userId, 'image');
    if (!rateLimit.allowed) {
      throw new functions.https.HttpsError(
        'resource-exhausted',
        `Rate limit exceeded. Try again at ${new Date(rateLimit.resetAt).toISOString()}`
      );
    }

    const {
      prompt,
      imagesBase64,
      maskBase64,
      model,
      n,
      size,
      quality,
      outputFormat,
      background,
      inputFidelity,
      requestId,
    } = data ?? {};

    if (!prompt || typeof prompt !== 'string' || !prompt.trim()) {
      throw new functions.https.HttpsError('invalid-argument', 'prompt is required');
    }

    if (!imagesBase64 || !Array.isArray(imagesBase64) || imagesBase64.length === 0) {
      throw new functions.https.HttpsError('invalid-argument', 'imagesBase64 (array) is required');
    }

    const selectedModel = (model as string) || 'gpt-image-1';
    const selectedN = Math.min(Math.max(Number(n ?? 1), 1), 4);
    const selectedSize: GptImageSize = (size as GptImageSize) || 'auto';
    const selectedQuality: GptImageQuality = (quality as GptImageQuality) || 'auto';
    const selectedOutputFormat: GptImageFormat = (outputFormat as GptImageFormat) || 'png';
    const selectedBackground: GptImageBackground = (background as GptImageBackground) || 'auto';
    // Note: outputCompression and moderation are not used with dall-e-3

    // Convert base64 -> File using Web Blob
    const images = imagesBase64.map((b64: string, i: number) => {
      const buf = Buffer.from(b64, 'base64');
      return new File([buf], `image_${i}.png`, { type: 'image/png' });
    });

    let mask: File | undefined;
    if (maskBase64 && typeof maskBase64 === 'string') {
      const maskBuf = Buffer.from(maskBase64, 'base64');
      mask = new File([maskBuf], 'mask.png', { type: 'image/png' });
    }

    try {
        const result = await openai.images.edit({
        model: selectedModel,
        prompt,
        image: images,
        ...(mask ? { mask } : {}),
        n: selectedN,
        size: selectedSize,
        quality: selectedQuality,
        response_format: 'b64_json', // Request base64 format
        // Note: Not using outputCompression/moderation with dall-e-3
        ...(selectedBackground && selectedBackground !== 'auto' ? { background: selectedBackground } : {}),
        ...(inputFidelity ? { input_fidelity: inputFidelity } : {}),
      } as any);

      const first = result.data?.[0] as any;
      const b64 = first?.b64_json;

      if (!b64) {
        throw new Error('OpenAI image edit returned no b64_json');
      }

      const inputTokens = (result as any).usage?.input_tokens || 0;
      const outputTokens = (result as any).usage?.output_tokens || 0;
      const cost = 0;
      await logAIUsage(userId, 'openai-image-edit', selectedModel, inputTokens, outputTokens, cost);

      return {
        imageBase64: b64,
        outputFormat: (result as any).output_format || selectedOutputFormat,
        size: (result as any).size || selectedSize,
        quality: (result as any).quality || selectedQuality,
        background: (result as any).background || selectedBackground,
        requestId: requestId || null,
        rateLimitRemaining: rateLimit.remaining,
      };
    } catch (error: any) {
      console.error('OpenAI image edit proxy error:', error);
      throw new functions.https.HttpsError('internal', error?.message || 'Failed to edit image');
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
