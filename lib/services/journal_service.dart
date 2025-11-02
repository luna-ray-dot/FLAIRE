import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/journal_entry.dart';
import '../utils/logger.dart';

/// Service for managing student journal/diary entries
/// Fully offline-capable with Firestore sync
class JournalService extends ChangeNotifier {
  static final JournalService _instance = JournalService._internal();
  factory JournalService() => _instance;
  JournalService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Box<JournalEntry>? _journalBox;
  bool _isInitialized = false;

  List<JournalEntry> _entries = [];
  List<JournalEntry> get entries => _entries;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize Hive box for offline storage
      if (!Hive.isAdapterRegistered(20)) {
        Hive.registerAdapter(JournalEntryAdapter());
      }

      _journalBox = await Hive.openBox<JournalEntry>('journal_entries');

      // Load entries from Hive
      _entries = _journalBox!.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

      _isInitialized = true;
      notifyListeners();

      Logger.info('JournalService initialized with ${_entries.length} entries');
    } catch (e) {
      Logger.error('Error initializing JournalService: $e');
      rethrow;
    }
  }

  /// Create a new journal entry
  Future<JournalEntry> createEntry({
    required String userId,
    required String title,
    required String content,
    List<String>? tags,
    String? mood,
    String? subject,
  }) async {
    try {
      final entry = JournalEntry.create(
        userId: userId,
        title: title,
        content: content,
        tags: tags,
        mood: mood,
        subject: subject,
      );

      // Save to Hive (offline storage)
      await _journalBox?.put(entry.id, entry);

      // Add to local list
      _entries.insert(0, entry);
      notifyListeners();

      // Sync to Firestore in background
      _syncToFirestore(entry);

      Logger.info('Created journal entry: ${entry.id}');
      return entry;
    } catch (e) {
      Logger.error('Error creating journal entry: $e');
      rethrow;
    }
  }

  /// Update an existing journal entry
  Future<void> updateEntry(
    String entryId, {
    String? title,
    String? content,
    List<String>? tags,
    String? mood,
    bool? isPinned,
    String? subject,
  }) async {
    try {
      final entry = _journalBox?.get(entryId);
      if (entry == null) {
        throw Exception('Entry not found: $entryId');
      }

      entry.updateContent(
        title: title,
        content: content,
        tags: tags,
        mood: mood,
        isPinned: isPinned,
        subject: subject,
      );

      // Save to Hive
      await entry.save();

      // Update local list
      final index = _entries.indexWhere((e) => e.id == entryId);
      if (index != -1) {
        _entries[index] = entry;
        _entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        notifyListeners();
      }

      // Sync to Firestore
      _syncToFirestore(entry);

      Logger.info('Updated journal entry: $entryId');
    } catch (e) {
      Logger.error('Error updating journal entry: $e');
      rethrow;
    }
  }

  /// Delete a journal entry
  Future<void> deleteEntry(String entryId) async {
    try {
      // Delete from Hive
      await _journalBox?.delete(entryId);

      // Remove from local list
      _entries.removeWhere((e) => e.id == entryId);
      notifyListeners();

      // Delete from Firestore
      try {
        await _firestore.collection('journal_entries').doc(entryId).delete();
      } catch (e) {
        Logger.warning('Could not delete from Firestore (offline?): $e');
      }

      Logger.info('Deleted journal entry: $entryId');
    } catch (e) {
      Logger.error('Error deleting journal entry: $e');
      rethrow;
    }
  }

  /// Get entries for a specific date
  List<JournalEntry> getEntriesForDate(DateTime date) {
    return _entries.where((entry) {
      final entryDate = entry.createdAt;
      return entryDate.year == date.year &&
          entryDate.month == date.month &&
          entryDate.day == date.day;
    }).toList();
  }

  /// Get entries for a date range
  List<JournalEntry> getEntriesInRange(DateTime start, DateTime end) {
    return _entries.where((entry) {
      return entry.createdAt.isAfter(start) && entry.createdAt.isBefore(end);
    }).toList();
  }

  /// Search entries by text
  List<JournalEntry> searchEntries(String query) {
    final lowerQuery = query.toLowerCase();
    return _entries.where((entry) {
      return entry.title.toLowerCase().contains(lowerQuery) ||
          entry.content.toLowerCase().contains(lowerQuery) ||
          entry.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
    }).toList();
  }

  /// Get entries by mood
  List<JournalEntry> getEntriesByMood(String mood) {
    return _entries.where((entry) => entry.mood == mood).toList();
  }

  /// Get entries by subject
  List<JournalEntry> getEntriesBySubject(String subject) {
    return _entries.where((entry) => entry.subject == subject).toList();
  }

  /// Get pinned entries
  List<JournalEntry> getPinnedEntries() {
    return _entries.where((entry) => entry.isPinned).toList();
  }

  /// Toggle pin status
  Future<void> togglePin(String entryId) async {
    final entry = _journalBox?.get(entryId);
    if (entry != null) {
      await updateEntry(entryId, isPinned: !entry.isPinned);
    }
  }

  /// Sync entry to Firestore
  Future<void> _syncToFirestore(JournalEntry entry) async {
    try {
      await _firestore
          .collection('journal_entries')
          .doc(entry.id)
          .set(entry.toJson());

      entry.isSynced = true;
      await entry.save();

      Logger.info('Synced journal entry to Firestore: ${entry.id}');
    } catch (e) {
      Logger.warning('Could not sync to Firestore (offline?): $e');
    }
  }

  /// Sync all unsynced entries to Firestore
  Future<void> syncAllEntries(String userId) async {
    try {
      final unsyncedEntries = _entries.where((e) => !e.isSynced).toList();

      for (final entry in unsyncedEntries) {
        await _syncToFirestore(entry);
      }

      Logger.info('Synced ${unsyncedEntries.length} entries to Firestore');
    } catch (e) {
      Logger.error('Error syncing entries: $e');
    }
  }

  /// Load entries from Firestore (for new device/reinstall)
  Future<void> loadFromFirestore(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('journal_entries')
          .where('userId', isEqualTo: userId)
          .orderBy('updatedAt', descending: true)
          .get();

      for (final doc in snapshot.docs) {
        final entry = JournalEntry.fromJson(doc.data());

        // Only add if not already in Hive
        if (_journalBox?.get(entry.id) == null) {
          await _journalBox?.put(entry.id, entry);
          _entries.add(entry);
        }
      }

      _entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      notifyListeners();

      Logger.info('Loaded ${snapshot.docs.length} entries from Firestore');
    } catch (e) {
      Logger.error('Error loading from Firestore: $e');
    }
  }

  /// Get statistics
  Future<Map<String, dynamic>> getStatistics(String userId) async {
    final entries = _entries.where((e) => e.userId == userId).toList();

    if (entries.isEmpty) {
      return {
        'totalEntries': 0,
        'totalWords': 0,
        'averageWords': 0,
        'entriesThisWeek': 0,
        'entriesThisMonth': 0,
        'moodDistribution': <String, int>{},
        'pinnedCount': 0,
      };
    }

    final totalWords = entries.fold<int>(0, (total, e) => total + e.wordCount);
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final monthAgo = DateTime(now.year, now.month - 1, now.day);

    final moodDistribution = <String, int>{};
    for (var entry in entries) {
      moodDistribution[entry.mood] = (moodDistribution[entry.mood] ?? 0) + 1;
    }

    return {
      'totalEntries': entries.length,
      'totalWords': totalWords,
      'averageWords': totalWords ~/ entries.length,
      'entriesThisWeek':
          entries.where((e) => e.createdAt.isAfter(weekAgo)).length,
      'entriesThisMonth':
          entries.where((e) => e.createdAt.isAfter(monthAgo)).length,
      'moodDistribution': moodDistribution,
      'pinnedCount': entries.where((e) => e.isPinned).length,
    };
  }

  /// Get entry by ID
  JournalEntry? getEntry(String entryId) {
    return _journalBox?.get(entryId);
  }

  /// Dispose
  @override
  void dispose() {
    _journalBox?.close();
    super.dispose();
  }
}

/// Hive adapter for JournalEntry
class JournalEntryAdapter extends TypeAdapter<JournalEntry> {
  @override
  final int typeId = 20;

  @override
  JournalEntry read(BinaryReader reader) {
    return JournalEntry(
      id: reader.readString(),
      userId: reader.readString(),
      title: reader.readString(),
      content: reader.readString(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
      tags: (reader.readList()).cast<String>(),
      mood: reader.readString(),
      isPinned: reader.readBool(),
      isSynced: reader.readBool(),
      subject: reader.readString(),
      wordCount: reader.readInt(),
    );
  }

  @override
  void write(BinaryWriter writer, JournalEntry obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.userId);
    writer.writeString(obj.title);
    writer.writeString(obj.content);
    writer.writeInt(obj.createdAt.millisecondsSinceEpoch);
    writer.writeInt(obj.updatedAt.millisecondsSinceEpoch);
    writer.writeList(obj.tags);
    writer.writeString(obj.mood);
    writer.writeBool(obj.isPinned);
    writer.writeBool(obj.isSynced);
    writer.writeString(obj.subject ?? '');
    writer.writeInt(obj.wordCount);
  }
}
