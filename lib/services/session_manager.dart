import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

/// Manages voice chat sessions for 24+ hour continuous conversations
///
/// Features:
/// - Local persistence via SharedPreferences
/// - Optional Firestore backup for cross-device sync
/// - Automatic session restoration on app restart
/// - Conversation history preservation
/// - WebSocket session ID tracking
///
/// Usage:
/// ```dart
/// final sessionManager = SessionManager();
/// await sessionManager.initialize();
///
/// // Save session
/// await sessionManager.saveSession(VoiceChatSession(...));
///
/// // Restore session
/// final session = await sessionManager.restoreSession();
/// ```
class SessionManager {
  static const String _sessionKey = 'voice_chat_session';
  static const String _firestoreCollection = 'voice_chat_sessions';

  SharedPreferences? _prefs;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _useFirestoreBackup = true;
  bool _isInitialized = false;

  /// Initialize the session manager
  Future<void> initialize({bool useFirestoreBackup = true}) async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _useFirestoreBackup = useFirestoreBackup;
      _isInitialized = true;
      Logger.info(
          '✅ SessionManager initialized (Firestore: $_useFirestoreBackup)');
    } catch (e) {
      Logger.error('Failed to initialize SessionManager: $e');
      throw Exception('SessionManager initialization failed: $e');
    }
  }

  /// Save a voice chat session
  Future<void> saveSession(VoiceChatSession session) async {
    if (!_isInitialized) {
      throw Exception(
          'SessionManager not initialized. Call initialize() first.');
    }

    try {
      // Save to SharedPreferences (local persistence)
      final sessionJson = jsonEncode(session.toJson());
      await _prefs!.setString(_sessionKey, sessionJson);
      Logger.info('✅ Session saved locally: ${session.sessionId}');

      // Optionally backup to Firestore
      if (_useFirestoreBackup && _auth.currentUser != null) {
        await _saveToFirestore(session);
      }
    } catch (e) {
      Logger.error('Failed to save session: $e');
      throw Exception('Session save failed: $e');
    }
  }

  /// Restore the most recent voice chat session
  Future<VoiceChatSession?> restoreSession() async {
    if (!_isInitialized) {
      throw Exception(
          'SessionManager not initialized. Call initialize() first.');
    }

    try {
      // Try local SharedPreferences first
      final sessionJson = _prefs!.getString(_sessionKey);
      if (sessionJson != null) {
        final sessionData = jsonDecode(sessionJson) as Map<String, dynamic>;
        final session = VoiceChatSession.fromJson(sessionData);
        Logger.info('✅ Session restored from local: ${session.sessionId}');
        return session;
      }

      // Fallback to Firestore if local not found
      if (_useFirestoreBackup && _auth.currentUser != null) {
        return await _restoreFromFirestore();
      }

      Logger.info('No session to restore');
      return null;
    } catch (e) {
      Logger.error('Failed to restore session: $e');
      return null; // Don't throw, just return null
    }
  }

  /// Clear the current session
  Future<void> clearSession() async {
    if (!_isInitialized) return;

    try {
      await _prefs!.remove(_sessionKey);
      Logger.info('✅ Session cleared locally');

      // Also delete from Firestore
      if (_useFirestoreBackup && _auth.currentUser != null) {
        await _deleteFromFirestore();
      }
    } catch (e) {
      Logger.error('Failed to clear session: $e');
    }
  }

  /// Update conversation history in existing session
  Future<void> updateConversationHistory(
    String sessionId,
    List<Map<String, String>> history,
  ) async {
    if (!_isInitialized) return;

    try {
      final session = await restoreSession();
      if (session != null && session.sessionId == sessionId) {
        final updatedSession = session.copyWith(
          conversationHistory: history,
          lastUpdated: DateTime.now(),
        );
        await saveSession(updatedSession);
      }
    } catch (e) {
      Logger.error('Failed to update conversation history: $e');
    }
  }

  /// Save session to Firestore (backup)
  Future<void> _saveToFirestore(VoiceChatSession session) async {
    try {
      final userId = _auth.currentUser!.uid;
      await _firestore
          .collection(_firestoreCollection)
          .doc(userId)
          .set(session.toJson());
      Logger.info('✅ Session backed up to Firestore');
    } catch (e) {
      Logger.warning('Failed to backup to Firestore: $e');
      // Don't throw - Firestore backup is optional
    }
  }

  /// Restore session from Firestore
  Future<VoiceChatSession?> _restoreFromFirestore() async {
    try {
      final userId = _auth.currentUser!.uid;
      final doc =
          await _firestore.collection(_firestoreCollection).doc(userId).get();

      if (doc.exists) {
        final session = VoiceChatSession.fromJson(doc.data()!);
        Logger.info('✅ Session restored from Firestore: ${session.sessionId}');

        // Also save to local cache
        await _prefs!.setString(_sessionKey, jsonEncode(session.toJson()));

        return session;
      }
      return null;
    } catch (e) {
      Logger.warning('Failed to restore from Firestore: $e');
      return null;
    }
  }

  /// Delete session from Firestore
  Future<void> _deleteFromFirestore() async {
    try {
      final userId = _auth.currentUser!.uid;
      await _firestore.collection(_firestoreCollection).doc(userId).delete();
      Logger.info('✅ Session deleted from Firestore');
    } catch (e) {
      Logger.warning('Failed to delete from Firestore: $e');
    }
  }

  /// Check if a valid session exists
  Future<bool> hasActiveSession() async {
    if (!_isInitialized) return false;

    final session = await restoreSession();
    if (session == null) return false;

    // Check if session is still valid (not expired)
    final now = DateTime.now();
    final sessionAge = now.difference(session.lastUpdated);

    // Sessions expire after 7 days of inactivity
    const maxSessionAge = Duration(days: 7);

    return sessionAge < maxSessionAge;
  }
}

/// Voice chat session data model
class VoiceChatSession {
  final String sessionId;
  final String conversationId;
  final String conversationTitle;
  final List<Map<String, String>> conversationHistory;
  final DateTime createdAt;
  final DateTime lastUpdated;
  final int messageCount;
  final String selectedVoice;
  final bool continuousMode;

  VoiceChatSession({
    required this.sessionId,
    required this.conversationId,
    required this.conversationTitle,
    required this.conversationHistory,
    required this.createdAt,
    required this.lastUpdated,
    required this.messageCount,
    required this.selectedVoice,
    required this.continuousMode,
  });

  /// Create from JSON
  factory VoiceChatSession.fromJson(Map<String, dynamic> json) {
    return VoiceChatSession(
      sessionId: json['sessionId'] as String,
      conversationId: json['conversationId'] as String,
      conversationTitle: json['conversationTitle'] as String,
      conversationHistory: (json['conversationHistory'] as List<dynamic>)
          .map((e) => Map<String, String>.from(e as Map))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastUpdated: DateTime.parse(json['lastUpdated'] as String),
      messageCount: json['messageCount'] as int,
      selectedVoice: json['selectedVoice'] as String,
      continuousMode: json['continuousMode'] as bool,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'sessionId': sessionId,
      'conversationId': conversationId,
      'conversationTitle': conversationTitle,
      'conversationHistory': conversationHistory,
      'createdAt': createdAt.toIso8601String(),
      'lastUpdated': lastUpdated.toIso8601String(),
      'messageCount': messageCount,
      'selectedVoice': selectedVoice,
      'continuousMode': continuousMode,
    };
  }

  /// Create a copy with updated fields
  VoiceChatSession copyWith({
    String? sessionId,
    String? conversationId,
    String? conversationTitle,
    List<Map<String, String>>? conversationHistory,
    DateTime? createdAt,
    DateTime? lastUpdated,
    int? messageCount,
    String? selectedVoice,
    bool? continuousMode,
  }) {
    return VoiceChatSession(
      sessionId: sessionId ?? this.sessionId,
      conversationId: conversationId ?? this.conversationId,
      conversationTitle: conversationTitle ?? this.conversationTitle,
      conversationHistory: conversationHistory ?? this.conversationHistory,
      createdAt: createdAt ?? this.createdAt,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      messageCount: messageCount ?? this.messageCount,
      selectedVoice: selectedVoice ?? this.selectedVoice,
      continuousMode: continuousMode ?? this.continuousMode,
    );
  }

  /// Create new session
  factory VoiceChatSession.create({
    required String sessionId,
    String conversationTitle = '',
    String selectedVoice = 'Kore',
    bool continuousMode = true,
  }) {
    final now = DateTime.now();
    return VoiceChatSession(
      sessionId: sessionId,
      conversationId: sessionId, // Use same ID initially
      conversationTitle: conversationTitle,
      conversationHistory: [],
      createdAt: now,
      lastUpdated: now,
      messageCount: 0,
      selectedVoice: selectedVoice,
      continuousMode: continuousMode,
    );
  }
}
