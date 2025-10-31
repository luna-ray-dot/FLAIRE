import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ai_tutoring.dart';
import '../utils/logger.dart';

/// ✅ SOLUTIONS 6, 7, 8: Helper service for undo, bookmarks, and export
class TutoringHelpersService {
  static final TutoringHelpersService _instance =
      TutoringHelpersService._internal();
  factory TutoringHelpersService() => _instance;
  TutoringHelpersService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ✅ SOLUTION 6: Undo for accidental deletes
  TutoringSession? _deletedSession;
  DateTime? _deleteTime;
  static const Duration _undoTimeout = Duration(seconds: 5);

  /// Store deleted session for undo (5 seconds window)
  void storeDeletedSession(TutoringSession session) {
    _deletedSession = session;
    _deleteTime = DateTime.now();
    Logger.info('Deleted session stored for undo: ${session.id}');
  }

  /// Check if undo is available
  bool canUndo() {
    if (_deletedSession == null || _deleteTime == null) return false;

    final elapsed = DateTime.now().difference(_deleteTime!);
    return elapsed < _undoTimeout;
  }

  /// Undo delete and restore session
  Future<TutoringSession?> undoDelete() async {
    if (!canUndo()) {
      Logger.warning('Undo timeout expired');
      return null;
    }

    final session = _deletedSession;
    _deletedSession = null;
    _deleteTime = null;

    if (session != null) {
      try {
        // Restore to Firestore
        await _firestore
            .collection('tutoring_sessions')
            .doc(session.id)
            .set(session.toMap());

        Logger.info('Session restored from undo: ${session.id}');
        return session;
      } catch (e) {
        Logger.error('Failed to restore session: $e');
        return null;
      }
    }

    return null;
  }

  /// Clear undo cache
  void clearUndo() {
    _deletedSession = null;
    _deleteTime = null;
  }

  // ✅ SOLUTION 7: Session Bookmarking and Folders

  /// Get all bookmark folders for current user
  Future<List<String>> getBookmarkFolders() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      final prefs = await SharedPreferences.getInstance();
      final key = 'bookmark_folders_${user.uid}';
      final folders =
          prefs.getStringList(key) ?? ['General', 'Important', 'Review Later'];
      return folders;
    } catch (e) {
      Logger.error('Failed to get bookmark folders: $e');
      return ['General', 'Important', 'Review Later'];
    }
  }

  /// Add a new bookmark folder
  Future<bool> addBookmarkFolder(String folderName) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final prefs = await SharedPreferences.getInstance();
      final key = 'bookmark_folders_${user.uid}';
      final folders =
          prefs.getStringList(key) ?? ['General', 'Important', 'Review Later'];

      if (!folders.contains(folderName)) {
        folders.add(folderName);
        await prefs.setStringList(key, folders);
        Logger.info('Added bookmark folder: $folderName');
        return true;
      }

      return false;
    } catch (e) {
      Logger.error('Failed to add bookmark folder: $e');
      return false;
    }
  }

  /// Add session to bookmark folder
  Future<bool> addToBookmark(String sessionId, String folderName) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      await _firestore.collection('tutoring_sessions').doc(sessionId).update({
        'bookmarkFolder': folderName,
        'bookmarkedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Added session $sessionId to folder: $folderName');
      return true;
    } catch (e) {
      Logger.error('Failed to add to bookmark: $e');
      return false;
    }
  }

  /// Remove session from bookmarks
  Future<bool> removeFromBookmark(String sessionId) async {
    try {
      await _firestore.collection('tutoring_sessions').doc(sessionId).update({
        'bookmarkFolder': FieldValue.delete(),
        'bookmarkedAt': FieldValue.delete(),
      });

      Logger.info('Removed session $sessionId from bookmarks');
      return true;
    } catch (e) {
      Logger.error('Failed to remove from bookmark: $e');
      return false;
    }
  }

  /// Get sessions in a bookmark folder
  Future<List<TutoringSession>> getSessionsInFolder(String folderName) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      final snapshot = await _firestore
          .collection('tutoring_sessions')
          .where('userId', isEqualTo: user.uid)
          .where('bookmarkFolder', isEqualTo: folderName)
          .orderBy('bookmarkedAt', descending: true)
          .get();

      final sessions = <TutoringSession>[];
      for (final doc in snapshot.docs) {
        try {
          sessions.add(TutoringSession.fromMap(doc.data()));
        } catch (e) {
          Logger.error('Failed to parse session ${doc.id}: $e');
        }
      }

      return sessions;
    } catch (e) {
      Logger.error('Failed to get sessions in folder: $e');
      return [];
    }
  }

  // ✅ SOLUTION 8: Export to Notes Feature

  /// Export single session to markdown format
  String exportSessionToMarkdown(TutoringSession session) {
    final buffer = StringBuffer();

    buffer.writeln('# FLAIRE AI Tutoring Session');
    buffer.writeln();
    buffer.writeln('**Subject:** ${session.subject}');
    buffer.writeln('**Difficulty:** ${session.difficulty}');
    buffer.writeln('**Date:** ${_formatDate(session.timestamp)}');
    buffer.writeln();
    buffer.writeln('---');
    buffer.writeln();

    buffer.writeln('## Question');
    buffer.writeln();
    buffer.writeln(session.question);

    if (session.isEdited && session.originalQuestion != null) {
      buffer.writeln();
      buffer.writeln('*(Originally: ${session.originalQuestion})*');
    }
    buffer.writeln();

    buffer.writeln('---');
    buffer.writeln();
    buffer.writeln('## Answer');
    buffer.writeln();
    buffer.writeln(session.response);
    buffer.writeln();

    if (session.explanation.isNotEmpty) {
      buffer.writeln('---');
      buffer.writeln();
      buffer.writeln('## Explanation');
      buffer.writeln();
      buffer.writeln(session.explanation);
      buffer.writeln();
    }

    if (session.examples.isNotEmpty) {
      buffer.writeln('---');
      buffer.writeln();
      buffer.writeln('## Examples');
      buffer.writeln();
      for (var i = 0; i < session.examples.length; i++) {
        buffer.writeln('${i + 1}. ${session.examples[i]}');
      }
      buffer.writeln();
    }

    if (session.imageUrl != null && session.imageUrl!.isNotEmpty) {
      buffer.writeln('---');
      buffer.writeln();
      buffer.writeln('## Visual Aid');
      buffer.writeln();
      buffer.writeln('![Generated Illustration](${session.imageUrl})');
      buffer.writeln();
    }

    buffer.writeln('---');
    buffer.writeln();
    buffer.writeln('*Generated by FLAIRE - Your AI Learning Companion*');

    return buffer.toString();
  }

  /// Export multiple sessions to markdown
  String exportMultipleSessionsToMarkdown(List<TutoringSession> sessions,
      {String? title}) {
    final buffer = StringBuffer();

    buffer.writeln('# ${title ?? 'FLAIRE AI Tutoring Sessions'}');
    buffer.writeln();
    buffer.writeln('**Total Sessions:** ${sessions.length}');
    buffer.writeln('**Exported:** ${_formatDate(DateTime.now())}');
    buffer.writeln();
    buffer.writeln('---');
    buffer.writeln();

    for (var i = 0; i < sessions.length; i++) {
      buffer.writeln('## Session ${i + 1}: ${sessions[i].subject}');
      buffer.writeln();
      buffer.writeln('**Date:** ${_formatDate(sessions[i].timestamp)}');
      buffer.writeln('**Difficulty:** ${sessions[i].difficulty}');
      buffer.writeln();

      buffer.writeln('### Question');
      buffer.writeln(sessions[i].question);
      buffer.writeln();

      buffer.writeln('### Answer');
      buffer.writeln(sessions[i].response);
      buffer.writeln();

      if (sessions[i].explanation.isNotEmpty) {
        buffer.writeln('### Explanation');
        buffer.writeln(sessions[i].explanation);
        buffer.writeln();
      }

      buffer.writeln('---');
      buffer.writeln();
    }

    buffer.writeln('*Generated by FLAIRE - Your AI Learning Companion*');

    return buffer.toString();
  }

  /// Export session to plain text format
  String exportSessionToPlainText(TutoringSession session) {
    final buffer = StringBuffer();

    buffer.writeln('FLAIRE AI TUTORING SESSION');
    buffer.writeln('=' * 50);
    buffer.writeln();
    buffer.writeln('Subject: ${session.subject}');
    buffer.writeln('Difficulty: ${session.difficulty}');
    buffer.writeln('Date: ${_formatDate(session.timestamp)}');
    buffer.writeln();
    buffer.writeln('-' * 50);
    buffer.writeln();

    buffer.writeln('QUESTION:');
    buffer.writeln(session.question);
    buffer.writeln();

    buffer.writeln('-' * 50);
    buffer.writeln();
    buffer.writeln('ANSWER:');
    buffer.writeln(session.response);
    buffer.writeln();

    if (session.explanation.isNotEmpty) {
      buffer.writeln('-' * 50);
      buffer.writeln();
      buffer.writeln('EXPLANATION:');
      buffer.writeln(session.explanation);
      buffer.writeln();
    }

    if (session.examples.isNotEmpty) {
      buffer.writeln('-' * 50);
      buffer.writeln();
      buffer.writeln('EXAMPLES:');
      for (var i = 0; i < session.examples.length; i++) {
        buffer.writeln('${i + 1}. ${session.examples[i]}');
      }
      buffer.writeln();
    }

    buffer.writeln('=' * 50);
    buffer.writeln('Generated by FLAIRE - Your AI Learning Companion');

    return buffer.toString();
  }

  /// Export session to JSON format
  String exportSessionToJson(TutoringSession session) {
    final jsonMap = session.toMap();
    jsonMap['exportedAt'] = DateTime.now().toIso8601String();
    jsonMap['exportVersion'] = '1.0';
    jsonMap['exportedBy'] = 'FLAIRE AI Tutoring';

    return const JsonEncoder.withIndent('  ').convert(jsonMap);
  }

  /// Helper: Format date
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  /// Get export formats
  List<String> get availableExportFormats => [
        'Markdown (.md)',
        'Plain Text (.txt)',
        'JSON (.json)',
      ];

  /// Get file extension for format
  String getFileExtension(String format) {
    if (format.contains('Markdown')) return 'md';
    if (format.contains('JSON')) return 'json';
    return 'txt';
  }

  /// Generate filename for export
  String generateExportFilename(TutoringSession session, String extension) {
    final subject = session.subject.replaceAll(' ', '_');
    final date = session.timestamp.toString().substring(0, 10);
    return 'FLAIRE_${subject}_$date.$extension';
  }
}
