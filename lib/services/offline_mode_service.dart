import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/offline_data.dart';
import '../utils/logger.dart';

/// Offline mode service for complete offline functionality
class OfflineModeService {
  factory OfflineModeService() => _instance;
  OfflineModeService._internal();
  static final OfflineModeService _instance = OfflineModeService._internal();

  late SharedPreferences _prefs;
  final Connectivity _connectivity = Connectivity();

  bool _isInitialized = false;
  bool _isOfflineMode = false;
  String? _offlineDataPath;
  List<OfflineStudySession> _offlineSessions = [];
  List<OfflineDocument> _offlineDocuments = [];
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  /// Initialize offline mode service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize preferences
      _prefs = await SharedPreferences.getInstance();

      // Get offline data directory
      final directory = await getApplicationDocumentsDirectory();
      _offlineDataPath = '${directory.path}/offline_data';

      // Create offline data directory if it doesn't exist
      final offlineDir = Directory(_offlineDataPath!);
      if (!await offlineDir.exists()) {
        await offlineDir.create(recursive: true);
      }

      // Load offline data
      await _loadOfflineData();

      // Monitor connectivity
      await _monitorConnectivity();

      _isInitialized = true;
      Logger.info('Offline mode service initialized successfully');
    } catch (e) {
      Logger.error('Error initializing offline mode service: $e');
      rethrow;
    }
  }

  /// Load offline data from storage
  Future<void> _loadOfflineData() async {
    try {
      // Load offline sessions
      await _loadOfflineSessions();

      // Load offline documents
      await _loadOfflineDocuments();
    } catch (e) {
      Logger.error('Error loading offline data: $e');
    }
  }

  /// Load offline study sessions
  Future<void> _loadOfflineSessions() async {
    try {
      final prefs = _prefs;
      final sessionsJson = prefs.getString('offline_sessions');

      if (sessionsJson != null) {
        final sessionsList = json.decode(sessionsJson) as List;
        _offlineSessions = sessionsList
            .map((session) => OfflineStudySession.fromJson(session))
            .toList();
      }
    } catch (e) {
      Logger.error('Error loading offline sessions: $e');
    }
  }

  /// Load offline documents
  Future<void> _loadOfflineDocuments() async {
    try {
      final prefs = _prefs;
      final documentsJson = prefs.getString('offline_documents');

      if (documentsJson != null) {
        final documentsList = json.decode(documentsJson) as List;
        _offlineDocuments = documentsList
            .map((document) => OfflineDocument.fromJson(document))
            .toList();
      }
    } catch (e) {
      Logger.error('Error loading offline documents: $e');
    }
  }

  /// Save offline data to storage
  Future<void> _saveOfflineData() async {
    try {
      final prefs = _prefs;

      // Save offline sessions
      final sessionsJson =
          json.encode(_offlineSessions.map((s) => s.toJson()).toList());
      await prefs.setString('offline_sessions', sessionsJson);

      // Save offline documents
      final documentsJson =
          json.encode(_offlineDocuments.map((d) => d.toJson()).toList());
      await prefs.setString('offline_documents', documentsJson);
    } catch (e) {
      Logger.error('Error saving offline data: $e');
    }
  }

  /// Monitor connectivity changes
  Future<void> _monitorConnectivity() async {
    try {
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        (results) {
          _handleConnectivityChange(
            results.isNotEmpty ? results.first : ConnectivityResult.none,
          );
        },
      );
    } catch (e) {
      Logger.error('Error monitoring connectivity: $e');
    }
  }

  /// Handle connectivity changes
  void _handleConnectivityChange(ConnectivityResult result) {
    final wasOffline = _isOfflineMode;
    _isOfflineMode = result == ConnectivityResult.none;

    if (wasOffline && !_isOfflineMode) {
      // Came back online, sync data
      _syncOfflineData();
    }

    Logger.info(
        'Connectivity changed: ${result.name}, Offline mode: $_isOfflineMode');
  }

  /// Sync offline data when back online
  Future<void> _syncOfflineData() async {
    try {
      Logger.info('Syncing offline data...');

      // Sync offline sessions
      for (final session in _offlineSessions.where((s) => !s.isSynced)) {
        await _syncOfflineSession(session);
      }

      // Sync offline documents
      for (final document in _offlineDocuments.where((d) => !d.isSynced)) {
        await _syncOfflineDocument(document);
      }

      Logger.info('Offline data sync completed');
    } catch (e) {
      Logger.error('Error syncing offline data: $e');
    }
  }

  /// Sync offline study session with Firestore
  Future<void> _syncOfflineSession(OfflineStudySession session) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final auth = FirebaseAuth.instance;
      final userId = auth.currentUser?.uid;

      if (userId == null) {
        Logger.warning('Cannot sync offline session: User not authenticated');
        return;
      }

      // Upload session to Firestore
      await firestore.collection('study_sessions').doc(session.id).set({
        'userId': userId,
        'title': session.title,
        'questionIds': session.questionIds,
        'userAnswers': session.userAnswers,
        'startTime': Timestamp.fromDate(session.startTime),
        'endTime': session.endTime != null
            ? Timestamp.fromDate(session.endTime!)
            : null,
        'isCompleted': session.isCompleted,
        'syncedAt': FieldValue.serverTimestamp(),
        'createdOffline': true,
      });

      // Mark as synced locally
      final updatedSession = OfflineStudySession(
        id: session.id,
        userId: session.userId,
        title: session.title,
        questionIds: session.questionIds,
        userAnswers: session.userAnswers,
        startTime: session.startTime,
        endTime: session.endTime,
        isCompleted: session.isCompleted,
        synced: true,
      );

      final index = _offlineSessions.indexWhere((s) => s.id == session.id);
      if (index != -1) {
        _offlineSessions[index] = updatedSession;
        await _saveOfflineData();
      }

      Logger.info('Synced offline session: ${session.id}');
    } catch (e) {
      Logger.error('Error syncing offline session: $e');
    }
  }

  /// Sync offline document with Firestore
  Future<void> _syncOfflineDocument(OfflineDocument document) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final auth = FirebaseAuth.instance;
      final userId = auth.currentUser?.uid;

      if (userId == null) {
        Logger.warning('Cannot sync offline document: User not authenticated');
        return;
      }

      // Upload document to Firestore
      await firestore.collection('documents').doc(document.id).set({
        'userId': userId,
        'title': document.title,
        'content': document.content,
        'downloadedAt': Timestamp.fromDate(document.downloadedAt),
        'syncedAt': FieldValue.serverTimestamp(),
        'createdOffline': true,
      });

      // Mark as synced locally
      final updatedDocument = OfflineDocument(
        id: document.id,
        userId: document.userId,
        title: document.title,
        content: document.content,
        downloadedAt: document.downloadedAt,
        isSynced: true,
      );

      final index = _offlineDocuments.indexWhere((d) => d.id == document.id);
      if (index != -1) {
        _offlineDocuments[index] = updatedDocument;
        await _saveOfflineData();
      }

      Logger.info('Synced offline document: ${document.id}');
    } catch (e) {
      Logger.error('Error syncing offline document: $e');
    }
  }

  /// Check if offline mode is active
  bool isOfflineMode() {
    return _isOfflineMode;
  }

  /// Enable offline mode
  Future<void> enableOfflineMode() async {
    try {
      _isOfflineMode = true;
      final prefs = _prefs;
      await prefs.setBool('offline_mode_enabled', true);
      Logger.info('Offline mode enabled');
    } catch (e) {
      Logger.error('Error enabling offline mode: $e');
      rethrow;
    }
  }

  /// Disable offline mode
  Future<void> disableOfflineMode() async {
    try {
      _isOfflineMode = false;
      final prefs = _prefs;
      await prefs.setBool('offline_mode_enabled', false);
      Logger.info('Offline mode disabled');
    } catch (e) {
      Logger.error('Error disabling offline mode: $e');
      rethrow;
    }
  }

  /// Create offline study session
  Future<OfflineStudySession> createOfflineStudySession({
    required String userId,
    required String title,
    required List<String> questionIds,
  }) async {
    try {
      final session = OfflineStudySession(
        id: 'offline_session_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        title: title,
        questionIds: questionIds,
        userAnswers: {},
        startTime: DateTime.now(),
        isCompleted: false,
        synced: false,
      );

      _offlineSessions.add(session);
      await _saveOfflineData();

      Logger.info('Created offline study session: ${session.id}');
      return session;
    } catch (e) {
      Logger.error('Error creating offline study session: $e');
      rethrow;
    }
  }

  /// Update offline study session
  Future<void> updateOfflineStudySession({
    required String sessionId,
    String? title,
    Map<String, String>? userAnswers,
    DateTime? endTime,
    bool? isCompleted,
  }) async {
    try {
      final index = _offlineSessions.indexWhere((s) => s.id == sessionId);
      if (index == -1) {
        throw Exception('Offline study session not found: $sessionId');
      }

      final session = _offlineSessions[index];
      final updatedSession = OfflineStudySession(
        id: session.id,
        userId: session.userId,
        title: title ?? session.title,
        questionIds: session.questionIds,
        userAnswers: userAnswers ?? session.userAnswers,
        startTime: session.startTime,
        endTime: endTime ?? session.endTime,
        isCompleted: isCompleted ?? session.isCompleted,
        synced: session.isSynced,
      );

      _offlineSessions[index] = updatedSession;
      await _saveOfflineData();

      Logger.info('Updated offline study session: $sessionId');
    } catch (e) {
      Logger.error('Error updating offline study session: $e');
      rethrow;
    }
  }

  /// Get offline study sessions
  List<OfflineStudySession> getOfflineStudySessions() {
    return List.unmodifiable(_offlineSessions);
  }

  /// Get offline study session by ID
  OfflineStudySession? getOfflineStudySession(String sessionId) {
    try {
      return _offlineSessions.firstWhere((s) => s.id == sessionId);
    } catch (e) {
      return null;
    }
  }

  /// Delete offline study session
  Future<void> deleteOfflineStudySession(String sessionId) async {
    try {
      _offlineSessions.removeWhere((s) => s.id == sessionId);
      await _saveOfflineData();
      Logger.info('Deleted offline study session: $sessionId');
    } catch (e) {
      Logger.error('Error deleting offline study session: $e');
      rethrow;
    }
  }

  /// Download document for offline access
  Future<OfflineDocument> downloadDocumentForOffline({
    required String documentId,
    required String userId,
    required String title,
    required String content,
  }) async {
    try {
      final document = OfflineDocument(
        id: documentId,
        userId: userId,
        title: title,
        content: content,
        downloadedAt: DateTime.now(),
        isSynced: false,
      );

      _offlineDocuments.add(document);
      await _saveOfflineData();

      Logger.info('Downloaded document for offline access: $documentId');
      return document;
    } catch (e) {
      Logger.error('Error downloading document for offline: $e');
      rethrow;
    }
  }

  /// Get offline documents
  List<OfflineDocument> getOfflineDocuments() {
    return List.unmodifiable(_offlineDocuments);
  }

  /// Get offline document by ID
  OfflineDocument? getOfflineDocument(String documentId) {
    try {
      return _offlineDocuments.firstWhere((d) => d.id == documentId);
    } catch (e) {
      return null;
    }
  }

  /// Delete offline document
  Future<void> deleteOfflineDocument(String documentId) async {
    try {
      _offlineDocuments.removeWhere((d) => d.id == documentId);
      await _saveOfflineData();
      Logger.info('Deleted offline document: $documentId');
    } catch (e) {
      Logger.error('Error deleting offline document: $e');
      rethrow;
    }
  }

  /// Get offline storage usage
  Future<OfflineStorageUsage> getOfflineStorageUsage() async {
    try {
      int totalSize = 0;
      final int sessionCount = _offlineSessions.length;
      final int documentCount = _offlineDocuments.length;

      // Calculate storage size
      if (_offlineDataPath != null) {
        final directory = Directory(_offlineDataPath!);
        if (await directory.exists()) {
          await for (final entity in directory.list(recursive: true)) {
            if (entity is File) {
              totalSize += await entity.length();
            }
          }
        }
      }

      return OfflineStorageUsage(
        totalSize: totalSize,
        sessionCount: sessionCount,
        documentCount: documentCount,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error getting offline storage usage: $e');
      return OfflineStorageUsage.empty();
    }
  }

  /// Clear offline data
  Future<void> clearOfflineData() async {
    try {
      _offlineSessions.clear();
      _offlineDocuments.clear();
      await _saveOfflineData();

      // Clear offline files
      if (_offlineDataPath != null) {
        final directory = Directory(_offlineDataPath!);
        if (await directory.exists()) {
          await directory.delete(recursive: true);
          await directory.create(recursive: true);
        }
      }

      Logger.info('Cleared offline data');
    } catch (e) {
      Logger.error('Error clearing offline data: $e');
      rethrow;
    }
  }

  /// Get offline mode status
  OfflineModeStatus getOfflineModeStatus() {
    return OfflineModeStatus(
      isOfflineMode: _isOfflineMode,
      sessionCount: _offlineSessions.length,
      documentCount: _offlineDocuments.length,
      unsyncedSessions: _offlineSessions.where((s) => !s.isSynced).length,
      unsyncedDocuments: _offlineDocuments.where((d) => !d.isSynced).length,
      lastSyncTime: DateTime.now(),
    );
  }

  /// Check if data is available offline
  bool isDataAvailableOffline(String dataId, String dataType) {
    switch (dataType) {
      case 'session':
        return _offlineSessions.any((s) => s.id == dataId);
      case 'document':
        return _offlineDocuments.any((d) => d.id == dataId);
      default:
        return false;
    }
  }

  /// Get offline data by type
  List<dynamic> getOfflineDataByType(String dataType) {
    switch (dataType) {
      case 'session':
        return _offlineSessions;
      case 'document':
        return _offlineDocuments;
      default:
        return [];
    }
  }

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Dispose resources
  void dispose() {
    _connectivitySubscription?.cancel();
  }
}

/// Offline storage usage model
class OfflineStorageUsage {
  OfflineStorageUsage({
    required this.totalSize,
    required this.sessionCount,
    required this.documentCount,
    required this.lastUpdated,
  });

  factory OfflineStorageUsage.empty() {
    return OfflineStorageUsage(
      totalSize: 0,
      sessionCount: 0,
      documentCount: 0,
      lastUpdated: DateTime.now(),
    );
  }
  final int totalSize; // bytes
  final int sessionCount;
  final int documentCount;
  final DateTime lastUpdated;

  String get formattedSize {
    if (totalSize < 1024) {
      return '$totalSize B';
    } else if (totalSize < 1024 * 1024) {
      return '${(totalSize / 1024).toStringAsFixed(1)} KB';
    } else if (totalSize < 1024 * 1024 * 1024) {
      return '${(totalSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(totalSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }
}

/// Offline mode status model
class OfflineModeStatus {
  OfflineModeStatus({
    required this.isOfflineMode,
    required this.sessionCount,
    required this.documentCount,
    required this.unsyncedSessions,
    required this.unsyncedDocuments,
    required this.lastSyncTime,
  });
  final bool isOfflineMode;
  final int sessionCount;
  final int documentCount;
  final int unsyncedSessions;
  final int unsyncedDocuments;
  final DateTime lastSyncTime;

  bool get hasUnsyncedData => unsyncedSessions > 0 || unsyncedDocuments > 0;
}
