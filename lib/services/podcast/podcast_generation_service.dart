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
import 'transcript_service.dart';
import 'show_notes_service.dart';
import 'audio_mixing_service.dart';
import 'chapter_generation_service.dart';
import 'voice_library.dart';
import '../../models/podcast/podcast.dart';
import '../../models/podcast/podcast_enhanced.dart';

/// Enterprise-grade podcast generation service powered by Google Gemini
/// Uses Gemini 2.0 Flash for script generation and Google Cloud TTS for audio
/// Matches NotebookLM quality with conversational podcast format
///
/// Features:
/// - Multi-voice conversational podcasts (NotebookLM style)
/// - Voice selection from 16+ premium voices
/// - Background music mixing (7 moods)
/// - AI-generated chapters and show notes
/// - Transcript export (TXT, SRT, PDF)
/// - Multi-document support
/// - Tone, pacing, and depth customization
class PodcastGenerationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final PodcastNotificationService _notificationService;
  final _uuid = const Uuid();

  // Enterprise services
  final TranscriptService _transcriptService = TranscriptService();
  final ShowNotesService _showNotesService = ShowNotesService();
  final AudioMixingService _audioMixingService = AudioMixingService();
  final ChapterGenerationService _chapterService = ChapterGenerationService();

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

  /// Generate enhanced podcast with advanced features (NotebookLM quality)
  /// Supports: multi-document, voice selection, chapters, show notes, background music
  Future<void> generateEnhancedPodcast({
    required String podcastId,
    required List<String> documentUrls,
    required List<String> documentNames,
    required String quality,
    required String length,
    required PodcastGenerationPreferences preferences,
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

      final mainDocName = documentNames.first;

      // Start generation
      await _updatePodcastStatus(podcastId, 'processing', 0);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: mainDocName,
        progress: 0,
        status: 'Starting enhanced podcast generation...',
      );

      // Step 1: Extract text from all documents (0-15%)
      await _updatePodcastStatus(podcastId, 'processing', 5);
      final allDocumentTexts = <String>[];
      for (var i = 0; i < documentUrls.length; i++) {
        await _notificationService.showPodcastProgressNotification(
          podcastId: podcastId,
          title: mainDocName,
          progress: 5 + (i * 10 ~/ documentUrls.length),
          status: 'Extracting text from ${documentNames[i]}...',
        );
        final text =
            await _extractDocumentText(documentUrls[i], documentNames[i]);
        allDocumentTexts.add(text);
      }

      // Combine documents if multiple
      final combinedText = documentUrls.length > 1
          ? allDocumentTexts.asMap().entries.map((e) {
              return 'DOCUMENT ${e.key + 1}: ${documentNames[e.key]}\n\n${e.value}';
            }).join('\n\n---\n\n')
          : allDocumentTexts.first;

      // Step 2: Generate enhanced script with Gemini (15-35%)
      await _updatePodcastStatus(podcastId, 'processing', 20);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: mainDocName,
        progress: 20,
        status:
            'Generating ${preferences.voiceStyle.displayName} script with AI...',
      );

      final enhancedScript = await _generateEnhancedScriptWithGemini(
        documentText: combinedText,
        length: length,
        preferences: preferences,
      );

      // Step 3: Synthesize speech with selected voices (35-70%)
      await _updatePodcastStatus(podcastId, 'processing', 35);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: mainDocName,
        progress: 35,
        status: 'Synthesizing speech with premium voices...',
      );

      final audioSegments = await _synthesizeEnhancedSpeech(
        segments: enhancedScript['segments'] as List<Map<String, dynamic>>,
        quality: quality,
        preferences: preferences,
        onProgress: (progress) async {
          final totalProgress = 35 + (progress * 0.35).toInt();
          await _updatePodcastStatus(podcastId, 'processing', totalProgress);
          await _notificationService.showPodcastProgressNotification(
            podcastId: podcastId,
            title: mainDocName,
            progress: totalProgress,
            status: 'Synthesizing speech... $progress%',
          );
        },
      );

      // Step 4: Combine audio segments (70-75%)
      await _updatePodcastStatus(podcastId, 'processing', 70);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: mainDocName,
        progress: 70,
        status: 'Combining audio segments...',
      );

      var finalAudioPath = await _combineAudioSegments(audioSegments);

      // Step 5: Enhance audio quality (75-80%)
      if (quality == 'premium') {
        await _updatePodcastStatus(podcastId, 'processing', 75);
        await _notificationService.showPodcastProgressNotification(
          podcastId: podcastId,
          title: mainDocName,
          progress: 75,
          status: 'Enhancing audio quality...',
        );
        final enhancedFile =
            await _audioMixingService.enhanceAudioQuality(File(finalAudioPath));
        finalAudioPath = enhancedFile.path;
      }

      // Step 6: Add background music (80-85%)
      if (preferences.musicMood != MusicMood.none) {
        await _updatePodcastStatus(podcastId, 'processing', 80);
        await _notificationService.showPodcastProgressNotification(
          podcastId: podcastId,
          title: mainDocName,
          progress: 80,
          status: 'Adding background music...',
        );

        final musicFile = await _audioMixingService.mixWithBackgroundMusic(
          podcastAudio: File(finalAudioPath),
          musicMood: preferences.musicMood,
          musicVolume: 0.12,
          fadeInOut: true,
        );
        finalAudioPath = musicFile.path;
      }

      // Step 7: Generate chapters (85-88%)
      List<PodcastChapter>? chapters;
      if (preferences.includeChapters) {
        await _updatePodcastStatus(podcastId, 'processing', 85);
        await _notificationService.showPodcastProgressNotification(
          podcastId: podcastId,
          title: mainDocName,
          progress: 85,
          status: 'Generating chapters...',
        );

        final segments = (enhancedScript['segments'] as List<dynamic>)
            .map((s) =>
                EnhancedPodcastSegment.fromJson(s as Map<String, dynamic>))
            .toList();

        chapters = await _chapterService.generateEnhancedChapters(
          segments: segments,
        );
      }

      // Step 8: Generate show notes (88-91%)
      ShowNotes? showNotes;
      if (preferences.includeShowNotes) {
        await _updatePodcastStatus(podcastId, 'processing', 88);
        await _notificationService.showPodcastProgressNotification(
          podcastId: podcastId,
          title: mainDocName,
          progress: 88,
          status: 'Generating show notes...',
        );

        final basicSegments =
            (enhancedScript['segments'] as List<dynamic>).map((s) {
          final seg = s as Map<String, dynamic>;
          return PodcastSegment(
            speaker: seg['speaker'] as String,
            text: seg['text'] as String,
            index: seg['order'] as int,
          );
        }).toList();

        if (chapters != null && chapters.isNotEmpty) {
          final enhancedSegments = (enhancedScript['segments'] as List<dynamic>)
              .map((s) =>
                  EnhancedPodcastSegment.fromJson(s as Map<String, dynamic>))
              .toList();
          showNotes = await _showNotesService.generateShowNotesWithChapters(
            podcastTitle: enhancedScript['title'] as String,
            segments: enhancedSegments,
            chapters: chapters,
          );
        } else {
          showNotes = await _showNotesService.generateShowNotes(
            podcastTitle: enhancedScript['title'] as String,
            segments: basicSegments,
          );
        }
      }

      // Step 9: Generate transcript (91-94%)
      String? transcriptUrl;
      if (preferences.includeTranscript) {
        await _updatePodcastStatus(podcastId, 'processing', 91);
        await _notificationService.showPodcastProgressNotification(
          podcastId: podcastId,
          title: mainDocName,
          progress: 91,
          status: 'Generating transcript...',
        );

        final segments = (enhancedScript['segments'] as List<dynamic>).map((s) {
          final seg = s as Map<String, dynamic>;
          return PodcastSegment(
            speaker: seg['speaker'] as String,
            text: seg['text'] as String,
            index: seg['order'] as int,
          );
        }).toList();

        final transcriptFile = await _transcriptService.exportAsTxt(
          segments,
          enhancedScript['title'] as String,
        );

        // Upload transcript
        final transcriptRef =
            _storage.ref().child('podcasts/$userId/$podcastId/transcript.txt');
        await transcriptRef.putFile(transcriptFile);
        transcriptUrl = await transcriptRef.getDownloadURL();
        await transcriptFile.delete();
      }

      // Step 10: Upload final audio (94-98%)
      await _updatePodcastStatus(podcastId, 'processing', 94);
      await _notificationService.showPodcastProgressNotification(
        podcastId: podcastId,
        title: mainDocName,
        progress: 94,
        status: 'Uploading podcast...',
      );

      final audioUrl = await _uploadAudioToStorage(podcastId, finalAudioPath);

      // Step 11: Update Firestore with all metadata (98-100%)
      await _firestore.collection('podcasts').doc(podcastId).update({
        'status': 'completed',
        'audioUrl': audioUrl,
        'script': enhancedScript,
        'duration': await _getAudioDuration(finalAudioPath),
        'completedAt': FieldValue.serverTimestamp(),
        'preferences': preferences.toJson(),
        'chapters': chapters?.map((c) => c.toJson()).toList() ?? [],
        'showNotes': showNotes?.toJson(),
        'transcriptUrl': transcriptUrl,
        'hasBackgroundMusic': preferences.musicMood != MusicMood.none,
        'voiceStyle': preferences.voiceStyle.name,
        'tone': preferences.tone.name,
      });

      // Send completion notification
      await _notificationService.showPodcastCompletedNotification(
        podcastId: podcastId,
        title: mainDocName,
        documentName: mainDocName,
      );

      // Clean up temporary files
      await _cleanupTempFiles([finalAudioPath, ...audioSegments]);
    } catch (error) {
      print('Error generating enhanced podcast: $error');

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

  /// Generate enhanced podcast script with advanced features
  Future<Map<String, dynamic>> _generateEnhancedScriptWithGemini({
    required String documentText,
    required String length,
    required PodcastGenerationPreferences preferences,
  }) async {
    try {
      // Determine number of segments based on length
      final numSegments = length == 'short'
          ? 8
          : length == 'medium'
              ? 15
              : 25;

      // Build comprehensive prompt based on preferences
      final styleInstruction = _buildStyleInstructions(preferences);
      final voiceInstructions = _buildVoiceInstructions(preferences);

      final prompt =
          '''You are an expert podcast script writer creating ${preferences.tone.displayName.toLowerCase()} content like NotebookLM.

STYLE: ${preferences.voiceStyle.displayName}
TONE: ${preferences.tone.displayName} - ${preferences.tone.description}
PACING: ${preferences.pacing.displayName}
DEPTH: ${preferences.depth.displayName} - ${preferences.depth.description}

$styleInstruction

Convert the following into a $numSegments-segment podcast script:

$documentText

$voiceInstructions

FORMAT AS VALID JSON:
{
  "title": "Compelling title matching the ${preferences.tone.displayName.toLowerCase()} tone",
  "description": "1-sentence description",
  "segments": [
    {
      "speaker": "host1 or host2",
      "role": "host1 or host2",
      "text": "What they say (2-4 sentences)",
      "type": "intro/question/answer/agreement/transition/analogy/summary/outro",
      "emotion": "curious/excited/thoughtful/enthusiastic/calm",
      "order": 1,
      "startTime": 0,
      "endTime": 15
    }
  ]
}

CRITICAL REQUIREMENTS:
1. Use conversation types strategically (intro at start, outro at end, transitions between topics)
2. Vary emotions naturally throughout
3. Make it ${preferences.tone.displayName.toLowerCase()} but engaging
4. Include analogies when explaining complex concepts
5. ${preferences.pacing == PodcastPacing.energetic ? 'Keep energy high and pace quick' : preferences.pacing == PodcastPacing.relaxed ? 'Use a calm, contemplative pace' : 'Maintain a balanced, moderate pace'}
6. Provide ${preferences.depth.displayName.toLowerCase()} level detail
7. Return ONLY valid JSON, no markdown

Remember: This should sound like NotebookLM quality!''';

      // Generate with Gemini
      final response =
          await _geminiModel.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.isEmpty) {
        throw Exception('Gemini returned empty response');
      }

      // Clean and parse JSON
      String jsonText = response.text!.trim();
      if (jsonText.startsWith('```json')) jsonText = jsonText.substring(7);
      if (jsonText.startsWith('```')) jsonText = jsonText.substring(3);
      if (jsonText.endsWith('```')) {
        jsonText = jsonText.substring(0, jsonText.length - 3);
      }
      jsonText = jsonText.trim();

      final scriptJson = jsonDecode(jsonText) as Map<String, dynamic>;

      if (!scriptJson.containsKey('segments') ||
          scriptJson['segments'] is! List) {
        throw Exception('Invalid script format from Gemini');
      }

      return scriptJson;
    } catch (error) {
      print('Error generating enhanced script: $error');
      throw Exception('Failed to generate enhanced script: $error');
    }
  }

  /// Build style-specific instructions for Gemini
  String _buildStyleInstructions(PodcastGenerationPreferences preferences) {
    switch (preferences.voiceStyle) {
      case PodcastVoiceStyle.singleNarrator:
        return 'Create a single narrator format. Use only "narrator" as speaker.';

      case PodcastVoiceStyle.dualConversation:
        return '''Create a natural conversation between TWO hosts:
- host1: Curious learner, asks questions, represents the audience
- host2: Knowledgeable explainer, provides insights and examples
Make it dynamic with questions, answers, agreements, and build-ups.''';

      case PodcastVoiceStyle.panelDiscussion:
        return '''Create a panel discussion with 3-4 hosts:
- Multiple perspectives on the topic
- Healthy debate and different viewpoints
- Building on each other's ideas''';

      case PodcastVoiceStyle.interview:
        return '''Create an interview format:
- interviewer: Asks probing questions
- expert: Provides detailed, insightful answers
- Follow-up questions and deep dives''';
    }
  }

  /// Build voice-specific instructions
  String _buildVoiceInstructions(PodcastGenerationPreferences preferences) {
    if (preferences.host1Voice != null && preferences.host2Voice != null) {
      return '''VOICE CHARACTERISTICS:
- host1 (${preferences.host1Voice!.name}): ${preferences.host1Voice!.characteristics.map((c) => c.name).join(', ')}
- host2 (${preferences.host2Voice!.name}): ${preferences.host2Voice!.characteristics.map((c) => c.name).join(', ')}

Match dialogue style to these voice characteristics.''';
    }
    return '';
  }

  /// Synthesize enhanced speech with custom voices
  Future<List<String>> _synthesizeEnhancedSpeech({
    required List<Map<String, dynamic>> segments,
    required String quality,
    required PodcastGenerationPreferences preferences,
    required Future<void> Function(int) onProgress,
  }) async {
    try {
      final audioFiles = <String>[];

      for (var i = 0; i < segments.length; i++) {
        final segment = segments[i];
        final text = segment['text'] as String;
        final speaker = segment['speaker'] as String;

        // Get voice for speaker
        final voiceId = _getVoiceIdForSpeaker(speaker, quality, preferences);

        // Get speaking rate from pacing
        final speakingRate = preferences.pacing.speakingRate;

        // Synthesize audio
        final audioPath = await _synthesizeWithCustomVoice(
          text: text,
          voiceId: voiceId,
          speakingRate: speakingRate,
        );
        audioFiles.add(audioPath);

        // Update progress
        final progress = ((i + 1) / segments.length * 100).toInt();
        await onProgress(progress);
      }

      return audioFiles;
    } catch (error) {
      print('Error synthesizing enhanced speech: $error');
      rethrow;
    }
  }

  /// Get voice ID for speaker based on preferences
  String _getVoiceIdForSpeaker(
    String speaker,
    String quality,
    PodcastGenerationPreferences preferences,
  ) {
    // If custom voices selected, use them
    if (speaker == 'host1' && preferences.host1Voice != null) {
      return preferences.host1Voice!.id;
    }
    if (speaker == 'host2' && preferences.host2Voice != null) {
      return preferences.host2Voice!.id;
    }

    // Otherwise, use tone-appropriate default voices
    final (voice1, voice2) = VoiceLibrary.getVoicePairForTone(preferences.tone);

    if (speaker == 'host1') {
      return quality == 'premium' ? voice1.id : 'en-US-Standard-C';
    } else {
      return quality == 'premium' ? voice2.id : 'en-US-Standard-A';
    }
  }

  /// Synthesize with custom voice and speaking rate
  Future<String> _synthesizeWithCustomVoice({
    required String text,
    required String voiceId,
    required double speakingRate,
  }) async {
    try {
      final requestBody = {
        'input': {'text': text},
        'voice': {
          'languageCode': 'en-US',
          'name': voiceId,
        },
        'audioConfig': {
          'audioEncoding': 'MP3',
          'speakingRate': speakingRate,
          'pitch': 0.0,
          'volumeGainDb': 0.0,
          'sampleRateHertz': voiceId.contains('Neural2') ? 24000 : 16000,
        },
      };

      final response = await http.post(
        Uri.parse('$_googleTtsUrl?key=$_googleCloudApiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Google Cloud TTS error: ${response.statusCode} - ${response.body}');
      }

      final responseData = jsonDecode(response.body);
      final audioContent = responseData['audioContent'] as String;

      // Decode and save
      final audioBytes = base64Decode(audioContent);
      final tempDir = await getTemporaryDirectory();
      final audioPath = '${tempDir.path}/${_uuid.v4()}.mp3';
      await File(audioPath).writeAsBytes(audioBytes);

      return audioPath;
    } catch (error) {
      print('Error synthesizing with custom voice: $error');
      throw Exception('TTS synthesis failed: $error');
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
