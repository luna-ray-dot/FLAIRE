import 'dart:io';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../utils/logger.dart';
import '../config/ai_config.dart';

/// ImageGenerationService
/// Primary: Firebase Callable Function `generateImageWithImagen` (server runs Imagen 4 via Vertex AI)
/// Fallback 1: Direct Imagen 4 API via Google AI Studio
/// Fallback 2: Pollinations.ai
/// Fallback 3: Picsum (placeholder)
class ImageGenerationService {
  static final ImageGenerationService _instance =
      ImageGenerationService._internal();
  factory ImageGenerationService() => _instance;
  ImageGenerationService._internal();

  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 90),
    receiveTimeout: const Duration(seconds: 180),
  ));

  final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(region: 'us-central1');

  Future<String?> generateImage({
    required String prompt,
    int width = 1024,
    int height = 1024,
    bool enhance = true,
  }) async {
    Logger.info('🎨 generateImage: $prompt');

    // Try Firebase Cloud Function with Imagen 4 (Vertex AI - most reliable)
    final viaImagen = await _generateWithImagen4CloudFunction(prompt,
        width: width, height: height, enhance: enhance);
    if (viaImagen != null) return viaImagen;

    // Fallback: Direct Imagen 4 API via Google AI Studio
    final viaDirectImagen = await _generateWithImagen4Direct(prompt,
        width: width, height: height, enhance: enhance);
    if (viaDirectImagen != null) return viaDirectImagen;

    // Fallback: Pollinations.ai (free, reliable)
    final viaPoll = await _generateWithPollinations(prompt, width, height,
        enhance: enhance);
    if (viaPoll != null) return viaPoll;

    // Last resort: Picsum placeholder
    return await _generateWithPicsum(width, height);
  }

  /// Primary method: Firebase Cloud Function with Imagen 4 via Vertex AI
  Future<String?> _generateWithImagen4CloudFunction(String prompt,
      {int width = 1024, int height = 1024, bool enhance = true}) async {
    try {
      Logger.info('🔵 Trying Imagen 4 via Cloud Function...');
      final callable = _functions.httpsCallable(
        'generateImageWithImagen',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 120)),
      );
      final resp = await callable.call({
        'prompt': prompt,
        'width': width,
        'height': height,
        'enhance': enhance
      });
      final data = resp.data as Map<String, dynamic>?;
      final url = data?['imageUrl'] as String?;
      if (url == null || url.isEmpty) {
        Logger.warning('⚠️ Imagen 4 Cloud Function returned empty URL');
        return null;
      }
      Logger.info('✅ Imagen 4 Cloud Function success!');
      return await _downloadAndSave(url, 'imagen4_cf');
    } catch (e, st) {
      Logger.error('❌ Imagen 4 Cloud Function error: $e');
      Logger.error(st.toString());
      return null;
    }
  }

  /// Fallback: Direct Imagen 4 API via Google AI Studio
  Future<String?> _generateWithImagen4Direct(String prompt,
      {int width = 1024, int height = 1024, bool enhance = true}) async {
    try {
      final apiKey = AIConfig.geminiAPIKey;
      if (apiKey.isEmpty || apiKey == 'YOUR_GEMINI_API_KEY_HERE') {
        Logger.warning('⚠️ Gemini API key not configured for direct Imagen 4');
        return null;
      }

      Logger.info('🔵 Trying Imagen 4 direct API...');

      // Enhance prompt if requested
      final finalPrompt = enhance
          ? '$prompt, masterpiece, high quality, detailed, 8k resolution'
          : prompt;

      // Determine aspect ratio
      String aspectRatio = '1:1';
      if (width > height) {
        aspectRatio = '16:9';
      } else if (height > width) {
        aspectRatio = '9:16';
      }

      final response = await _dio.post(
        'https://generativelanguage.googleapis.com/v1beta/models/${AIConfig.geminiImageModel}:predict',
        queryParameters: {'key': apiKey},
        data: {
          'instances': [
            {'prompt': finalPrompt}
          ],
          'parameters': {
            'sampleCount': 1,
            'aspectRatio': aspectRatio,
            'safetySetting': 'block_some',
            'personGeneration': 'allow_adult',
          },
        },
        options: Options(
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 120),
        ),
      );

      if (response.statusCode != 200) {
        Logger.warning(
            '⚠️ Imagen 4 direct API returned ${response.statusCode}');
        return null;
      }

      // Parse Imagen 4 response
      final predictions = response.data['predictions'] as List? ?? [];
      for (final prediction in predictions) {
        if (prediction is Map<String, dynamic>) {
          final imageData = prediction['bytesBase64Encoded'] as String?;
          if (imageData != null && imageData.isNotEmpty) {
            final bytes = base64Decode(imageData);
            Logger.info('✅ Imagen 4 direct API success!');
            return await _saveImage(bytes, 'imagen4_direct');
          }
        }
      }

      Logger.warning('⚠️ Imagen 4 direct API returned no image data');
      return null;
    } catch (e) {
      Logger.error('❌ Imagen 4 direct API error: $e');
      return null;
    }
  }

  Future<String?> _generateWithPollinations(
      String prompt, int width, int height,
      {bool enhance = true}) async {
    try {
      final cleaned = prompt
          .replaceAll(
              RegExp(r'generate (an? )?image( of)?', caseSensitive: false), '')
          .replaceAll(
              RegExp(r'create (an? )?image( of)?', caseSensitive: false), '')
          .trim();
      final finalPrompt =
          enhance ? '$cleaned, masterpiece, photorealistic, 8k' : cleaned;
      final encoded = Uri.encodeComponent(finalPrompt);
      final url =
          'https://image.pollinations.ai/prompt/$encoded?width=$width&height=$height&nologo=true';

      final r = await _dio.get(url,
          options: Options(responseType: ResponseType.bytes));
      final bytes = r.data as List<int>?;
      if (bytes != null && bytes.length > 1024) {
        return await _saveImage(bytes, 'pollinations');
      }
      return null;
    } catch (e) {
      Logger.error('Pollinations failed: $e');
      return null;
    }
  }

  Future<String?> _generateWithPicsum(int width, int height) async {
    try {
      final r = await _dio.get('https://picsum.photos/$width/$height',
          options: Options(responseType: ResponseType.bytes));
      final bytes = r.data as List<int>?;
      if (bytes != null && bytes.length > 1024) {
        return await _saveImage(bytes, 'picsum');
      }
      return null;
    } catch (e) {
      Logger.error('Picsum failed: $e');
      return null;
    }
  }

  Future<String?> _downloadAndSave(String url, String source) async {
    try {
      final r = await _dio.get(url,
          options: Options(responseType: ResponseType.bytes));
      final bytes = r.data as List<int>?;
      if (bytes == null || bytes.isEmpty) return null;
      return await _saveImage(bytes, source);
    } catch (e) {
      Logger.error('Download failed: $e');
      return null;
    }
  }

  Future<String?> _saveImage(List<int> bytes, String source) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File(
          '${dir.path}/generated_${source}_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes);
      return file.path;
    } catch (e) {
      Logger.error('Save failed: $e');
      return null;
    }
  }
}
