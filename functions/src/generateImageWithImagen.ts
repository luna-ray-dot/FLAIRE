import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import { v4 as uuidv4 } from "uuid";

// Initialize admin if not already
if (!admin.apps.length) {
  admin.initializeApp();
}

// Configuration
const PROJECT_ID = "maxx-a1e63";
const LOCATION = "us-central1";
// Use default Firebase Storage bucket (already exists)
const BUCKET_NAME = `${PROJECT_ID}.appspot.com`;

// Imagen 4 model endpoint (latest image generation model - 2025)
// Available models:
// - imagen-4.0-generate-001 (standard - balanced quality and speed)
// - imagen-4.0-ultra-generate-001 (ultra - highest quality)
// - imagen-4.0-fast-generate-001 (fast - optimized for speed)
const ENDPOINT = `projects/${PROJECT_ID}/locations/${LOCATION}/publishers/google/models/imagen-4.0-generate-001`;

// Lazy-loaded client and helpers to avoid cold start timeout
let predictionClient: any = null;
let helpers: any = null;

function getPredictionClient() {
  if (!predictionClient) {
    const aiplatform = require("@google-cloud/aiplatform");
    const { PredictionServiceClient } = aiplatform.v1;
    helpers = aiplatform.helpers;
    predictionClient = new PredictionServiceClient({
      apiEndpoint: `${LOCATION}-aiplatform.googleapis.com`,
    });
  }
  return predictionClient;
}

/**
 * Firebase Callable Function: generateImageWithImagen
 * Calls Vertex AI Imagen 4, saves result to GCS, returns signed URL
 */
export const generateImageWithImagen = functions
  .runWith({
    enforceAppCheck: false, // Temporarily disabled for development
    memory: "512MB",
    timeoutSeconds: 120,
  })
  .region("us-central1")
  .https.onCall(async (data, context) => {
    // Optional: require authentication
    // if (!context.auth) {
    //   throw new functions.https.HttpsError("unauthenticated", "User must be authenticated");
    // }

    const prompt = data.prompt as string | undefined;
    const enhance = data.enhance !== false; // default true
    const width = (data.width as number) || 1024;
    const height = (data.height as number) || 1024;

    if (!prompt || prompt.trim().length === 0) {
      throw new functions.https.HttpsError("invalid-argument", "prompt is required");
    }

    // Build enhanced prompt if requested
    const finalPrompt = enhance
      ? `${prompt}, masterpiece, high quality, detailed, 8k resolution, professional, photorealistic`
      : prompt;

    // Determine aspect ratio from width/height
    let aspectRatio = "1:1";
    if (width > height) aspectRatio = "16:9";
    else if (height > width) aspectRatio = "9:16";

    try {
      const client = getPredictionClient();

      // Prepare request for Imagen 3 using protobuf Value wrappers
      const instanceValue = helpers.toValue({
        prompt: finalPrompt,
      });

      const parametersValue = helpers.toValue({
        sampleCount: 1,
        aspectRatio,
        safetyFilterLevel: "block_some",
        personGeneration: "allow_adult",
      });

      const request = {
        endpoint: ENDPOINT,
        instances: [instanceValue],
        parameters: parametersValue,
      };

      functions.logger.info("Calling Imagen 4 with prompt:", finalPrompt);

      const [response] = await client.predict(request);

      const predictions = response.predictions;
      if (!predictions || predictions.length === 0) {
        throw new functions.https.HttpsError("internal", "No predictions returned from Imagen 4");
      }

      // Extract base64 image from protobuf response
      const prediction = predictions[0];
      const imageBase64 = prediction.structValue?.fields?.bytesBase64Encoded?.stringValue 
                       || prediction.bytesBase64Encoded;
      if (!imageBase64) {
        throw new functions.https.HttpsError("internal", "No image data in prediction");
      }

      // Decode base64 to buffer
      const imageBuffer = Buffer.from(imageBase64, "base64");

      // Upload to Cloud Storage
      const bucket = admin.storage().bucket(BUCKET_NAME);
      const fileName = `generated/${uuidv4()}.png`;
      const file = bucket.file(fileName);

      await file.save(imageBuffer, {
        metadata: {
          contentType: "image/png",
        },
      });

      // Generate signed URL (valid for 1 hour)
      const [signedUrl] = await file.getSignedUrl({
        action: "read",
        expires: Date.now() + 60 * 60 * 1000, // 1 hour
      });

      functions.logger.info("Image generated and uploaded:", fileName);

      return { imageUrl: signedUrl };
    } catch (error: any) {
      functions.logger.error("Imagen 4 error:", error);
      throw new functions.https.HttpsError("internal", error.message || "Image generation failed");
    }
  });
