import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:uuid/uuid.dart';
import 'package:docx_to_text/docx_to_text.dart';
import 'package:ffmpeg_kit_flutter_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_min/return_code.dart';
import 'podcast_notification_service.dart';

/// Enterprise-grade podcast generation service powered by Google Gemini
/// Uses Gemini 2.0 Flash for script generation and Google Cloud TTS for audio
/// Matches NotebookLM quality with conversational podcast format
class PodcastGenerationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final PodcastNotificationService _notificationService;
  final _uuid = const Uuid();

  // API Keys from environment
  final String _geminiApiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
  final String _googleCloudApiKey = dotenv.env['GOOGLE_CLOUD_API_KEY'] ?? '';

  // Gemini Model (using latest Gemini 2.0 Flash for fast, high-quality generation)
  late final GenerativeModel _geminiModel;

  // Google Cloud TTS Endpoint
  static const String _googleTtsUrl =
      'https://texttospeech.googleapis.com/v1/text:synthesize';

  PodcastGenerationService(this._notificationService) {
    if (_geminiApiKey.isNotEmpty) {
      // Initialize Gemini model
      _geminiModel = GenerativeModel(
        model:
            'gemini-2.0-flash-exp', // Latest Gemini model for podcast generation
        apiKey: _geminiApiKey,
        generationConfig: GenerationConfig(
          temperature: 0.8, // Creative but coherent
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 8192, // Long-form content
        ),
      );
    }
  }

  /// Generate podcast from document
  Future<void> generatePodcast({
    required String podcastId,
    required String documentUrl,
    required String documentName,
    required String quality,
    required String length,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Validate API keys
      if (_geminiApiKey.isEmpty) {
        throw Exception('GEMINI_API_KEY not found in environment');
      }
      if (_googleCloudApiKey.isEmpty) {
        throw Exception('GOOGLE_CLOUD_API_KEY not found in environment');
      }

      // Update podcast status to processing
      await _updatePodcastStatus(podcastId, 'processing', 0);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: documentName,
        progress: 0,
        status: 'Starting podcast generation...',
      );

      // Step 1: Download and extract document text (10%)
      await _updatePodcastStatus(podcastId, 'processing', 10);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: documentName,
        progress: 10,
        status: 'Extracting text from document...',
      );

      final documentText =
          await _extractDocumentText(documentUrl, documentName);

      // Step 2: Generate podcast script with Gemini (30%)
      await _updatePodcastStatus(podcastId, 'processing', 30);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: documentName,
        progress: 30,
        status: 'Generating conversational script with Gemini AI...',
      );

      final script =
          await _generatePodcastScriptWithGemini(documentText, length);

      // Step 3: Synthesize speech with Google Cloud TTS (40-85%)
      await _updatePodcastStatus(podcastId, 'processing', 40);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: documentName,
        progress: 40,
        status: 'Synthesizing natural speech with Google Cloud TTS...',
      );

      final audioSegments = await _synthesizeSpeechWithGoogleTTS(
        script: script,
        quality: quality,
        onProgress: (progress) async {
          final totalProgress = 40 + (progress * 0.45).toInt();
          await _updatePodcastStatus(podcastId, 'processing', totalProgress);
          await _notificationService.showPodcastProgressNotification(
            podcastId: podcastId,
            title: documentName,
            progress: totalProgress,
            status: 'Synthesizing speech... $progress%',
          );
        },
      );

      // Step 4: Combine audio segments (90%)
      await _updatePodcastStatus(podcastId, 'processing', 90);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: documentName,
        progress: 90,
        status: 'Combining audio segments...',
      );

      final finalAudioPath = await _combineAudioSegments(audioSegments);

      // Step 5: Upload to Firebase Storage (95%)
      await _updatePodcastStatus(podcastId, 'processing', 95);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: documentName,
        progress: 95,
        status: 'Uploading podcast...',
      );

      final audioUrl = await _uploadAudioToStorage(podcastId, finalAudioPath);

      // Step 6: Update podcast with final URL (100%)
      await _firestore.collection('podcasts').doc(podcastId).update({
        'status': 'completed',
        'audioUrl': audioUrl,
        'script': script,
        'duration': await _getAudioDuration(finalAudioPath),
        'completedAt': FieldValue.serverTimestamp(),
      });

      // Send completion notification
      await _notificationService.showPodcastCompletedNotification(
        podcastId: podcastId,
        title: documentName,
        documentName: documentName,
      );

      // Clean up temporary files
      await _cleanupTempFiles([finalAudioPath, ...audioSegments]);
    } catch (error) {
      print('Error generating podcast: $error');

      // Update podcast status to failed
      await _firestore.collection('podcasts').doc(podcastId).update({
        'status': 'failed',
        'error': error.toString(),
        'failedAt': FieldValue.serverTimestamp(),
      });

      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: 'Podcast Generation Failed',
        progress: 0,
        status: 'Error: ${error.toString()}',
      );

      rethrow;
    }
  }

  /// Extract text from document (PDF, DOCX, TXT)
  Future<String> _extractDocumentText(
      String documentUrl, String fileName) async {
    try {
      // Download document
      final response = await http.get(Uri.parse(documentUrl));
      if (response.statusCode != 200) {
        throw Exception('Failed to download document');
      }

      final bytes = response.bodyBytes;
      final extension = fileName.split('.').last.toLowerCase();

      // Extract text based on file type
      if (extension == 'txt') {
        return utf8.decode(bytes);
      } else if (extension == 'pdf') {
        return await _extractPdfText(bytes);
      } else if (extension == 'docx') {
        return await _extractDocxText(bytes);
      } else {
        throw Exception('Unsupported file format: $extension');
      }
    } catch (error) {
      print('Error extracting document text: $error');
      rethrow;
    }
  }

  /// Extract text from PDF using Syncfusion
  Future<String> _extractPdfText(List<int> bytes) async {
    try {
      // Load PDF document
      final PdfDocument document = PdfDocument(inputBytes: bytes);

      // Extract text from all pages
      final StringBuffer textBuffer = StringBuffer();
      final PdfTextExtractor extractor = PdfTextExtractor(document);

      for (int i = 0; i < document.pages.count; i++) {
        final String pageText =
            extractor.extractText(startPageIndex: i, endPageIndex: i);
        textBuffer.write(pageText);
        textBuffer.write('\n');
      }

      document.dispose();

      final extractedText = textBuffer.toString().trim();
      if (extractedText.isEmpty) {
        throw Exception('No text found in PDF');
      }

      return extractedText;
    } catch (error) {
      print('Error extracting PDF text: $error');
      throw Exception('Failed to extract text from PDF: $error');
    }
  }

  /// Extract text from DOCX
  Future<String> _extractDocxText(List<int> bytes) async {
    try {
      // Convert List<int> to Uint8List
      final uint8Bytes = Uint8List.fromList(bytes);

      // Extract text from DOCX bytes (synchronous operation)
      final extractedText = docxToText(uint8Bytes);

      if (extractedText.trim().isEmpty) {
        throw Exception('No text found in DOCX file');
      }

      return extractedText.trim();
    } catch (error) {
      print('Error extracting DOCX text: $error');
      throw Exception('Failed to extract text from DOCX: $error');
    }
  }

  /// Generate podcast script using Gemini 2.0 Flash
  Future<Map<String, dynamic>> _generatePodcastScriptWithGemini(
    String documentText,
    String length,
  ) async {
    try {
      // Determine number of segments based on length
      final numSegments = length == 'short'
          ? 5
          : length == 'medium'
              ? 10
              : 15;

      // Create prompt for Gemini
      final prompt =
          '''You are an expert podcast script writer creating engaging, conversational content like NotebookLM.

Convert the following document into a natural, engaging podcast script with exactly $numSegments segments.

REQUIREMENTS:
1. Create a conversation between two hosts (host1 and host2)
2. Make it sound natural and conversational, not scripted
3. Use casual language, contractions, and filler words occasionally
4. Include questions, reactions, and back-and-forth dialogue
5. Each segment should be 2-4 sentences
6. Start with an introduction and end with a conclusion
7. Cover the main points from the document
8. Make it educational but entertaining

FORMAT YOUR RESPONSE AS VALID JSON:
{
  "title": "Catchy podcast title based on the document",
  "description": "Brief 1-sentence description",
  "segments": [
    {
      "speaker": "host1",
      "text": "What the speaker says",
      "order": 1
    },
    {
      "speaker": "host2", 
      "text": "What the speaker says",
      "order": 2
    }
  ]
}

DOCUMENT CONTENT:
$documentText

Remember: Make it conversational, engaging, and natural. Think NotebookLM quality!''';

      // Generate content with Gemini
      final response =
          await _geminiModel.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.isEmpty) {
        throw Exception('Gemini returned empty response');
      }

      // Extract JSON from response
      String jsonText = response.text!.trim();

      // Remove markdown code blocks if present
      if (jsonText.startsWith('```json')) {
        jsonText = jsonText.substring(7);
      }
      if (jsonText.startsWith('```')) {
        jsonText = jsonText.substring(3);
      }
      if (jsonText.endsWith('```')) {
        jsonText = jsonText.substring(0, jsonText.length - 3);
      }
      jsonText = jsonText.trim();

      // Parse JSON
      final scriptJson = jsonDecode(jsonText) as Map<String, dynamic>;

      // Validate response
      if (!scriptJson.containsKey('segments') ||
          scriptJson['segments'] is! List) {
        throw Exception('Invalid script format from Gemini');
      }

      return scriptJson;
    } catch (error) {
      print('Error generating podcast script with Gemini: $error');
      throw Exception('Failed to generate script: $error');
    }
  }

  /// Synthesize speech using Google Cloud Text-to-Speech
  Future<List<String>> _synthesizeSpeechWithGoogleTTS({
    required Map<String, dynamic> script,
    required String quality,
    required Future<void> Function(int) onProgress,
  }) async {
    try {
      final segments =
          List<Map<String, dynamic>>.from(script['segments'] ?? []);
      final audioFiles = <String>[];

      for (var i = 0; i < segments.length; i++) {
        final segment = segments[i];
        final text = segment['text'] as String;
        final speaker = segment['speaker'] as String;

        // Synthesize audio with Google Cloud TTS
        final audioPath =
            await _synthesizeWithGoogleCloudTTS(text, speaker, quality);
        audioFiles.add(audioPath);

        // Update progress
        final progress = ((i + 1) / segments.length * 100).toInt();
        await onProgress(progress);
      }

      return audioFiles;
    } catch (error) {
      print('Error synthesizing speech: $error');
      rethrow;
    }
  }

  /// Synthesize speech with Google Cloud Text-to-Speech API
  Future<String> _synthesizeWithGoogleCloudTTS(
    String text,
    String speaker,
    String quality,
  ) async {
    try {
      // Select voice based on speaker and quality
      // Using Neural2 (premium) or Standard voices
      final voiceName = quality == 'premium'
          ? (speaker == 'host1'
              ? 'en-US-Neural2-F'
              : 'en-US-Neural2-D') // Neural2 voices (high quality)
          : (speaker == 'host1'
              ? 'en-US-Standard-F'
              : 'en-US-Standard-D'); // Standard voices

      // Prepare request body
      final requestBody = {
        'input': {'text': text},
        'voice': {
          'languageCode': 'en-US',
          'name': voiceName,
        },
        'audioConfig': {
          'audioEncoding': 'MP3',
          'speakingRate': 1.0,
          'pitch': 0.0,
          'volumeGainDb': 0.0,
          'sampleRateHertz': quality == 'premium' ? 24000 : 16000,
        },
      };

      // Make API request
      final response = await http.post(
        Uri.parse('$_googleTtsUrl?key=$_googleCloudApiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Google Cloud TTS error: ${response.statusCode} - ${response.body}');
      }

      // Parse response
      final responseData = jsonDecode(response.body);
      final audioContent = responseData['audioContent'] as String;

      // Decode base64 audio and save to file
      final audioBytes = base64Decode(audioContent);
      final tempDir = await getTemporaryDirectory();
      final audioPath = '${tempDir.path}/${_uuid.v4()}.mp3';
      await File(audioPath).writeAsBytes(audioBytes);

      return audioPath;
    } catch (error) {
      print('Error synthesizing with Google Cloud TTS: $error');
      throw Exception('TTS synthesis failed: $error');
    }
  }

  /// Combine audio segments into single file using FFmpeg
  Future<String> _combineAudioSegments(List<String> audioSegments) async {
    try {
      if (audioSegments.isEmpty) {
        throw Exception('No audio segments to combine');
      }

      if (audioSegments.length == 1) {
        // Only one segment, just return it
        return audioSegments.first;
      }

      final tempDir = await getTemporaryDirectory();
      final outputPath = '${tempDir.path}/${_uuid.v4()}_combined.mp3';

      // Create FFmpeg input list file
      final listFilePath = '${tempDir.path}/${_uuid.v4()}_list.txt';
      final listFile = File(listFilePath);

      // Write input files to list (FFmpeg concat demuxer format)
      final listContent =
          audioSegments.map((path) => "file '$path'").join('\n');
      await listFile.writeAsString(listContent);

      // Build FFmpeg command for concatenation
      // Using concat demuxer for MP3 files with re-encoding for smooth transitions
      final command =
          '-f concat -safe 0 -i "$listFilePath" -c:a libmp3lame -b:a 192k -ar 44100 "$outputPath"';

      print('FFmpeg command: ffmpeg $command');

      // Execute FFmpeg command
      final session = await FFmpegKit.execute(command);
      final returnCode = await session.getReturnCode();

      // Clean up list file
      await listFile.delete();

      if (ReturnCode.isSuccess(returnCode)) {
        print('FFmpeg audio concatenation successful');

        // Verify output file exists
        final outputFile = File(outputPath);
        if (!await outputFile.exists()) {
          throw Exception('FFmpeg completed but output file not found');
        }

        return outputPath;
      } else {
        final logs = await session.getAllLogsAsString();
        print('FFmpeg error logs: $logs');
        throw Exception(
            'FFmpeg audio concatenation failed with code: $returnCode');
      }
    } catch (error) {
      print('Error combining audio segments: $error');
      rethrow;
    }
  }

  /// Upload audio to Firebase Storage
  Future<String> _uploadAudioToStorage(
      String podcastId, String audioPath) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final file = File(audioPath);
      final storageRef =
          _storage.ref().child('podcasts/$userId/$podcastId.mp3');

      final uploadTask = storageRef.putFile(file);
      await uploadTask;

      final downloadUrl = await storageRef.getDownloadURL();
      return downloadUrl;
    } catch (error) {
      print('Error uploading audio to storage: $error');
      rethrow;
    }
  }

  /// Get audio duration (placeholder - implement with just_audio if needed)
  Future<int> _getAudioDuration(String audioPath) async {
    try {
      final file = File(audioPath);
      final bytes = await file.length();
      // Rough estimate: ~1KB per second for MP3
      return (bytes / 1000).round();
    } catch (error) {
      print('Error getting audio duration: $error');
      return 300; // Default 5 minutes
    }
  }

  /// Update podcast status
  Future<void> _updatePodcastStatus(
      String podcastId, String status, int progress) async {
    try {
      await _firestore.collection('podcasts').doc(podcastId).update({
        'status': status,
        'progress': progress,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      print('Error updating podcast status: $error');
    }
  }

  /// Clean up temporary files
  Future<void> _cleanupTempFiles(List<String> filePaths) async {
    try {
      for (final path in filePaths) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (error) {
      print('Error cleaning up temp files: $error');
    }
  }
}
