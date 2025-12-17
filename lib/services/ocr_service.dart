import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../utils/logger.dart';

/// OCR service using Google ML Kit
class OcrService {
  static final OcrService _instance = OcrService._internal();
  factory OcrService() => _instance;
  OcrService._internal();

  /// Runs OCR on an image file and returns a temporary TXT file with the
  /// recognized text. Throws on failure.
  Future<File> extractTextToTempTxt(File imageFile) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final result = await recognizer.processImage(inputImage);
      final text = result.text.trim();

      if (text.isEmpty) {
        throw Exception(
            'No text detected in image. Try clearer photo or better lighting.');
      }

      final tempDir = await getTemporaryDirectory();
      final ts = DateTime.now().millisecondsSinceEpoch;
      final baseName = p.basenameWithoutExtension(imageFile.path);
      final outPath = p.join(tempDir.path, '${baseName}_$ts.txt');
      final outFile = File(outPath);
      await outFile.writeAsString(text);

      Logger.info('✅ OCR completed. Saved extracted text to: $outPath');
      return outFile;
    } catch (e, st) {
      Logger.error('❌ OCR failed', imageFile.path, e, st);
      rethrow;
    } finally {
      await recognizer.close();
    }
  }

  /// Extract text from an image and return just the string content
  Future<String> extractText(File imageFile) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final result = await recognizer.processImage(inputImage);
      return result.text.trim();
    } catch (e, st) {
      Logger.error('❌ OCR extractText failed', imageFile.path, e, st);
      rethrow;
    } finally {
      await recognizer.close();
    }
  }

  /// Extract text blocks for detailed analysis
  Future<List<String>> extractTextBlocks(File imageFile) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final result = await recognizer.processImage(inputImage);
      return result.blocks.map((b) => b.text).toList();
    } catch (e, st) {
      Logger.error('❌ OCR extractTextBlocks failed', imageFile.path, e, st);
      return [];
    } finally {
      await recognizer.close();
    }
  }

  /// Comprehensive image analysis with metadata
  Future<Map<String, dynamic>> analyzeImage(File imageFile) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final result = await recognizer.processImage(inputImage);
      final fileSize = await imageFile.length();

      return {
        'text': result.text,
        'confidence': 1.0,
        'language': 'en',
        'blocks': result.blocks.length,
        'lines': result.blocks.fold<int>(0, (sum, b) => sum + b.lines.length),
        'words': _countWords(result.text),
        'characters': result.text.length,
        'fileSize': fileSize,
        'filePath': imageFile.path,
      };
    } catch (e, st) {
      Logger.error('❌ OCR analyzeImage failed', imageFile.path, e, st);
      return {
        'text': '',
        'confidence': 0.0,
        'language': 'en',
        'blocks': 0,
        'error': e.toString(),
      };
    } finally {
      await recognizer.close();
    }
  }

  /// Check if image contains readable text
  Future<bool> isTextImage(File imageFile) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final result = await recognizer.processImage(inputImage);
      return result.text.trim().isNotEmpty;
    } catch (e) {
      return false;
    } finally {
      await recognizer.close();
    }
  }

  int _countWords(String text) {
    return text
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;
  }
}
