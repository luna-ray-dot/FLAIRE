import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'lib/services/image_generation_service.dart';

/// Comprehensive Image Generation Diagnostic Test
/// This script tests the entire image generation pipeline to identify issues
void main() async {
  print('═══════════════════════════════════════════════════════════');
  print('🔍 IMAGE GENERATION DIAGNOSTIC TEST');
  print('═══════════════════════════════════════════════════════════\n');

  try {
    // Step 1: Load environment variables
    print('📋 Step 1: Loading environment variables...');
    await dotenv.load(fileName: '.env.development');
    final openAIKey = dotenv.env['OPENAI_API_KEY'] ?? '';
    print('✅ Environment loaded');
    print(
        '   OpenAI Key: ${openAIKey.isNotEmpty ? "Present (${openAIKey.length} chars)" : "MISSING"}');

    if (openAIKey.isEmpty) {
      print('❌ CRITICAL: OpenAI API key is missing!');
      print('   Please add OPENAI_API_KEY to .env.development');
      exit(1);
    }
    print('');

    // Step 2: Test network connectivity
    print('📋 Step 2: Testing network connectivity...');
    try {
      final result = await Process.run('ping', ['-c', '1', 'api.openai.com']);
      if (result.exitCode == 0) {
        print('✅ Network connectivity: OK');
      } else {
        print('⚠️ Network connectivity: May have issues');
      }
    } catch (e) {
      print('⚠️ Could not test network: $e');
    }
    print('');

    // Step 3: Initialize ImageGenerationService
    print('📋 Step 3: Initializing ImageGenerationService...');
    final imageService = ImageGenerationService();
    print('✅ Service initialized');
    print('');

    // Step 4: Test image generation with a simple prompt
    print('📋 Step 4: Testing image generation...');
    print('   Prompt: "A simple red circle on white background"');
    print('   This may take 10-30 seconds...\n');

    final startTime = DateTime.now();
    final imagePath = await imageService.generateImage(
      prompt: 'A simple red circle on white background',
      width: 1024,
      height: 1024,
      enhance: false, // Disable enhancements for speed
    );
    final duration = DateTime.now().difference(startTime);

    print('');
    print('═══════════════════════════════════════════════════════════');
    print('📊 RESULTS');
    print('═══════════════════════════════════════════════════════════');

    if (imagePath != null && imagePath.isNotEmpty) {
      print('✅ SUCCESS: Image generated!');
      print('   Path: $imagePath');
      print('   Duration: ${duration.inSeconds} seconds');

      // Verify file exists
      final file = File(imagePath);
      if (await file.exists()) {
        final size = await file.length();
        print('   File size: ${(size / 1024).toStringAsFixed(2)} KB');
        print('');
        print('🎉 IMAGE GENERATION SYSTEM IS WORKING!');
      } else {
        print('⚠️ WARNING: File path returned but file does not exist');
        print('   This indicates a save/storage issue');
      }
    } else {
      print('❌ FAILURE: Image generation returned null');
      print('   Duration: ${duration.inSeconds} seconds');
      print('');
      print('🔍 TROUBLESHOOTING STEPS:');
      print('1. Check the logs above for specific errors');
      print(
          '2. Verify API key is valid at: https://platform.openai.com/api-keys');
      print('3. Check API quota at: https://platform.openai.com/account/usage');
      print('4. Ensure internet connection is stable');
      print('5. Try again in 60 seconds if rate limited');
    }
  } catch (e, stackTrace) {
    print('═══════════════════════════════════════════════════════════');
    print('❌ CRITICAL ERROR');
    print('═══════════════════════════════════════════════════════════');
    print('Error: $e');
    print('');
    print('Stack Trace:');
    print(stackTrace);
    print('');
    print('🔍 This indicates a fundamental problem with the service.');
    print('   Please share this error with the development team.');
    exit(1);
  }

  print('═══════════════════════════════════════════════════════════');
  print('✅ DIAGNOSTIC TEST COMPLETE');
  print('═══════════════════════════════════════════════════════════');
}
