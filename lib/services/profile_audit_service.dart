import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';

/// Profile edit type enum
enum ProfileEditType {
  username,
  avatar,
  bio,
  email,
  displayName,
  privacySettings,
  socialLinks,
  other,
}

/// Profile edit history entry
class ProfileEditHistory {
  final String id;
  final String userId;
  final ProfileEditType editType;
  final String fieldName;
  final dynamic oldValue;
  final dynamic newValue;
  final DateTime editedAt;
  final String? ipAddress;
  final String? userAgent;
  final bool isReviewed;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final String? reviewNotes;

  ProfileEditHistory({
    required this.id,
    required this.userId,
    required this.editType,
    required this.fieldName,
    this.oldValue,
    required this.newValue,
    required this.editedAt,
    this.ipAddress,
    this.userAgent,
    this.isReviewed = false,
    this.reviewedBy,
    this.reviewedAt,
    this.reviewNotes,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'editType': editType.name,
      'fieldName': fieldName,
      'oldValue': oldValue,
      'newValue': newValue,
      'editedAt': Timestamp.fromDate(editedAt),
      'ipAddress': ipAddress,
      'userAgent': userAgent,
      'isReviewed': isReviewed,
      'reviewedBy': reviewedBy,
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'reviewNotes': reviewNotes,
    };
  }

  factory ProfileEditHistory.fromFirestore(
      String id, Map<String, dynamic> data) {
    return ProfileEditHistory(
      id: id,
      userId: data['userId'] as String,
      editType: ProfileEditType.values.firstWhere(
        (e) => e.name == data['editType'],
        orElse: () => ProfileEditType.other,
      ),
      fieldName: data['fieldName'] as String,
      oldValue: data['oldValue'],
      newValue: data['newValue'],
      editedAt: (data['editedAt'] as Timestamp).toDate(),
      ipAddress: data['ipAddress'] as String?,
      userAgent: data['userAgent'] as String?,
      isReviewed: data['isReviewed'] as bool? ?? false,
      reviewedBy: data['reviewedBy'] as String?,
      reviewedAt: data['reviewedAt'] != null
          ? (data['reviewedAt'] as Timestamp).toDate()
          : null,
      reviewNotes: data['reviewNotes'] as String?,
    );
  }
}

/// Service for managing profile audit trail and edit history
class ProfileAuditService implements Disposable {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collections
  CollectionReference get _profileHistoryCollection =>
      _firestore.collection('profile_edit_history');
  CollectionReference get _usersCollection => _firestore.collection('users');

  // Profanity filter - common inappropriate words
  final Set<String> _profanityList = {
    'badword1', 'badword2', 'profanity1', 'profanity2',
    // Add actual profanity words here - keeping generic for demonstration
    'spam', 'scam', 'hack', 'cheat', 'abuse',
  };

  ProfileAuditService();

  /// Validate username format and appropriateness
  bool isValidUsername(String username) {
    final sanitized = username.trim().toLowerCase();

    // Length check
    if (sanitized.length < 3 || sanitized.length > 20) {
      return false;
    }

    // Alphanumeric with underscores only
    final validPattern = RegExp(r'^[a-z0-9_]+$');
    if (!validPattern.hasMatch(sanitized)) {
      return false;
    }

    // Check for profanity
    for (final word in _profanityList) {
      if (sanitized.contains(word)) {
        return false;
      }
    }

    return true;
  }

  /// Check if username is unique
  Future<bool> isUsernameUnique(String username, String currentUserId) async {
    try {
      final sanitized = username.trim().toLowerCase();

      final existing = await _usersCollection
          .where('username', isEqualTo: sanitized)
          .limit(1)
          .get();

      // Username is unique if no documents found, or found document is current user
      return existing.docs.isEmpty || existing.docs.first.id == currentUserId;
    } catch (e) {
      debugPrint('Error checking username uniqueness: $e');
      return false;
    }
  }

  /// Record profile edit in history
  Future<void> recordProfileEdit({
    required String userId,
    required ProfileEditType editType,
    required String fieldName,
    required dynamic oldValue,
    required dynamic newValue,
    String? ipAddress,
    String? userAgent,
  }) async {
    try {
      final history = ProfileEditHistory(
        id: '', // Will be set by Firestore
        userId: userId,
        editType: editType,
        fieldName: fieldName,
        oldValue: oldValue,
        newValue: newValue,
        editedAt: DateTime.now(),
        ipAddress: ipAddress,
        userAgent: userAgent,
      );

      await _profileHistoryCollection.add(history.toFirestore());
      debugPrint(
          'ProfileAuditService: Recorded edit for user $userId: $fieldName');
    } catch (e) {
      debugPrint('Error recording profile edit: $e');
      rethrow;
    }
  }

  /// Update user profile with validation and audit trail
  Future<void> updateUserProfile({
    required String userId,
    String? username,
    String? avatarUrl,
    String? bio,
    String? displayName,
    Map<String, dynamic>? privacySettings,
    Map<String, String>? socialLinks,
    String? ipAddress,
    String? userAgent,
  }) async {
    try {
      // Get current profile
      final userDoc = await _usersCollection.doc(userId).get();
      if (!userDoc.exists) {
        throw Exception('User not found');
      }

      final currentData = userDoc.data() as Map<String, dynamic>;
      final updates = <String, dynamic>{};

      // Username update with validation
      if (username != null) {
        final sanitizedUsername = username.trim();

        // Validate format
        if (!isValidUsername(sanitizedUsername)) {
          throw Exception(
            'Invalid username. Must be 3-20 characters, alphanumeric with underscores only, and appropriate content.',
          );
        }

        // Check uniqueness
        final isUnique = await isUsernameUnique(sanitizedUsername, userId);
        if (!isUnique) {
          throw Exception('Username already taken');
        }

        final oldUsername = currentData['username'];
        if (oldUsername != sanitizedUsername) {
          updates['username'] = sanitizedUsername;

          // Record history
          await recordProfileEdit(
            userId: userId,
            editType: ProfileEditType.username,
            fieldName: 'username',
            oldValue: oldUsername,
            newValue: sanitizedUsername,
            ipAddress: ipAddress,
            userAgent: userAgent,
          );
        }
      }

      // Avatar update
      if (avatarUrl != null) {
        final oldAvatar = currentData['avatarUrl'];
        if (oldAvatar != avatarUrl) {
          updates['avatarUrl'] = avatarUrl;

          await recordProfileEdit(
            userId: userId,
            editType: ProfileEditType.avatar,
            fieldName: 'avatarUrl',
            oldValue: oldAvatar,
            newValue: avatarUrl,
            ipAddress: ipAddress,
            userAgent: userAgent,
          );
        }
      }

      // Bio update with profanity check
      if (bio != null) {
        final sanitizedBio = bio.trim();

        // Check for profanity in bio
        final bioLower = sanitizedBio.toLowerCase();
        for (final word in _profanityList) {
          if (bioLower.contains(word)) {
            throw Exception('Bio contains inappropriate content');
          }
        }

        if (sanitizedBio.length > 500) {
          throw Exception('Bio must be less than 500 characters');
        }

        final oldBio = currentData['bio'];
        if (oldBio != sanitizedBio) {
          updates['bio'] = sanitizedBio;

          await recordProfileEdit(
            userId: userId,
            editType: ProfileEditType.bio,
            fieldName: 'bio',
            oldValue: oldBio,
            newValue: sanitizedBio,
            ipAddress: ipAddress,
            userAgent: userAgent,
          );
        }
      }

      // Display name update
      if (displayName != null) {
        final sanitizedName = displayName.trim();

        if (sanitizedName.length > 50) {
          throw Exception('Display name must be less than 50 characters');
        }

        final oldName = currentData['displayName'];
        if (oldName != sanitizedName) {
          updates['displayName'] = sanitizedName;

          await recordProfileEdit(
            userId: userId,
            editType: ProfileEditType.displayName,
            fieldName: 'displayName',
            oldValue: oldName,
            newValue: sanitizedName,
            ipAddress: ipAddress,
            userAgent: userAgent,
          );
        }
      }

      // Privacy settings update
      if (privacySettings != null) {
        final oldSettings = currentData['privacySettings'];
        updates['privacySettings'] = privacySettings;

        await recordProfileEdit(
          userId: userId,
          editType: ProfileEditType.privacySettings,
          fieldName: 'privacySettings',
          oldValue: oldSettings,
          newValue: privacySettings,
          ipAddress: ipAddress,
          userAgent: userAgent,
        );
      }

      // Social links update
      if (socialLinks != null) {
        final oldLinks = currentData['socialLinks'];
        updates['socialLinks'] = socialLinks;

        await recordProfileEdit(
          userId: userId,
          editType: ProfileEditType.socialLinks,
          fieldName: 'socialLinks',
          oldValue: oldLinks,
          newValue: socialLinks,
          ipAddress: ipAddress,
          userAgent: userAgent,
        );
      }

      // Apply updates
      if (updates.isNotEmpty) {
        updates['updatedAt'] = FieldValue.serverTimestamp();
        await _usersCollection.doc(userId).update(updates);
        debugPrint('ProfileAuditService: Updated profile for user $userId');
      }
    } catch (e) {
      debugPrint('Error updating user profile: $e');
      rethrow;
    }
  }

  /// Get profile edit history for a user
  Stream<List<ProfileEditHistory>> getProfileEditHistory(String userId) {
    return _profileHistoryCollection
        .where('userId', isEqualTo: userId)
        .orderBy('editedAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return ProfileEditHistory.fromFirestore(
          doc.id,
          doc.data() as Map<String, dynamic>,
        );
      }).toList();
    });
  }

  /// Get recent suspicious edits for admin review
  Stream<List<ProfileEditHistory>> getSuspiciousEdits() {
    // Get edits from last 7 days that haven't been reviewed
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));

    return _profileHistoryCollection
        .where('isReviewed', isEqualTo: false)
        .where('editedAt', isGreaterThan: Timestamp.fromDate(sevenDaysAgo))
        .orderBy('editedAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return ProfileEditHistory.fromFirestore(
          doc.id,
          doc.data() as Map<String, dynamic>,
        );
      }).toList();
    });
  }

  /// Admin: Review a profile edit
  Future<void> reviewProfileEdit({
    required String editId,
    required String adminId,
    required String notes,
  }) async {
    try {
      await _profileHistoryCollection.doc(editId).update({
        'isReviewed': true,
        'reviewedBy': adminId,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewNotes': notes,
      });
      debugPrint('ProfileAuditService: Reviewed edit $editId');
    } catch (e) {
      debugPrint('Error reviewing profile edit: $e');
      rethrow;
    }
  }

  /// Get edit count for a user in the last N days
  Future<int> getEditCountInLastDays(String userId, int days) async {
    try {
      final startDate = DateTime.now().subtract(Duration(days: days));

      final snapshot = await _profileHistoryCollection
          .where('userId', isEqualTo: userId)
          .where('editedAt', isGreaterThan: Timestamp.fromDate(startDate))
          .get();

      return snapshot.docs.length;
    } catch (e) {
      debugPrint('Error getting edit count: $e');
      return 0;
    }
  }

  /// Get all username changes for a user
  Future<List<Map<String, dynamic>>> getUsernameHistory(String userId) async {
    try {
      final snapshot = await _profileHistoryCollection
          .where('userId', isEqualTo: userId)
          .where('editType', isEqualTo: ProfileEditType.username.name)
          .orderBy('editedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'oldValue': data['oldValue'],
          'newValue': data['newValue'],
          'editedAt': (data['editedAt'] as Timestamp).toDate(),
        };
      }).toList();
    } catch (e) {
      debugPrint('Error getting username history: $e');
      return [];
    }
  }

  @override
  void dispose() {
    // Cleanup if needed
  }
}
