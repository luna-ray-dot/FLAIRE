import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/voice_note.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';

class VoiceNotesProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  List<VoiceNote> _voiceNotes = [];
  bool _isLoading = false;
  String? _error;

  List<VoiceNote> get voiceNotes => _voiceNotes;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Load voice notes for a user
  Future<void> loadVoiceNotes(String userId) async {
    try {
      _setLoading(true);
      _clearError();

      final snapshot = await _firestore
          .collection('voice_notes')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      _voiceNotes =
          snapshot.docs.map((doc) => VoiceNote.fromFirestore(doc)).toList();

      Logger.info('Loaded ${_voiceNotes.length} voice notes for user: $userId');
    } catch (e) {
      Logger.error('Error loading voice notes: $e');
      _setError('Failed to load voice notes');
    } finally {
      _setLoading(false);
    }
  }

  // Create a new voice note
  Future<void> createVoiceNote({
    required String userId,
    required String subjectId,
    required String title,
    String? description,
    required VoiceNoteType type,
    required String audioUrl,
    String? transcript,
    required Duration duration,
    required int fileSizeBytes,
    List<String> tags = const [],
    bool isPublic = false,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final voiceNote = VoiceNote(
        id: '',
        userId: userId,
        subjectId: subjectId,
        title: title,
        description: description,
        type: type,
        audioUrl: audioUrl,
        transcript: transcript,
        duration: duration,
        fileSizeBytes: fileSizeBytes,
        createdAt: DateTime.now(),
        tags: tags,
        isPublic: isPublic,
      );

      await _firestore.collection('voice_notes').add(voiceNote.toFirestore());

      Logger.info('Voice note created: $title');
    } catch (e) {
      Logger.error('Error creating voice note: $e');
      _setError('Failed to create voice note');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Update voice note
  Future<void> updateVoiceNote(
      String voiceNoteId, Map<String, dynamic> updates) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore
          .collection('voice_notes')
          .doc(voiceNoteId)
          .update(updates);

      // Update local list
      final index = _voiceNotes.indexWhere((note) => note.id == voiceNoteId);
      if (index != -1) {
        final updatedNote = _voiceNotes[index].copyWith(
          title: updates['title'],
          description: updates['description'],
          tags: updates['tags'] != null
              ? List<String>.from(updates['tags'])
              : null,
          isPublic: updates['isPublic'],
        );
        _voiceNotes[index] = updatedNote;
        notifyListeners();
      }

      Logger.info('Voice note updated: $voiceNoteId');
    } catch (e) {
      Logger.error('Error updating voice note: $e');
      _setError('Failed to update voice note');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Delete voice note
  Future<void> deleteVoiceNote(String voiceNoteId) async {
    try {
      _setLoading(true);
      _clearError();

      // Get the voice note to delete the audio file
      final voiceNote =
          _voiceNotes.firstWhere((note) => note.id == voiceNoteId);

      // Delete audio file from storage
      try {
        final ref = _storage.refFromURL(voiceNote.audioUrl);
        await ref.delete();
      } catch (e) {
        Logger.warning('Could not delete audio file: $e');
      }

      // Delete from Firestore
      await _firestore.collection('voice_notes').doc(voiceNoteId).delete();

      // Remove from local list
      _voiceNotes.removeWhere((note) => note.id == voiceNoteId);
      notifyListeners();

      Logger.info('Voice note deleted: $voiceNoteId');
    } catch (e) {
      Logger.error('Error deleting voice note: $e');
      _setError('Failed to delete voice note');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Toggle bookmark
  Future<void> toggleBookmark(String voiceNoteId) async {
    try {
      final index = _voiceNotes.indexWhere((note) => note.id == voiceNoteId);
      if (index == -1) return;

      final currentBookmarkStatus = _voiceNotes[index].isBookmarked;

      await _firestore.collection('voice_notes').doc(voiceNoteId).update({
        'isBookmarked': !currentBookmarkStatus,
      });

      // Update local list
      _voiceNotes[index] = _voiceNotes[index].copyWith(
        isBookmarked: !currentBookmarkStatus,
      );
      notifyListeners();

      Logger.info('Bookmark toggled for voice note: $voiceNoteId');
    } catch (e) {
      Logger.error('Error toggling bookmark: $e');
      _setError('Failed to update bookmark');
      rethrow;
    }
  }

  // Update play count
  Future<void> updatePlayCount(String voiceNoteId) async {
    try {
      final index = _voiceNotes.indexWhere((note) => note.id == voiceNoteId);
      if (index == -1) return;

      final newPlayCount = _voiceNotes[index].playCount + 1;

      await _firestore.collection('voice_notes').doc(voiceNoteId).update({
        'playCount': newPlayCount,
        'lastPlayedAt': FieldValue.serverTimestamp(),
      });

      // Update local list
      _voiceNotes[index] = _voiceNotes[index].copyWith(
        playCount: newPlayCount,
        lastPlayedAt: DateTime.now(),
      );
      notifyListeners();

      Logger.info('Play count updated for voice note: $voiceNoteId');
    } catch (e) {
      Logger.error('Error updating play count: $e');
    }
  }

  // Upload audio file
  Future<String> uploadAudioFile({
    required String userId,
    required String fileName,
    required List<int> audioData,
  }) async {
    try {
      final ref = _storage.ref().child('users/$userId/voice_notes/$fileName');

      final uploadTask = ref.putData(
        Uint8List.fromList(audioData),
        SettableMetadata(
          contentType: 'audio/mpeg',
        ),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      Logger.info('Audio file uploaded: $fileName');
      return downloadUrl;
    } catch (e) {
      Logger.error('Error uploading audio file: $e');
      rethrow;
    }
  }

  // Get voice notes by type
  List<VoiceNote> getVoiceNotesByType(VoiceNoteType type) {
    return _voiceNotes.where((note) => note.type == type).toList();
  }

  // Get bookmarked voice notes
  List<VoiceNote> getBookmarkedVoiceNotes() {
    return _voiceNotes.where((note) => note.isBookmarked).toList();
  }

  // Get public voice notes
  List<VoiceNote> getPublicVoiceNotes() {
    return _voiceNotes.where((note) => note.isPublic).toList();
  }

  // Search voice notes
  List<VoiceNote> searchVoiceNotes(String query) {
    if (query.isEmpty) return _voiceNotes;

    final lowercaseQuery = query.toLowerCase();
    return _voiceNotes.where((note) {
      return note.title.toLowerCase().contains(lowercaseQuery) ||
          (note.description?.toLowerCase().contains(lowercaseQuery) ?? false) ||
          note.tags.any((tag) => tag.toLowerCase().contains(lowercaseQuery));
    }).toList();
  }

  // Get voice note statistics
  Map<String, dynamic> getVoiceNoteStats() {
    final totalNotes = _voiceNotes.length;
    final totalDuration = _voiceNotes.fold(
      Duration.zero,
      (total, note) => total + note.duration,
    );
    final totalPlayCount =
        _voiceNotes.fold(0, (total, note) => total + note.playCount);
    final bookmarkedCount =
        _voiceNotes.where((note) => note.isBookmarked).length;
    final publicCount = _voiceNotes.where((note) => note.isPublic).length;

    final typeStats = <String, int>{};
    for (final note in _voiceNotes) {
      final typeName = note.type.toString().split('.').last;
      typeStats[typeName] = (typeStats[typeName] ?? 0) + 1;
    }

    return {
      'totalNotes': totalNotes,
      'totalDuration': totalDuration.inMinutes,
      'totalPlayCount': totalPlayCount,
      'bookmarkedCount': bookmarkedCount,
      'publicCount': publicCount,
      'typeStats': typeStats,
      'averageDuration':
          totalNotes > 0 ? (totalDuration.inMinutes / totalNotes).round() : 0,
    };
  }

  // Get recent voice notes
  List<VoiceNote> getRecentVoiceNotes({int limit = 5}) {
    final sortedNotes = List<VoiceNote>.from(_voiceNotes);
    sortedNotes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sortedNotes.take(limit).toList();
  }

  // Get most played voice notes
  List<VoiceNote> getMostPlayedVoiceNotes({int limit = 5}) {
    final sortedNotes = List<VoiceNote>.from(_voiceNotes);
    sortedNotes.sort((a, b) => b.playCount.compareTo(a.playCount));
    return sortedNotes.take(limit).toList();
  }

  // Get voice notes by subject
  List<VoiceNote> getVoiceNotesBySubject(String subjectId) {
    return _voiceNotes.where((note) => note.subjectId == subjectId).toList();
  }

  // Share voice note
  Future<void> shareVoiceNote(
    String voiceNoteId,
    List<String> userIds, {
    String? ownerName,
    String? noteTitle,
  }) async {
    try {
      await _firestore.collection('voice_notes').doc(voiceNoteId).update({
        'sharedWith': userIds,
      });

      // Notify recipients about the shared document
      final title = noteTitle ?? 'Voice Note';
      final sharer = ownerName ?? 'Someone';
      for (final userId in userIds) {
        await NotificationIntegration.documentShared(
          userId: userId,
          documentId: voiceNoteId,
          documentTitle: title,
          sharedBy: sharer,
        );
      }

      Logger.info('Voice note shared: $voiceNoteId');
    } catch (e) {
      Logger.error('Error sharing voice note: $e');
      _setError('Failed to share voice note');
      rethrow;
    }
  }

  // Make voice note public
  Future<void> makePublic(String voiceNoteId) async {
    try {
      await _firestore.collection('voice_notes').doc(voiceNoteId).update({
        'isPublic': true,
      });

      // Update local list
      final index = _voiceNotes.indexWhere((note) => note.id == voiceNoteId);
      if (index != -1) {
        _voiceNotes[index] = _voiceNotes[index].copyWith(isPublic: true);
        notifyListeners();
      }

      Logger.info('Voice note made public: $voiceNoteId');
    } catch (e) {
      Logger.error('Error making voice note public: $e');
      _setError('Failed to make voice note public');
      rethrow;
    }
  }

  // Make voice note private
  Future<void> makePrivate(String voiceNoteId) async {
    try {
      await _firestore.collection('voice_notes').doc(voiceNoteId).update({
        'isPublic': false,
        'sharedWith': null,
      });

      // Update local list
      final index = _voiceNotes.indexWhere((note) => note.id == voiceNoteId);
      if (index != -1) {
        _voiceNotes[index] = _voiceNotes[index].copyWith(
          isPublic: false,
          sharedWith: null,
        );
        notifyListeners();
      }

      Logger.info('Voice note made private: $voiceNoteId');
    } catch (e) {
      Logger.error('Error making voice note private: $e');
      _setError('Failed to make voice note private');
      rethrow;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}
