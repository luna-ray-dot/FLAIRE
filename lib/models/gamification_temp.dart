import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flaire/models/achievement.dart';

// DEPRECATION NOTICE
// Temporary gamification models superseded by `lib/models/gamification.dart`.
// Do not add new references; migrate existing code to canonical models.

/// Level up result
class LevelUpResult {
  LevelUpResult({
    required this.leveledUp,
    required this.oldLevel,
    required this.newLevel,
    required this.xpAwarded,
    required this.skillPointsAwarded,
    required this.achievements,
  });
  final bool leveledUp;
  final int oldLevel;
  final int newLevel;
  final int xpAwarded;
  final int skillPointsAwarded;
  final List<Achievement> achievements;
}

/// Guild result
class GuildResult {
  GuildResult({
    required this.success,
    required this.message,
    this.guildId,
  });
  final bool success;
  final String message;
  final String? guildId;
}

/// Challenge result
class ChallengeResult {
  ChallengeResult({
    required this.success,
    required this.message,
    this.xpReward = 0,
    this.coinReward = 0,
  });
  final bool success;
  final String message;
  final int xpReward;
  final int coinReward;
}

/// Purchase result
class PurchaseResult {
  PurchaseResult({
    required this.success,
    required this.message,
  });
  final bool success;
  final String message;
}

/// Daily challenge
class DailyChallenge {
  DailyChallenge({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.target,
    required this.progress,
    required this.completed,
    required this.xpReward,
    required this.coinReward,
    required this.createdAt,
    this.completedAt,
  });

  factory DailyChallenge.fromMap(Map<String, dynamic> map) {
    return DailyChallenge(
      id: map['id'] ?? '',
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      target: map['target'] ?? 0,
      progress: map['progress'] ?? 0,
      completed: map['completed'] ?? false,
      xpReward: map['xpReward'] ?? 0,
      coinReward: map['coinReward'] ?? 0,
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      completedAt: map['completedAt'] != null
          ? (map['completedAt'] as Timestamp).toDate()
          : null,
    );
  }
  final String id;
  final String type;
  final String title;
  final String description;
  final int target;
  final int progress;
  final bool completed;
  final int xpReward;
  final int coinReward;
  final DateTime createdAt;
  final DateTime? completedAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'description': description,
      'target': target,
      'progress': progress,
      'completed': completed,
      'xpReward': xpReward,
      'coinReward': coinReward,
      'createdAt': Timestamp.fromDate(createdAt),
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
    };
  }
}

/// Weekly challenge
class WeeklyChallenge {
  WeeklyChallenge({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.target,
    required this.progress,
    required this.completed,
    required this.xpReward,
    required this.coinReward,
    required this.startDate,
    required this.endDate,
    this.completedAt,
  });

  factory WeeklyChallenge.fromMap(Map<String, dynamic> map) {
    return WeeklyChallenge(
      id: map['id'] ?? '',
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      target: map['target'] ?? 0,
      progress: map['progress'] ?? 0,
      completed: map['completed'] ?? false,
      xpReward: map['xpReward'] ?? 0,
      coinReward: map['coinReward'] ?? 0,
      startDate: map['startDate'] != null
          ? (map['startDate'] as Timestamp).toDate()
          : DateTime.now(),
      endDate: map['endDate'] != null
          ? (map['endDate'] as Timestamp).toDate()
          : DateTime.now(),
      completedAt: map['completedAt'] != null
          ? (map['completedAt'] as Timestamp).toDate()
          : null,
    );
  }
  final String id;
  final String type;
  final String title;
  final String description;
  final int target;
  final int progress;
  final bool completed;
  final int xpReward;
  final int coinReward;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime? completedAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'description': description,
      'target': target,
      'progress': progress,
      'completed': completed,
      'xpReward': xpReward,
      'coinReward': coinReward,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
    };
  }
}

/// Seasonal event
class SeasonalEvent {
  SeasonalEvent({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.target,
    required this.startDate,
    required this.endDate,
    required this.rewards,
    required this.active,
  });

  factory SeasonalEvent.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SeasonalEvent(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      type: data['type'] ?? '',
      target: data['target'] ?? 0,
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      rewards: data['rewards'] ?? {},
      active: data['active'] ?? true,
    );
  }
  final String id;
  final String name;
  final String description;
  final String type;
  final int target;
  final DateTime startDate;
  final DateTime endDate;
  final Map<String, dynamic> rewards;
  final bool active;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type,
      'target': target,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'rewards': rewards,
      'active': active,
    };
  }
}

/// Store item
class StoreItem {
  StoreItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    required this.type,
    required this.properties,
    required this.active,
    this.imageUrl,
  });

  factory StoreItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StoreItem(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? '',
      price: data['price'] ?? 0,
      type: data['type'] ?? '',
      properties: data['properties'] ?? {},
      active: data['active'] ?? true,
      imageUrl: data['imageUrl'],
    );
  }
  final String id;
  final String name;
  final String description;
  final String category;
  final int price;
  final String type; // 'theme', 'avatar', 'boost', 'badge'
  final Map<String, dynamic> properties;
  final bool active;
  final String? imageUrl;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'type': type,
      'properties': properties,
      'active': active,
      'imageUrl': imageUrl,
    };
  }
}

/// Skill
class Skill {
  Skill({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.cost,
    required this.prerequisites,
    required this.effects,
    this.iconUrl,
  });

  factory Skill.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Skill(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? '',
      cost: data['cost'] ?? 0,
      prerequisites: List<String>.from(data['prerequisites'] ?? []),
      effects: data['effects'] ?? {},
      iconUrl: data['iconUrl'],
    );
  }
  final String id;
  final String name;
  final String description;
  final String category;
  final int cost;
  final List<String> prerequisites;
  final Map<String, dynamic> effects;
  final String? iconUrl;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'cost': cost,
      'prerequisites': prerequisites,
      'effects': effects,
      'iconUrl': iconUrl,
    };
  }
}
