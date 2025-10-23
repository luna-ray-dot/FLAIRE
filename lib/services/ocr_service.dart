import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OCRService {
  factory OCRService() => _instance;
  OCRService._internal();
  static final OCRService _instance = OCRService._internal();

  Future<String> extractText(File imageFile) async {
    try {
      final inputImage = InputImage.fromFilePath(imageFile.path);
      final textRecognizer = TextRecognizer();
      final recognizedText = await textRecognizer.processImage(inputImage);

      final extractedText = recognizedText.text;
      textRecognizer.close();

      return extractedText.isNotEmpty
          ? extractedText
          : 'No text detected in image';
    } catch (e) {
      // Fallback: return file info if OCR fails
      return 'Image file: ${imageFile.path}\nSize: ${await imageFile.length()} bytes\nOCR processing failed: $e';
    }
  }

  Future<List<String>> extractTextBlocks(File imageFile) async {
    try {
      final inputImage = InputImage.fromFilePath(imageFile.path);
      final textRecognizer = TextRecognizer();
      final recognizedText = await textRecognizer.processImage(inputImage);

      final textBlocks = <String>[];
      for (final block in recognizedText.blocks) {
        textBlocks.add(block.text);
      }

      textRecognizer.close();
      return textBlocks;
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> analyzeImage(File imageFile) async {
    try {
      final inputImage = InputImage.fromFilePath(imageFile.path);
      final textRecognizer = TextRecognizer();
      final recognizedText = await textRecognizer.processImage(inputImage);

      final analysis = {
        'text': recognizedText.text,
        // Confidence scores aren't exposed by Text Recognition; keep placeholder 1.0
        'confidence': 1.0,
        'language': 'en',
        'blocks': recognizedText.blocks.length,
        'lines': _countLines(recognizedText.blocks),
        'words': _countWords(recognizedText.text),
        'characters': recognizedText.text.length,
        'fileSize': await imageFile.length(),
        'filePath': imageFile.path,
      };

      textRecognizer.close();
      return analysis;
    } catch (e) {
      return {
        'text': '',
        'confidence': 0.0,
        'language': 'en',
        'blocks': 0,
        'error': e.toString(),
      };
    }
  }

  Future<bool> isTextImage(File imageFile) async {
    try {
      final inputImage = InputImage.fromFilePath(imageFile.path);
      final textRecognizer = TextRecognizer();
      final recognizedText = await textRecognizer.processImage(inputImage);

      final hasText = recognizedText.text.trim().isNotEmpty;
      textRecognizer.close();

      return hasText;
    } catch (e) {
      return false;
    }
  }

  // Helper methods
  int _countLines(List<TextBlock> blocks) {
    int lineCount = 0;
    for (final block in blocks) {
      lineCount += block.lines.length;
    }
    return lineCount;
  }

  int _countWords(String text) {
    return text
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;
  }
}
