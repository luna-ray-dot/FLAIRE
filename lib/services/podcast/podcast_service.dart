import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../models/podcast/podcast.dart';
import '../../utils/logger.dart';
import '../analytics_service.dart';
import 'podcast_notification_service.dart';
import 'podcast_generation_service.dart';

class PodcastService {
  static final PodcastService _instance = PodcastService._internal();
  factory PodcastService() => _instance;
  PodcastService._internal() {
    // Initialize generation service
    _generationService = PodcastGenerationService(PodcastNotificationService());
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AnalyticsService _analytics = AnalyticsService();
  late final PodcastGenerationService _generationService;

  /// Get current user ID
  String? get _userId => _auth.currentUser?.uid;

  /// Upload document to Firebase Storage
  Future<String> uploadDocument(File file, String fileName) async {
    try {
      if (_userId == null) throw Exception('User not authenticated');

      Logger.info('Uploading document: $fileName');

      final startTime = DateTime.now();
      final ref = _storage.ref().child('podcasts/documents/$_userId/$fileName');

      final uploadTask = ref.putFile(
        file,
        SettableMetadata(contentType: _getContentType(fileName)),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      final duration = DateTime.now().difference(startTime);

      _analytics.logEvent(
        eventName: 'podcast_document_uploaded',
        parameters: {
          'file_name': fileName,
          'file_size': await file.length(),
          'upload_time_ms': duration.inMilliseconds,
        },
      );

      Logger.info('Document uploaded successfully: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      Logger.error('Error uploading document', null, e);

      _analytics.logEvent(
        eventName: 'podcast_upload_error',
        parameters: {'error': e.toString()},
      );

      rethrow;
    }
  }

  /// Create a new podcast generation request
  Future<String> createPodcast({
    required String documentUrl,
    required String documentName,
    required String title,
    required PodcastQuality quality,
    required PodcastLength length,
  }) async {
    try {
      if (_userId == null) throw Exception('User not authenticated');

      Logger.info('Creating podcast generation request');

      final podcast = Podcast(
        id: '',
        userId: _userId!,
        title: title,
        documentName: documentName,
        quality: quality,
        length: length,
        status: PodcastStatus.processing,
        createdAt: DateTime.now(),
        estimatedCost: _calculateEstimatedCost(quality, length),
      );

      final docRef =
          await _firestore.collection('podcasts').add(podcast.toFirestore());

      _analytics.logEvent(
        eventName: 'podcast_generation_started',
        parameters: {
          'podcast_id': docRef.id,
          'quality': quality.name,
          'length': length.name,
          'estimated_cost': podcast.estimatedCost ?? 0,
        },
      );

      // Trigger the generation process with document name
      _triggerGeneration(docRef.id, documentUrl, documentName, quality, length);

      return docRef.id;
    } catch (e) {
      Logger.error('Error creating podcast', null, e);

      _analytics.logEvent(
        eventName: 'podcast_creation_error',
        parameters: {'error': e.toString()},
      );

      rethrow;
    }
  }

  /// Trigger podcast generation with local service (using ElevenLabs + Gemini)
  Future<void> _triggerGeneration(
    String podcastId,
    String documentUrl,
    String documentName,
    PodcastQuality quality,
    PodcastLength length,
  ) async {
    try {
      Logger.info(
          'Starting podcast generation with ElevenLabs for: $podcastId');

      // Call the local PodcastGenerationService with ElevenLabs + Gemini
      await _generationService.generatePodcast(
        podcastId: podcastId,
        documentUrl: documentUrl,
        documentName: documentName,
        quality: quality.name,
        length: length.name,
      );

      Logger.info('Podcast generation completed successfully for: $podcastId');
    } catch (e) {
      Logger.error('Error triggering podcast generation', null, e);

      // Update podcast status to failed
      await _firestore.collection('podcasts').doc(podcastId).update({
        'status': PodcastStatus.failed.name,
        'errorMessage': e.toString(),
      });

      rethrow;
    }
  }

  /// Get user's podcasts stream
  Stream<List<Podcast>> getUserPodcasts() {
    if (_userId == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('podcasts')
        .where('userId', isEqualTo: _userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Podcast.fromFirestore(doc)).toList();
    });
  }

  /// Get a specific podcast
  Future<Podcast?> getPodcast(String podcastId) async {
    try {
      final doc = await _firestore.collection('podcasts').doc(podcastId).get();

      if (!doc.exists) return null;

      return Podcast.fromFirestore(doc);
    } catch (e) {
      Logger.error('Error getting podcast', null, e);
      return null;
    }
  }

  /// Listen to podcast updates
  Stream<Podcast?> watchPodcast(String podcastId) {
    return _firestore
        .collection('podcasts')
        .doc(podcastId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return Podcast.fromFirestore(doc);
    });
  }

  /// Delete a podcast
  Future<void> deletePodcast(String podcastId) async {
    try {
      Logger.info('Deleting podcast: $podcastId');

      final podcast = await getPodcast(podcastId);
      if (podcast == null) return;

      // Delete audio file from storage
      if (podcast.audioUrl != null) {
        try {
          final ref = _storage.refFromURL(podcast.audioUrl!);
          await ref.delete();
        } catch (e) {
          Logger.error('Error deleting audio file', null, e);
        }
      }

      // Delete document from Firestore
      await _firestore.collection('podcasts').doc(podcastId).delete();

      _analytics.logEvent(
        eventName: 'podcast_deleted',
        parameters: {'podcast_id': podcastId},
      );

      Logger.info('Podcast deleted successfully');
    } catch (e) {
      Logger.error('Error deleting podcast', null, e);
      rethrow;
    }
  }

  /// Update podcast title
  Future<void> updatePodcastTitle(String podcastId, String newTitle) async {
    try {
      await _firestore.collection('podcasts').doc(podcastId).update({
        'title': newTitle,
      });

      Logger.info('Podcast title updated: $podcastId');
    } catch (e) {
      Logger.error('Error updating podcast title', null, e);
      rethrow;
    }
  }

  /// Download podcast audio file
  Future<String> downloadPodcast(String podcastId) async {
    try {
      final podcast = await getPodcast(podcastId);
      if (podcast == null || podcast.audioUrl == null) {
        throw Exception('Podcast audio not available');
      }

      Logger.info('Downloading podcast: $podcastId');

      final startTime = DateTime.now();

      // In a real implementation, this would download the file
      // For now, we return the URL
      final downloadUrl = podcast.audioUrl!;

      final duration = DateTime.now().difference(startTime);

      _analytics.logEvent(
        eventName: 'podcast_downloaded',
        parameters: {
          'podcast_id': podcastId,
          'download_time_ms': duration.inMilliseconds,
        },
      );

      Logger.info('Podcast downloaded successfully');
      return downloadUrl;
    } catch (e) {
      Logger.error('Error downloading podcast', null, e);

      _analytics.logEvent(
        eventName: 'podcast_download_error',
        parameters: {
          'podcast_id': podcastId,
          'error': e.toString(),
        },
      );

      rethrow;
    }
  }

  /// Calculate estimated cost based on quality and length
  double _calculateEstimatedCost(PodcastQuality quality, PodcastLength length) {
    // Estimate characters based on length (approx 150 words per minute, 5 chars per word)
    final estimatedChars = length.estimatedMinutes * 150 * 5;

    // ElevenLabs TTS: approximately $0.30 per 1K characters
    const costPer1K = 0.30;

    return (estimatedChars / 1000) * costPer1K;
  }

  /// Get content type from file name
  String _getContentType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();

    switch (extension) {
      case 'pdf':
        return 'application/pdf';
      case 'doc':
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'txt':
        return 'text/plain';
      default:
        return 'application/octet-stream';
    }
  }

  /// Track podcast play event
  void trackPodcastPlay(String podcastId, String quality, int durationSeconds) {
    _analytics.logEvent(
      eventName: 'podcast_played',
      parameters: {
        'podcast_id': podcastId,
        'quality': quality,
        'duration_seconds': durationSeconds,
      },
    );
  }

  /// Track podcast share event
  void trackPodcastShare(String podcastId, String shareMethod) {
    _analytics.logEvent(
      eventName: 'podcast_shared',
      parameters: {
        'podcast_id': podcastId,
        'share_method': shareMethod,
      },
    );
  }
}
