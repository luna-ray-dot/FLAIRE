import 'dart:convert';
import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../utils/logger.dart';
import 'cache_service.dart';
import 'diagram_type_service.dart';

/// ImageGenerationService - Production Server-Only Architecture
///
/// ✅ Security-first design: All API keys stay server-side
/// ✅ Reliable: No client-side CORS/TLS issues
/// ✅ HD Quality: Enforced at server level
///
/// Flow:
/// - Cache (if enabled) → OpenAI Cloud Function (primary) → Firebase Imagen (fallback)
///
/// NOTE: Client-side DALL·E calls have been removed for security and reliability.
/// All image generation now goes through secure Cloud Functions.
class ImageGenerationService {
  static final ImageGenerationService _instance =
      ImageGenerationService._internal();
  factory ImageGenerationService() => _instance;
  ImageGenerationService._internal();

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 90),
      receiveTimeout: const Duration(seconds: 180),
    ),
  );

  final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(region: 'us-central1');

  final CacheService _cacheService = CacheService();
  final DiagramTypeService _diagramTypeService = DiagramTypeService();

  /// Edit an existing image using the server-side OpenAI GPT Image callable.
  ///
  /// Contract:
  /// - [sourceImagePath] must be a readable local file path.
  /// - [prompt] is the edit instruction (e.g. "make it more realistic").
  /// - [maskImagePath] is optional; if provided it should be a PNG mask.
  /// Returns the saved edited image file path, or null on failure.
  Future<String?> editImage({
    required String sourceImagePath,
    required String prompt,
    String? maskImagePath,
    String outputFormat = 'png',
    String background = 'auto',
    String quality = 'auto',
  }) async {
    try {
      final sourceFile = File(sourceImagePath);
      if (!await sourceFile.exists()) {
        Logger.warning('⚠️ editImage: source file missing: $sourceImagePath');
        return null;
      }

      final sourceBytes = await sourceFile.readAsBytes();
      final sourceB64 = base64Encode(sourceBytes);

      String? maskB64;
      if (maskImagePath != null && maskImagePath.isNotEmpty) {
        final maskFile = File(maskImagePath);
        if (await maskFile.exists()) {
          maskB64 = base64Encode(await maskFile.readAsBytes());
        } else {
          Logger.warning(
              '⚠️ editImage: mask file missing, ignoring: $maskImagePath');
        }
      }

      final callable = _functions.httpsCallable(
        'openaiEditImage',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 180)),
      );

      final payload = <String, dynamic>{
        'prompt': prompt,
        'model': 'dall-e-3', // Use dall-e-3 instead of gpt-image-1
        'n': 1,
        'size': 'auto',
        'quality': quality,
        'outputFormat': outputFormat,
        'background': background,
        'moderation': 'auto',
        'imagesBase64': [sourceB64],
        if (maskB64 != null) 'maskBase64': maskB64,
      };

      final result = await callable.call(payload);
      final data = result.data;
      if (data is! Map) {
        Logger.warning('⚠️ openaiEditImage returned unexpected data: $data');
        return null;
      }

      final b64 = data['imageBase64'];
      if (b64 is! String || b64.isEmpty) {
        Logger.warning('⚠️ openaiEditImage returned no imageBase64');
        return null;
      }

      final bytes = base64Decode(b64);
      return _saveImage(bytes, 'openai_edit');
    } catch (e) {
      Logger.warning('⚠️ editImage failed: $e');
      return null;
    }
  }

  Future<String?> generateImage({
    required String prompt,
    int width = 1024,
    int height = 1024,
    bool enhance = true,
    String? subject,
    String? labelMode,
    bool useCache = true,
    String? style,
    String? complexity,
    bool throwOnFailure = false,
  }) async {
    Logger.info('═══════════════════════════════════════════════════════════');
    Logger.info('🎨 IMAGE GENERATION SERVICE - generateImage() called');
    Logger.info('═══════════════════════════════════════════════════════════');
    Logger.info('📝 Prompt: $prompt');
    if (subject != null) Logger.info('📚 Subject: $subject');
    if (labelMode != null) Logger.info('🏷️ Label mode: $labelMode');
    Logger.info('📐 Size: ${width}x$height');

    // Apply label mode if specified
    String finalPrompt = prompt;
    if (labelMode != null && labelMode != 'labeled') {
      final diagramType =
          _diagramTypeService.detectDiagramType(prompt, subject: subject);
      finalPrompt = _diagramTypeService.generatePrompt(
        content: prompt,
        diagramType: diagramType,
        labelMode: labelMode,
        subject: subject ?? 'default',
        style: style ?? 'educational',
        complexity: complexity ?? 'medium',
      );
    }

    // Cache
    if (useCache && _cacheService.isInitialized) {
      Logger.info('💾 Checking cache...');
      final cached = await _cacheService.getCachedDiagram(
        finalPrompt,
        style: style ?? labelMode,
        complexity: complexity,
      );
      if (cached != null) {
        Logger.info('✨ Cache HIT! Returning cached image');
        return _saveCachedImageToFile(
          cached['base64'] as String,
          cached['mimeType'] as String? ?? 'image/png',
        );
      }
      Logger.info('💨 Cache MISS - generating new image');
    }

    // ============================================================================
    // PRIMARY: OpenAI Cloud Function (Secure Server-Side)
    // ============================================================================
    // Uses gpt-image-1 with HD quality enforced at server level
    // API keys stay secure, no CORS/TLS issues
    Logger.info('🚀 Calling OpenAI Cloud Function (primary - server-side)...');
    Logger.info(
        '🧠 FINAL IMAGE PROMPT (${finalPrompt.length} chars):\n$finalPrompt');

    final viaOpenAICallable = await _generateWithOpenAIGptImageCallable(
      finalPrompt,
      width: width,
      height: height,
    );
    Logger.info(
        '📊 OpenAI Cloud Function result: ${viaOpenAICallable != null ? "SUCCESS (${viaOpenAICallable.split('/').last})" : "FAILED (returned null)"}');
    if (viaOpenAICallable != null) {
      if (useCache && _cacheService.isInitialized) {
        await _cacheImageResult(
          finalPrompt: finalPrompt,
          imagePath: viaOpenAICallable,
          labelMode: labelMode,
          style: style,
          complexity: complexity,
        );
      }
      return viaOpenAICallable;
    }

    // ============================================================================
    // FALLBACK: Firebase Imagen (if OpenAI fails)
    // ============================================================================
    Logger.info('🔄 OpenAI failed, trying Firebase Imagen fallback...');
    final viaCloudFunction = await _generateWithCloudFunction(
      finalPrompt,
      width: width,
      height: height,
      enhance: enhance,
    );
    Logger.info(
        '📊 Firebase Imagen result: ${viaCloudFunction != null ? "SUCCESS (${viaCloudFunction.split('/').last})" : "FAILED (returned null)"}');
    if (viaCloudFunction != null) {
      if (useCache && _cacheService.isInitialized) {
        await _cacheImageResult(
          finalPrompt: finalPrompt,
          imagePath: viaCloudFunction,
          labelMode: labelMode,
          style: style,
          complexity: complexity,
        );
      }
      return viaCloudFunction;
    }

    Logger.warning('⚠️ All image generation methods failed');
    if (throwOnFailure) {
      throw Exception(
        'ImageGenerationService: All providers failed.\n'
        'Primary: OpenAI Cloud Function (check server logs)\n'
        'Fallback: Firebase Imagen\n'
        'Next steps:\n'
        '1. Check Firebase Console → Functions logs\n'
        '2. Verify OpenAI API key billing status\n'
        '3. Check Firebase App Check settings',
      );
    }
    return null;
  }

  /// Generate image using OpenAI Cloud Function (Server-Side - Secure)
  ///
  /// This is now the PRIMARY method for image generation.
  /// Benefits:
  /// - ✅ API keys stay secure server-side
  /// - ✅ No CORS/TLS issues
  /// - ✅ HD quality enforced
  /// - ✅ Uses gpt-image-1 (future-proof)
  Future<String?> _generateWithOpenAIGptImageCallable(
    String prompt, {
    int width = 1024,
    int height = 1024,
  }) async {
    try {
      // Map arbitrary sizes to supported options.
      final size = width > height
          ? '1536x1024'
          : (height > width ? '1024x1536' : '1024x1024');

      Logger.info('📞 Calling openaiGenerateImage callable...');

      final callable = _functions.httpsCallable(
        'openaiGenerateImage',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 180)),
      );

      final result = await callable.call({
        'prompt': prompt,
        'model':
            'dall-e-3', // Use dall-e-3 (widely available, no org verification needed)
        'n': 1,
        'size': size,
        'quality': 'hd', // Request HD quality for educational diagrams
        'outputFormat': 'png',
        'background': 'auto',
        'moderation': 'auto',
      });

      Logger.info('✅ openaiGenerateImage callable responded, checking data...');

      final data = result.data;
      if (data is! Map) {
        Logger.warning(
            '⚠️ openaiGenerateImage returned unexpected data: $data');
        return null;
      }

      final b64 = data['imageBase64'];
      if (b64 is! String || b64.isEmpty) {
        Logger.warning('⚠️ openaiGenerateImage returned no imageBase64');
        return null;
      }

      Logger.info(
          '✅ openaiGenerateImage b64 extracted, decoding and saving...');

      final bytes = base64Decode(b64);
      return _saveImage(bytes, 'openai');
    } catch (e) {
      Logger.error('❌ openaiGenerateImage callable failed: $e');
      return null;
    }
  }

  // ============================================================================
  // DEPRECATED: Client-side DALL·E 3 (Removed for Security & Reliability)
  // ============================================================================
  // This method has been replaced by server-side OpenAI Cloud Function.
  // Reasons for removal:
  // - Security: API keys exposed client-side
  // - Reliability: CORS/TLS issues on mobile networks
  // - Maintenance: Duplicate code with server implementation
  //
  // For reference only - DO NOT USE
  // Use _generateWithOpenAIGptImageCallable() instead
  /*
  Future<String?> _generateWithDallE3(
    String prompt, {
    int width = 1024,
    int height = 1024,
    bool enhance = true,
    String? subject,
  }) async {
    const maxRetries = 3;
    int attempt = 0;

    while (attempt < maxRetries) {
      attempt++;
      try {
        final apiKey = AIConfig.openAIKey;
        if (apiKey.isEmpty) {
          Logger.error(
              '═══════════════════════════════════════════════════════');
          Logger.error('❌ CRITICAL: OpenAI API key is EMPTY');
          Logger.error(
              '═══════════════════════════════════════════════════════');
          Logger.error('   The OPENAI_API_KEY is not configured.');
          Logger.error('   Check:');
          Logger.error('   1. .env file in project root');
          Logger.error('   2. Environment variables');
          Logger.error('   3. AIConfig.allowDirectAPICalls = true');
          Logger.error(
              '═══════════════════════════════════════════════════════');
          return null;
        }

        final educationalPrompt =
            _buildEducationalPrompt(prompt, subject, enhance);

        // DALL·E 3 only supports these sizes.
        final size = width > height
            ? '1792x1024'
            : (height > width ? '1024x1792' : '1024x1024');

        Logger.info('═══════════════════════════════════════════════════════');
        Logger.info('🎨 DALL·E 3 GENERATION ATTEMPT $attempt/$maxRetries');
        Logger.info('═══════════════════════════════════════════════════════');
        Logger.info('🔑 API Key: ${apiKey.substring(0, 10)}...');
        Logger.info('📐 Requested: ${width}x${height} → Mapped: $size');
        Logger.info('🧠 FINAL PROMPT (${educationalPrompt.length} chars):');
        Logger.info('   "$educationalPrompt"');
        Logger.info('🔧 Settings: model=dall-e-3, quality=hd, format=b64_json');
        Logger.info('═══════════════════════════════════════════════════════');

        final response = await _dio.post(
          'https://api.openai.com/v1/images/generations',
          data: {
            'model': 'dall-e-3',
            'prompt': educationalPrompt,
            'n': 1,
            'size': size,
            'quality': 'hd', // CRITICAL: Request HD quality explicitly
            // Avoid URL downloads (URLs expire quickly). Get base64 and save directly.
            'response_format': 'b64_json',
          },
          options: Options(
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            validateStatus: (s) => true,
          ),
        );

        if (response.statusCode != 200) {
          final errorBody = response.data.toString();
          Logger.error(
              '═══════════════════════════════════════════════════════');
          Logger.error('❌ DALL·E API ERROR - Attempt $attempt/$maxRetries');
          Logger.error(
              '═══════════════════════════════════════════════════════');
          Logger.error('   Status Code: ${response.statusCode}');
          Logger.error('   Error Body: $errorBody');
          Logger.error('   Possible causes:');
          Logger.error(
              '   - API key invalid/restricted (check OpenAI dashboard)');
          Logger.error('   - Content policy violation in prompt');
          Logger.error('   - Rate limit exceeded');
          Logger.error('   - Network/TLS interception (mobile/ISP)');
          Logger.error('   - Billing issue (check OpenAI account)');
          Logger.error(
              '═══════════════════════════════════════════════════════');

          if (attempt < maxRetries) {
            final delaySeconds = attempt * 2;
            Logger.info('⏳ Retrying in $delaySeconds seconds...');
            await Future.delayed(Duration(seconds: delaySeconds));
          }
          continue;
        }

        Logger.info('✅ DALL·E API responded with 200, processing response...');

        final body = response.data;
        if (body is! Map) {
          Logger.error(
              '❌ Unexpected DALL·E response type: ${body.runtimeType}');
          return null;
        }

        Logger.info('✅ DALL·E response is a Map, checking data array...');

        final list = body['data'];
        if (list is! List || list.isEmpty) {
          Logger.warning('⚠️ DALL·E returned empty data array');
          return null;
        }

        Logger.info(
            '✅ DALL·E data array has ${list.length} items, extracting b64_json...');

        final first = list.first;
        if (first is! Map) {
          Logger.warning(
              '⚠️ DALL·E returned unexpected item type: ${first.runtimeType}');
          return null;
        }

        final b64 = first['b64_json'];
        if (b64 is! String || b64.isEmpty) {
          Logger.warning('⚠️ DALL·E returned no b64_json');
          return null;
        }

        Logger.info(
            '✅ DALL·E b64_json extracted (${b64.length} chars), decoding and saving...');

        final bytes = base64Decode(b64);
        final savedPath = _saveImage(bytes, 'dalle3');
        Logger.info('✅ DALL·E image saved successfully!');
        return savedPath;
      } catch (e) {
        Logger.error('❌ DALL·E generation error: $e');
        await Future.delayed(Duration(seconds: attempt * 2));
      }
    }

    return null;
  }
  */
  // ============================================================================
  // End of deprecated client-side DALL·E 3 method
  // ============================================================================

  Future<String?> _generateWithCloudFunction(
    String prompt, {
    int width = 1024,
    int height = 1024,
    bool enhance = true,
  }) async {
    try {
      Logger.info('☁️ Calling generateImageWithImagen function...');

      final callable = _functions.httpsCallable(
        'generateImageWithImagen',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 120)),
      );
      final result = await callable.call({
        'prompt': prompt,
        'width': width,
        'height': height,
        'enhance': enhance,
      });

      Logger.info('✅ generateImageWithImagen responded, checking data...');

      final data = result.data;
      if (data is Map) {
        Logger.info(
            '✅ generateImageWithImagen returned a Map, checking for imageUrl...');

        final imageUrl = data['imageUrl'];
        if (imageUrl is String && imageUrl.isNotEmpty) {
          Logger.info(
              '✅ generateImageWithImagen returned imageUrl, downloading...');
          return _downloadAndSave(imageUrl, 'imagen');
        }

        Logger.info(
            '✅ generateImageWithImagen no imageUrl, checking for base64...');

        // Some backend variants return inline base64 instead of a URL.
        final b64 = data['imageBase64'] ?? data['base64'] ?? data['b64'];
        if (b64 is String && b64.isNotEmpty) {
          try {
            Logger.info('✅ generateImageWithImagen found base64, decoding...');
            final bytes = base64Decode(b64);
            return _saveImage(bytes, 'imagen');
          } catch (e) {
            Logger.warning('⚠️ Imagen base64 decode failed: $e');
            return null;
          }
        }

        Logger.warning(
            '⚠️ generateImageWithImagen returned unsupported map keys: ${data.keys.toList()}');
        return null;
      }

      Logger.warning(
          '⚠️ generateImageWithImagen returned invalid data type: ${data.runtimeType}');
      return null;
    } catch (e) {
      Logger.error('❌ Cloud function image generation error: $e');
      return null;
    }
  }

  Future<String?> _saveCachedImageToFile(
      String base64Data, String mimeType) async {
    try {
      final bytes = base64Decode(base64Data);
      return _saveImage(bytes, 'cache');
    } catch (e) {
      Logger.warning('Cache decode failed: $e');
      return null;
    }
  }

  Future<void> _cacheImageResult({
    required String finalPrompt,
    required String imagePath,
    String? labelMode,
    String? style,
    String? complexity,
  }) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) return;
      final bytes = await file.readAsBytes();
      await _cacheService.cacheDiagram(
        prompt: finalPrompt,
        base64Data: base64Encode(bytes),
        subject: 'default',
        topic: 'image_generation',
        mimeType: 'image/png',
        style: style ?? labelMode,
        complexity: complexity,
      );
    } catch (e) {
      Logger.warning('Cache write failed: $e');
    }
  }

  Future<String?> _downloadAndSave(String url, String source) async {
    try {
      final response = await _dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          validateStatus: (s) => true,
        ),
      );

      if (response.statusCode != 200 || response.data == null) {
        Logger.error('❌ Download failed ($source): ${response.statusCode}');
        return null;
      }

      return _saveImage(response.data!, source);
    } catch (e) {
      Logger.error('❌ Download error ($source): $e');
      return null;
    }
  }

  Future<String?> _saveImage(List<int> bytes, String source) async {
    final dir = await getTemporaryDirectory();
    final file = File(
        '${dir.path}/generated_${DateTime.now().millisecondsSinceEpoch}_$source.png');
    await file.writeAsBytes(bytes, flush: true);
    Logger.info(
        '✅ Saved image ($source): ${file.path} (${bytes.length} bytes)');
    return file.path;
  }
}
