import 'package:cloud_firestore/cloud_firestore.dart';

class Achievement {

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.difficulty,
    required this.targetValue,
    required this.icon,
    required this.xpReward,
    required this.isEarned,
    this.earnedAt,
    required this.progress,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Achievement.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Achievement(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? 'general',
      difficulty: data['difficulty'] ?? 1,
      targetValue: data['targetValue'] ?? 1,
      icon: data['icon'] ?? 'star',
      xpReward: data['xpReward'] ?? 10,
      isEarned: data['isEarned'] ?? false,
      earnedAt: data['earnedAt'] != null 
          ? (data['earnedAt'] as Timestamp).toDate()
          : null,
      progress: data['progress'] ?? 0,
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null 
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  /// Create from Map
  factory Achievement.fromMap(Map<String, dynamic> data) {
    return Achievement(
      id: data['id'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? 'general',
      difficulty: data['difficulty'] ?? 1,
      targetValue: data['targetValue'] ?? 1,
      icon: data['icon'] ?? 'star',
      xpReward: data['xpReward'] ?? 10,
      isEarned: data['isEarned'] ?? false,
      earnedAt: data['earnedAt'] is Timestamp
          ? (data['earnedAt'] as Timestamp).toDate()
          : data['earnedAt'] is String
              ? DateTime.parse(data['earnedAt'])
              : null,
      progress: data['progress'] ?? 0,
      createdAt: data['createdAt'] is Timestamp 
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is String
              ? DateTime.parse(data['createdAt'])
              : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : data['updatedAt'] is String
              ? DateTime.parse(data['updatedAt'])
              : DateTime.now(),
    );
  }
  final String id;
  final String title;
  final String description;
  final String category;
  final int difficulty; // 1-5 scale
  final int targetValue;
  final String icon;
  final int xpReward;
  final bool isEarned;
  final DateTime? earnedAt;
  final int progress;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Getters for UI compatibility
  int get currentValue => progress;
  String get unit => 'points';
  bool get isUnlocked => isEarned;
  String get rarity => difficulty <= 2 ? 'common' : difficulty <= 4 ? 'rare' : 'legendary';
  String get type => category;
  DateTime? get unlockedAt => earnedAt;
  int get target => targetValue;

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'difficulty': difficulty,
      'targetValue': targetValue,
      'icon': icon,
      'xpReward': xpReward,
      'isEarned': isEarned,
      'earnedAt': earnedAt != null ? Timestamp.fromDate(earnedAt!) : null,
      'progress': progress,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Achievement copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    int? difficulty,
    int? targetValue,
    String? icon,
    int? xpReward,
    bool? isEarned,
    DateTime? earnedAt,
    int? progress,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Achievement(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      difficulty: difficulty ?? this.difficulty,
      targetValue: targetValue ?? this.targetValue,
      icon: icon ?? this.icon,
      xpReward: xpReward ?? this.xpReward,
      isEarned: isEarned ?? this.isEarned,
      earnedAt: earnedAt ?? this.earnedAt,
      progress: progress ?? this.progress,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Get progress percentage
  double get progressPercentage {
    if (targetValue == 0) return 0.0;
    return (progress / targetValue * 100).clamp(0.0, 100.0);
  }

  // Get difficulty color
  String get difficultyColor {
    switch (difficulty) {
      case 1:
        return 'green';
      case 2:
        return 'blue';
      case 3:
        return 'orange';
      case 4:
        return 'red';
      case 5:
        return 'purple';
      default:
        return 'grey';
    }
  }

  // Get difficulty name
  String get difficultyName {
    switch (difficulty) {
      case 1:
        return 'Easy';
      case 2:
        return 'Medium';
      case 3:
        return 'Hard';
      case 4:
        return 'Expert';
      case 5:
        return 'Master';
      default:
        return 'Unknown';
    }
  }

  // Check if achievement is close to completion
  bool get isCloseToCompletion {
    return progressPercentage >= 80.0 && !isEarned;
  }

  // Check if achievement is newly earned
  bool get isNewlyEarned {
    if (!isEarned || earnedAt == null) return false;
    final daysSinceEarned = DateTime.now().difference(earnedAt!).inDays;
    return daysSinceEarned <= 7; // Consider "new" for 7 days
  }

  @override
  String toString() {
    return 'Achievement(id: $id, title: $title, category: $category, difficulty: $difficulty, progress: $progress/$targetValue)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Achievement && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
