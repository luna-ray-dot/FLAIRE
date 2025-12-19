import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Profile theme model for customizing user profile appearance
class ProfileTheme {
  final String id;
  final String name;
  final String description;
  final Color primaryColor;
  final Color secondaryColor;
  final Color backgroundColor;
  final Color accentColor;
  final Gradient? backgroundGradient;
  final bool isDark;
  final bool isCustom;
  final String? createdBy; // userId if custom theme
  final DateTime? createdAt;

  ProfileTheme({
    required this.id,
    required this.name,
    required this.description,
    required this.primaryColor,
    required this.secondaryColor,
    required this.backgroundColor,
    required this.accentColor,
    this.backgroundGradient,
    required this.isDark,
    this.isCustom = false,
    this.createdBy,
    this.createdAt,
  });

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'primaryColor': primaryColor.value,
      'secondaryColor': secondaryColor.value,
      'backgroundColor': backgroundColor.value,
      'accentColor': accentColor.value,
      'isDark': isDark,
      'isCustom': isCustom,
      'createdBy': createdBy,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      // Store gradient colors if present
      'gradientColors': backgroundGradient != null
          ? (backgroundGradient as LinearGradient)
              .colors
              .map((c) => c.value)
              .toList()
          : null,
      'gradientBegin': backgroundGradient != null
          ? _gradientAlignmentToString(
              (backgroundGradient as LinearGradient).begin as Alignment)
          : null,
      'gradientEnd': backgroundGradient != null
          ? _gradientAlignmentToString(
              (backgroundGradient as LinearGradient).end as Alignment)
          : null,
    };
  }

  /// Create from Firestore document
  factory ProfileTheme.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Parse gradient if exists
    Gradient? gradient;
    if (data['gradientColors'] != null) {
      final colors =
          (data['gradientColors'] as List).map((c) => Color(c as int)).toList();
      final begin =
          _stringToGradientAlignment(data['gradientBegin'] as String?);
      final end = _stringToGradientAlignment(data['gradientEnd'] as String?);

      gradient = LinearGradient(
        colors: colors,
        begin: begin,
        end: end,
      );
    }

    return ProfileTheme(
      id: doc.id,
      name: data['name'] ?? 'Unnamed',
      description: data['description'] ?? '',
      primaryColor: Color(data['primaryColor'] as int),
      secondaryColor: Color(data['secondaryColor'] as int),
      backgroundColor: Color(data['backgroundColor'] as int),
      accentColor: Color(data['accentColor'] as int),
      backgroundGradient: gradient,
      isDark: data['isDark'] ?? false,
      isCustom: data['isCustom'] ?? false,
      createdBy: data['createdBy'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  /// Helper: Convert Alignment to string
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

  /// Helper: Convert string to Alignment
  static Alignment _stringToGradientAlignment(String? str) {
    switch (str) {
      case 'topLeft':
        return Alignment.topLeft;
      case 'topCenter':
        return Alignment.topCenter;
      case 'topRight':
        return Alignment.topRight;
      case 'centerLeft':
        return Alignment.centerLeft;
      case 'center':
        return Alignment.center;
      case 'centerRight':
        return Alignment.centerRight;
      case 'bottomLeft':
        return Alignment.bottomLeft;
      case 'bottomCenter':
        return Alignment.bottomCenter;
      case 'bottomRight':
        return Alignment.bottomRight;
      default:
        return Alignment.topLeft;
    }
  }

  /// Predefined themes
  static List<ProfileTheme> get predefinedThemes => [
        // Dark Theme (Default)
        ProfileTheme(
          id: 'dark',
          name: 'Dark',
          description: 'Classic dark theme',
          primaryColor: const Color(0xFF6366F1), // Indigo
          secondaryColor: const Color(0xFF8B5CF6), // Purple
          backgroundColor: const Color(0xFF000000),
          accentColor: const Color(0xFF10B981), // Green
          isDark: true,
        ),

        // Light Theme
        ProfileTheme(
          id: 'light',
          name: 'Light',
          description: 'Clean light theme',
          primaryColor: const Color(0xFF6366F1),
          secondaryColor: const Color(0xFF8B5CF6),
          backgroundColor: const Color(0xFFFFFFFF),
          accentColor: const Color(0xFF10B981),
          isDark: false,
        ),

        // Ocean Theme
        ProfileTheme(
          id: 'ocean',
          name: 'Ocean',
          description: 'Deep blue ocean vibes',
          primaryColor: const Color(0xFF0EA5E9), // Sky blue
          secondaryColor: const Color(0xFF06B6D4), // Cyan
          backgroundColor: const Color(0xFF0C4A6E),
          accentColor: const Color(0xFF22D3EE),
          backgroundGradient: const LinearGradient(
            colors: [Color(0xFF0C4A6E), Color(0xFF082F49)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          isDark: true,
        ),

        // Sunset Theme
        ProfileTheme(
          id: 'sunset',
          name: 'Sunset',
          description: 'Warm sunset colors',
          primaryColor: const Color(0xFFF59E0B), // Amber
          secondaryColor: const Color(0xFFEF4444), // Red
          backgroundColor: const Color(0xFF7C2D12),
          accentColor: const Color(0xFFFBBF24),
          backgroundGradient: const LinearGradient(
            colors: [Color(0xFF7C2D12), Color(0xFF991B1B)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          isDark: true,
        ),

        // Forest Theme
        ProfileTheme(
          id: 'forest',
          name: 'Forest',
          description: 'Natural green tones',
          primaryColor: const Color(0xFF10B981), // Emerald
          secondaryColor: const Color(0xFF14B8A6), // Teal
          backgroundColor: const Color(0xFF064E3B),
          accentColor: const Color(0xFF34D399),
          backgroundGradient: const LinearGradient(
            colors: [Color(0xFF064E3B), Color(0xFF065F46)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          isDark: true,
        ),

        // Purple Dream Theme
        ProfileTheme(
          id: 'purple_dream',
          name: 'Purple Dream',
          description: 'Royal purple elegance',
          primaryColor: const Color(0xFF8B5CF6), // Purple
          secondaryColor: const Color(0xFFA855F7), // Fuchsia
          backgroundColor: const Color(0xFF581C87),
          accentColor: const Color(0xFFC084FC),
          backgroundGradient: const LinearGradient(
            colors: [Color(0xFF581C87), Color(0xFF7C3AED)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          isDark: true,
        ),

        // Midnight Theme
        ProfileTheme(
          id: 'midnight',
          name: 'Midnight',
          description: 'Deep dark midnight',
          primaryColor: const Color(0xFF3B82F6), // Blue
          secondaryColor: const Color(0xFF6366F1), // Indigo
          backgroundColor: const Color(0xFF0F172A),
          accentColor: const Color(0xFF60A5FA),
          backgroundGradient: const LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          isDark: true,
        ),

        // Cherry Blossom Theme
        ProfileTheme(
          id: 'cherry_blossom',
          name: 'Cherry Blossom',
          description: 'Soft pink and white',
          primaryColor: const Color(0xFFEC4899), // Pink
          secondaryColor: const Color(0xFFF472B6), // Light pink
          backgroundColor: const Color(0xFF831843),
          accentColor: const Color(0xFFFCE7F3),
          backgroundGradient: const LinearGradient(
            colors: [Color(0xFF831843), Color(0xFF9F1239)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          isDark: true,
        ),

        // Arctic Theme
        ProfileTheme(
          id: 'arctic',
          name: 'Arctic',
          description: 'Cool icy blue',
          primaryColor: const Color(0xFF06B6D4), // Cyan
          secondaryColor: const Color(0xFF0EA5E9), // Sky
          backgroundColor: const Color(0xFF164E63),
          accentColor: const Color(0xFF67E8F9),
          backgroundGradient: const LinearGradient(
            colors: [Color(0xFF164E63), Color(0xFF0C4A6E)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          isDark: true,
        ),

        // Lava Theme
        ProfileTheme(
          id: 'lava',
          name: 'Lava',
          description: 'Hot red and orange',
          primaryColor: const Color(0xFFEF4444), // Red
          secondaryColor: const Color(0xFFF97316), // Orange
          backgroundColor: const Color(0xFF7F1D1D),
          accentColor: const Color(0xFFFCA5A5),
          backgroundGradient: const LinearGradient(
            colors: [Color(0xFF7F1D1D), Color(0xFF991B1B)],
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
          ),
          isDark: true,
        ),
      ];

  /// Copy with method for customization
  ProfileTheme copyWith({
    String? id,
    String? name,
    String? description,
    Color? primaryColor,
    Color? secondaryColor,
    Color? backgroundColor,
    Color? accentColor,
    Gradient? backgroundGradient,
    bool? isDark,
    bool? isCustom,
    String? createdBy,
    DateTime? createdAt,
  }) {
    return ProfileTheme(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      accentColor: accentColor ?? this.accentColor,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      isDark: isDark ?? this.isDark,
      isCustom: isCustom ?? this.isCustom,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
