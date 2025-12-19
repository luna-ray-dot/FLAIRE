import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/profile_theme.dart';
import '../utils/logger.dart';

/// Service for managing user profile themes
class ProfileThemeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get all available themes (predefined + custom)
  Future<List<ProfileTheme>> getAvailableThemes({String? userId}) async {
    try {
      final themes = List<ProfileTheme>.from(ProfileTheme.predefinedThemes);

      // Add custom themes if userId provided
      if (userId != null) {
        final customThemes = await getCustomThemes(userId);
        themes.addAll(customThemes);
      }

      return themes;
    } catch (e) {
      Logger.error('Error getting available themes: $e');
      return ProfileTheme.predefinedThemes;
    }
  }

  /// Get user's custom themes
  Future<List<ProfileTheme>> getCustomThemes(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('profile_themes')
          .where('createdBy', isEqualTo: userId)
          .where('isCustom', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => ProfileTheme.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting custom themes: $e');
      return [];
    }
  }

  /// Get user's current theme
  Future<ProfileTheme?> getUserTheme(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();

      if (!userDoc.exists) return null;

      final data = userDoc.data();
      final themeId = data?['profileThemeId'] as String?;

      if (themeId == null) {
        // Return default dark theme
        return ProfileTheme.predefinedThemes.first;
      }

      // Check if it's a predefined theme
      final predefinedTheme = ProfileTheme.predefinedThemes
          .where((t) => t.id == themeId)
          .firstOrNull;

      if (predefinedTheme != null) {
        return predefinedTheme;
      }

      // Check if it's a custom theme
      final themeDoc =
          await _firestore.collection('profile_themes').doc(themeId).get();

      if (themeDoc.exists) {
        return ProfileTheme.fromFirestore(themeDoc);
      }

      // Fallback to default
      return ProfileTheme.predefinedThemes.first;
    } catch (e) {
      Logger.error('Error getting user theme: $e');
      return ProfileTheme.predefinedThemes.first;
    }
  }

  /// Apply theme to user profile
  Future<void> applyTheme(String userId, String themeId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'profileThemeId': themeId,
        'themeAppliedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Theme $themeId applied to user $userId');
    } catch (e) {
      Logger.error('Error applying theme: $e');
      throw Exception('Failed to apply theme');
    }
  }

  /// Create custom theme
  Future<ProfileTheme> createCustomTheme({
    required String userId,
    required String name,
    required String description,
    required Color primaryColor,
    required Color secondaryColor,
    required Color backgroundColor,
    required Color accentColor,
    Gradient? backgroundGradient,
    required bool isDark,
  }) async {
    try {
      final theme = ProfileTheme(
        id: '', // Will be set by Firestore
        name: name,
        description: description,
        primaryColor: primaryColor,
        secondaryColor: secondaryColor,
        backgroundColor: backgroundColor,
        accentColor: accentColor,
        backgroundGradient: backgroundGradient,
        isDark: isDark,
        isCustom: true,
        createdBy: userId,
        createdAt: DateTime.now(),
      );

      final docRef = await _firestore
          .collection('profile_themes')
          .add(theme.toFirestore());

      Logger.info('Custom theme created: ${docRef.id}');

      return theme.copyWith(id: docRef.id);
    } catch (e) {
      Logger.error('Error creating custom theme: $e');
      throw Exception('Failed to create custom theme');
    }
  }

  /// Update custom theme
  Future<void> updateCustomTheme({
    required String themeId,
    required String userId,
    String? name,
    String? description,
    Color? primaryColor,
    Color? secondaryColor,
    Color? backgroundColor,
    Color? accentColor,
    Gradient? backgroundGradient,
    bool? isDark,
  }) async {
    try {
      // Verify ownership
      final themeDoc =
          await _firestore.collection('profile_themes').doc(themeId).get();

      if (!themeDoc.exists) {
        throw Exception('Theme not found');
      }

      final themeData = themeDoc.data()!;
      if (themeData['createdBy'] != userId) {
        throw Exception('Unauthorized: You can only edit your own themes');
      }

      // Build update map
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      if (primaryColor != null) updates['primaryColor'] = primaryColor.value;
      if (secondaryColor != null) {
        updates['secondaryColor'] = secondaryColor.value;
      }
      if (backgroundColor != null) {
        updates['backgroundColor'] = backgroundColor.value;
      }
      if (accentColor != null) updates['accentColor'] = accentColor.value;
      if (isDark != null) updates['isDark'] = isDark;

      if (backgroundGradient != null) {
        final gradient = backgroundGradient as LinearGradient;
        updates['gradientColors'] =
            gradient.colors.map((c) => c.value).toList();
        updates['gradientBegin'] =
            _gradientAlignmentToString(gradient.begin as Alignment);
        updates['gradientEnd'] =
            _gradientAlignmentToString(gradient.end as Alignment);
      }

      updates['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore
          .collection('profile_themes')
          .doc(themeId)
          .update(updates);

      Logger.info('Custom theme updated: $themeId');
    } catch (e) {
      Logger.error('Error updating custom theme: $e');
      throw Exception('Failed to update custom theme');
    }
  }

  /// Delete custom theme
  Future<void> deleteCustomTheme(String themeId, String userId) async {
    try {
      // Verify ownership
      final themeDoc =
          await _firestore.collection('profile_themes').doc(themeId).get();

      if (!themeDoc.exists) {
        throw Exception('Theme not found');
      }

      final themeData = themeDoc.data()!;
      if (themeData['createdBy'] != userId) {
        throw Exception('Unauthorized: You can only delete your own themes');
      }

      await _firestore.collection('profile_themes').doc(themeId).delete();

      Logger.info('Custom theme deleted: $themeId');
    } catch (e) {
      Logger.error('Error deleting custom theme: $e');
      throw Exception('Failed to delete custom theme');
    }
  }

  /// Check if theme is being used by user
  Future<bool> isThemeInUse(String themeId, String userId) async {
    try {
      final userTheme = await getUserTheme(userId);
      return userTheme?.id == themeId;
    } catch (e) {
      Logger.error('Error checking theme usage: $e');
      return false;
    }
  }

  /// Get theme statistics
  Future<Map<String, dynamic>> getThemeStats(String themeId) async {
    try {
      // Count users using this theme
      final usersSnapshot = await _firestore
          .collection('users')
          .where('profileThemeId', isEqualTo: themeId)
          .count()
          .get();

      return {
        'userCount': usersSnapshot.count ?? 0,
        'themeId': themeId,
      };
    } catch (e) {
      Logger.error('Error getting theme stats: $e');
      return {'userCount': 0, 'themeId': themeId};
    }
  }

  /// Stream user's current theme
  Stream<ProfileTheme?> watchUserTheme(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().asyncMap(
      (snapshot) async {
        if (!snapshot.exists) return null;

        final themeId = snapshot.data()?['profileThemeId'] as String?;
        if (themeId == null) return ProfileTheme.predefinedThemes.first;

        // Check predefined themes
        final predefinedTheme = ProfileTheme.predefinedThemes
            .where((t) => t.id == themeId)
            .firstOrNull;

        if (predefinedTheme != null) return predefinedTheme;

        // Get custom theme
        final themeDoc =
            await _firestore.collection('profile_themes').doc(themeId).get();

        if (themeDoc.exists) {
          return ProfileTheme.fromFirestore(themeDoc);
        }

        return ProfileTheme.predefinedThemes.first;
      },
    );
  }

  /// Helper: Convert Alignment to string for Firestore
  static String _gradientAlignmentToString(Alignment alignment) {
    if (alignment == Alignment.topLeft) return 'topLeft';
    if (alignment == Alignment.topCenter) return 'topCenter';
    if (alignment == Alignment.topRight) return 'topRight';
    if (alignment == Alignment.centerLeft) return 'centerLeft';
    if (alignment == Alignment.center) return 'center';
    if (alignment == Alignment.centerRight) return 'centerRight';
    if (alignment == Alignment.bottomLeft) return 'bottomLeft';
    if (alignment == Alignment.bottomCenter) return 'bottomCenter';
    if (alignment == Alignment.bottomRight) return 'bottomRight';
    return 'topLeft';
  }
}
