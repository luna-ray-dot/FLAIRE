import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../../models/marketplace/marketplace_note.dart';
import '../../models/marketplace/lp_transaction.dart';
import '../../utils/logger.dart';
import '../../utils/haptics_service.dart';
import 'lp_economy_service.dart';
import 'safety_service.dart';

/// Marketplace Service
/// Handles note publishing, unlocking, ratings, and searches
class MarketplaceService {
  factory MarketplaceService() => _instance;
  MarketplaceService._internal();
  static final MarketplaceService _instance = MarketplaceService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final HapticsService _haptics = HapticsService();
  final LPEconomyService _lpService = LPEconomyService();
  final SafetyService _safetyService = SafetyService();

  /// Get creator name from user ID
  Future<String> _getCreatorName(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        return data?['displayName'] as String? ??
            data?['name'] as String? ??
            data?['email']?.toString().split('@').first ??
            'User';
      }
      return 'User';
    } catch (e) {
      Logger.warning('Error getting creator name: $e');
      return 'User';
    }
  }

  /// Extract page count from PDF file
  Future<int> _extractPdfPageCount(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final pdfString = String.fromCharCodes(bytes);

      // Method 1: Count /Page objects
      final pagePattern = RegExp(r'/Type\s*/Page[^s]');
      final pageMatches = pagePattern.allMatches(pdfString);
      if (pageMatches.isNotEmpty) {
        return pageMatches.length;
      }

      // Method 2: Look for /Count in Pages object
      final countPattern = RegExp(r'/Count\s+(\d+)');
      final countMatch = countPattern.firstMatch(pdfString);
      if (countMatch != null) {
        return int.tryParse(countMatch.group(1) ?? '1') ?? 1;
      }

      // Method 3: Count "endobj" markers as rough estimate
      final endobjCount = RegExp(r'endobj').allMatches(pdfString).length;
      if (endobjCount > 0) {
        // Rough heuristic: typically 3-5 objects per page
        return (endobjCount / 4).ceil().clamp(1, 1000);
      }

      // Default fallback
      return 1;
    } catch (e) {
      Logger.warning('Error extracting PDF page count: $e');
      return 1; // Safe default
    }
  }

  /// Publish note to marketplace
  Future<MarketplaceNote> publishNote({
    required String creatorId,
    required String title,
    required String description,
    required String subject,
    required String level,
    required File file,
    required int priceLp,
    List<String>? tags,
  }) async {
    try {
      Logger.info('Publishing note: $title by $creatorId');

      // Upload file to Firebase Storage
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
      final storageRef =
          _storage.ref().child('marketplace_notes/$creatorId/$fileName');
      final uploadTask = await storageRef.putFile(file);
      final fileUrl = await uploadTask.ref.getDownloadURL();
      final fileSizeBytes = await file.length();

      // Get creator name from Firestore
      final creatorName = await _getCreatorName(creatorId);

      // Extract PDF page count
      final pageCount = await _extractPdfPageCount(file);

      // Calculate quality score using AI
      final qualityMetrics = await _safetyService.calculateQualityScore(
        title: title,
        description: description,
        fileContent: await file.readAsString().catchError((_) => ''),
      );

      // Check for safety issues
      final safetyCheck = await _safetyService.checkContentSafety(
        title: title,
        description: description,
      );

      // Check for plagiarism
      final plagiarismCheck = await _safetyService.checkPlagiarism(
        title: title,
        description: description,
        noteId: '', // Empty for new note
      );

      // Determine status based on safety and plagiarism
      MarketplaceNoteStatus noteStatus;
      if (plagiarismCheck['isPlagiarized'] == true) {
        noteStatus =
            MarketplaceNoteStatus.removed; // Auto-reject plagiarized content
      } else if (!safetyCheck['isSafe'] ||
          plagiarismCheck['isSuspicious'] == true) {
        noteStatus = MarketplaceNoteStatus.pending; // Needs manual review
      } else {
        noteStatus = MarketplaceNoteStatus.published; // Good to go
      }

      // Create marketplace note
      final note = MarketplaceNote(
        id: '',
        creatorId: creatorId,
        creatorName: creatorName, // Retrieved from Firestore
        title: title,
        description: description,
        subject: subject,
        tags: tags ?? [],
        fileUrl: fileUrl,
        fileSize: fileSizeBytes,
        pageCount: pageCount, // Extracted from PDF
        priceLP: priceLp,
        suggestedPriceLP: priceLp,
        qualityScore: qualityMetrics['overallScore'] ?? 0.5,
        status: noteStatus,
        aiAnalysis: {
          ...qualityMetrics,
          'plagiarismScore': plagiarismCheck['similarity'] ?? 0.0,
          'safetyCategories': safetyCheck['categories'] ?? {},
        },
        plagiarismScore: plagiarismCheck['similarity'] ?? 0.0,
        publishedAt: DateTime.now(),
      );

      // Save to Firestore
      final docRef = await _firestore
          .collection('marketplace_notes')
          .add(note.toFirestore());
      final savedNote = note.copyWith(id: docRef.id);

      // Update with embedding for future plagiarism checks
      final updateData = {'id': docRef.id};
      if (plagiarismCheck['embedding'] != null) {
        updateData['embedding'] = plagiarismCheck['embedding'];
      }
      await docRef.update(updateData);

      // Award LP for publishing
      await _lpService.awardLP(
        userId: creatorId,
        amount: LPEconomyService.earningRates['note_published']!,
        type: LPTransactionType.notePublished,
        source: 'Published: $title',
        relatedItemId: docRef.id,
      );

      // Haptic feedback
      _haptics.success();

      Logger.info('Note published successfully: ${docRef.id}');
      return savedNote;
    } catch (e) {
      Logger.error('Error publishing note: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Unlock note (purchase with LP)
  Future<void> unlockNote({
    required String buyerId,
    required String noteId,
  }) async {
    try {
      Logger.info('User $buyerId unlocking note $noteId');

      // Get note details
      final noteDoc =
          await _firestore.collection('marketplace_notes').doc(noteId).get();
      if (!noteDoc.exists) {
        throw Exception('Note not found');
      }

      final note = MarketplaceNote.fromFirestore(noteDoc);

      // Check if already unlocked
      final existingUnlock = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: buyerId)
          .where('noteId', isEqualTo: noteId)
          .limit(1)
          .get();

      if (existingUnlock.docs.isNotEmpty) {
        throw Exception('Note already unlocked');
      }

      // Check if buying own note
      if (note.creatorId == buyerId) {
        throw Exception('Cannot purchase your own note');
      }

      // Process payment atomically
      await _firestore.runTransaction((txn) async {
        // Deduct LP from buyer
        await _lpService.spendLP(
          userId: buyerId,
          amount: note.priceLP,
          type: LPTransactionType.notePurchased,
          source: 'Unlocked: ${note.title}',
          relatedItemId: noteId,
          metadata: {
            'noteTitle': note.title,
            'creatorId': note.creatorId,
          },
        );

        // Calculate creator earnings (70%)
        int creatorEarnings = (note.priceLP * 0.70).round();

        // Award LP to creator (70%)
        await _lpService.awardLP(
          userId: note.creatorId,
          amount: creatorEarnings,
          type: LPTransactionType.noteSold,
          source: 'Note sold: ${note.title}',
          relatedItemId: noteId,
          metadata: {
            'noteTitle': note.title,
            'buyerId': buyerId,
            'totalPrice': note.priceLP,
          },
          showNotification: true,
        );

        // Platform fee (30%) - tracked but not added to any user
        // This would go to app operations/maintenance

        // Create unlock record
        final unlockData = {
          'userId': buyerId,
          'noteId': noteId,
          'creatorId': note.creatorId,
          'pricePaid': note.priceLP,
          'unlockedAt': FieldValue.serverTimestamp(),
        };
        txn.set(_firestore.collection('marketplace_unlocks').doc(), unlockData);

        // Update note stats
        txn.update(_firestore.collection('marketplace_notes').doc(noteId), {
          'unlockCount': FieldValue.increment(1),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      });

      // Haptic feedback
      _haptics.heavyImpact();

      Logger.info('Note unlocked successfully');
    } catch (e) {
      Logger.error('Error unlocking note: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Search marketplace notes
  Future<List<MarketplaceNote>> searchNotes({
    String? query,
    String? subject,
    String? level,
    int? maxPrice,
    double? minQuality,
    int limit = 20,
  }) async {
    try {
      Query notesQuery = _firestore.collection('marketplace_notes').where(
          'status',
          isEqualTo:
              MarketplaceNoteStatus.published.toString().split('.').last);

      if (subject != null) {
        notesQuery = notesQuery.where('subject', isEqualTo: subject);
      }

      if (level != null) {
        notesQuery = notesQuery.where('level', isEqualTo: level);
      }

      if (maxPrice != null) {
        notesQuery = notesQuery.where('priceLp', isLessThanOrEqualTo: maxPrice);
      }

      if (minQuality != null) {
        notesQuery = notesQuery.where('qualityScore',
            isGreaterThanOrEqualTo: minQuality);
      }

      notesQuery =
          notesQuery.orderBy('publishedAt', descending: true).limit(limit);

      final snapshot = await notesQuery.get();
      var notes = snapshot.docs
          .map((doc) => MarketplaceNote.fromFirestore(doc))
          .toList();

      // Client-side text search if query provided
      if (query != null && query.isNotEmpty) {
        final lowerQuery = query.toLowerCase();
        notes = notes.where((note) {
          return note.title.toLowerCase().contains(lowerQuery) ||
              note.description.toLowerCase().contains(lowerQuery) ||
              note.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
        }).toList();
      }

      return notes;
    } catch (e) {
      Logger.error('Error searching notes: $e');
      return [];
    }
  }

  /// Get user's unlocked notes
  Future<List<MarketplaceNote>> getUnlockedNotes(String userId) async {
    try {
      // Get unlock records
      final unlocks = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: userId)
          .orderBy('unlockedAt', descending: true)
          .get();

      if (unlocks.docs.isEmpty) return [];

      // Get note IDs
      final noteIds =
          unlocks.docs.map((doc) => doc['noteId'] as String).toList();

      // Fetch notes (Firestore 'in' query limit is 10, so batch if needed)
      final List<MarketplaceNote> notes = [];
      for (int i = 0; i < noteIds.length; i += 10) {
        final batch = noteIds.skip(i).take(10).toList();
        final noteDocs = await _firestore
            .collection('marketplace_notes')
            .where(FieldPath.documentId, whereIn: batch)
            .get();
        notes.addAll(
            noteDocs.docs.map((doc) => MarketplaceNote.fromFirestore(doc)));
      }

      return notes;
    } catch (e) {
      Logger.error('Error getting unlocked notes: $e');
      return [];
    }
  }

  /// Get user's published notes
  Future<List<MarketplaceNote>> getMyNotes(String creatorId) async {
    try {
      final snapshot = await _firestore
          .collection('marketplace_notes')
          .where('creatorId', isEqualTo: creatorId)
          .orderBy('publishedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => MarketplaceNote.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting my notes: $e');
      return [];
    }
  }

  /// Rate a note
  Future<void> rateNote({
    required String userId,
    required String noteId,
    required double rating, // 0.0 to 5.0
    String? review,
  }) async {
    try {
      if (rating < 0 || rating > 5) {
        throw Exception('Rating must be between 0 and 5');
      }

      // Check if already rated
      final existingRating = await _firestore
          .collection('marketplace_ratings')
          .where('userId', isEqualTo: userId)
          .where('noteId', isEqualTo: noteId)
          .limit(1)
          .get();

      if (existingRating.docs.isNotEmpty) {
        // Update existing rating
        await existingRating.docs.first.reference.update({
          'rating': rating,
          'review': review,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Create new rating
        await _firestore.collection('marketplace_ratings').add({
          'userId': userId,
          'noteId': noteId,
          'rating': rating,
          'review': review,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // Recalculate note's average rating
      await _recalculateNoteRating(noteId);

      // Haptic feedback
      _haptics.lightImpact();

      Logger.info('Note rated: $noteId - $rating stars');
    } catch (e) {
      Logger.error('Error rating note: $e');
      rethrow;
    }
  }

  /// Recalculate note's average rating
  Future<void> _recalculateNoteRating(String noteId) async {
    try {
      final ratings = await _firestore
          .collection('marketplace_ratings')
          .where('noteId', isEqualTo: noteId)
          .get();

      if (ratings.docs.isEmpty) return;

      double sum = 0;
      for (final doc in ratings.docs) {
        sum += (doc['rating'] as num).toDouble();
      }

      final averageRating = sum / ratings.docs.length;

      await _firestore.collection('marketplace_notes').doc(noteId).update({
        'averageRating': averageRating,
        'totalRatings': ratings.docs.length,
      });
    } catch (e) {
      Logger.error('Error recalculating rating: $e');
    }
  }

  /// Report note
  Future<void> reportNote({
    required String reporterId,
    required String noteId,
    required String reason,
    String? details,
  }) async {
    try {
      await _firestore.collection('marketplace_reports').add({
        'reporterId': reporterId,
        'noteId': noteId,
        'reason': reason,
        'details': details,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Flag note for review if multiple reports
      final reportCount = await _firestore
          .collection('marketplace_reports')
          .where('noteId', isEqualTo: noteId)
          .where('status', isEqualTo: 'pending')
          .count()
          .get();

      if ((reportCount.count ?? 0) >= 3) {
        await _firestore.collection('marketplace_notes').doc(noteId).update({
          'status': MarketplaceNoteStatus.pending.toString().split('.').last,
        });
      }

      // Haptic feedback
      _haptics.mediumImpact();

      Logger.info('Note reported: $noteId');
    } catch (e) {
      Logger.error('Error reporting note: $e');
      rethrow;
    }
  }

  /// Check if user has unlocked a note
  Future<bool> hasUnlockedNote(String userId, String noteId) async {
    try {
      final unlock = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: userId)
          .where('noteId', isEqualTo: noteId)
          .limit(1)
          .get();

      return unlock.docs.isNotEmpty;
    } catch (e) {
      Logger.error('Error checking unlock status: $e');
      return false;
    }
  }

  /// Get trending notes (most unlocked in last 7 days)
  Future<List<MarketplaceNote>> getTrendingNotes({int limit = 10}) async {
    try {
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));

      final snapshot = await _firestore
          .collection('marketplace_notes')
          .where('status',
              isEqualTo:
                  MarketplaceNoteStatus.published.toString().split('.').last)
          .where('publishedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .orderBy('unlockCount', descending: true)
          .orderBy('publishedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => MarketplaceNote.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting trending notes: $e');
      return [];
    }
  }

  /// Get creator earnings summary
  Future<Map<String, dynamic>> getCreatorEarnings(String creatorId) async {
    try {
      // Get all published notes
      final notes = await getMyNotes(creatorId);

      int totalEarnings = 0;
      int totalUnlocks = 0;
      int totalNotes = notes.length;
      int publishedNotes = 0;

      for (final note in notes) {
        if (note.status == MarketplaceNoteStatus.published) {
          publishedNotes++;
        }
        totalUnlocks += note.unlockCount;
        // Calculate earnings: creator gets 70% of price per unlock
        int creatorShare = (note.priceLP * 0.70).round();
        totalEarnings += creatorShare * note.unlockCount;
      }

      return {
        'totalEarnings': totalEarnings,
        'totalUnlocks': totalUnlocks,
        'totalNotes': totalNotes,
        'publishedNotes': publishedNotes,
        'averageEarningsPerNote':
            totalNotes > 0 ? totalEarnings / totalNotes : 0,
        'averageUnlocksPerNote': totalNotes > 0 ? totalUnlocks / totalNotes : 0,
      };
    } catch (e) {
      Logger.error('Error getting creator earnings: $e');
      return {};
    }
  }

  /// Get ratings for a specific note
  Future<List<NoteRating>> getNoteRatings(String noteId) async {
    try {
      Logger.info('Loading ratings for note: $noteId');

      final snapshot = await _firestore
          .collection('note_ratings')
          .where('noteId', isEqualTo: noteId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) => NoteRating.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error loading note ratings: $e');
      return [];
    }
  }
}
