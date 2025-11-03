import 'package:cloud_firestore/cloud_firestore.dart';
import 'achievement.dart';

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

  // Construct from a plain map without requiring a Firestore DocumentSnapshot
  factory Skill.fromMap(Map<String, dynamic> map) {
    return Skill(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? '',
      cost: (map['cost'] ?? 0) as int,
      prerequisites: List<String>.from(map['prerequisites'] ?? []),
      effects: Map<String, dynamic>.from(map['effects'] ?? {}),
      iconUrl: map['iconUrl'],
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

/// UI compatibility getters for Skill used by screens
extension SkillUICompatibility on Skill {
  // Whether user unlocked the skill; default false when not wired
  bool get isUnlocked => false;
  // Whether user completed/maxed the skill; default false
  bool get isCompleted => false;
  // Current level; default 0
  int get currentLevel => 0;
  // Max level; default 5
  int get maxLevel => 5;
  // xp cost alias to cost
  int get xpCost => cost;
  // requirements alias to prerequisites
  List<String> get requirements => prerequisites;
}

/// Guild domain models used by gamification screens
class Guild {
  Guild({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    this.isPublic = true,
    this.isOwner = false,
    this.isMember = false,
    this.isInvited = false,
    this.level = 1,
    this.totalXP = 0,
    this.rank = 0,
    this.memberCount = 0,
    this.maxMembers = 50,
    this.ownerName,
    DateTime? createdAt,
    List<String>? rules,
    List<String>? benefits,
    List<GuildMember>? members,
    List<GuildActivity>? recentActivities,
    List<GuildChallenge>? challenges,
  })  : members = members ?? <GuildMember>[],
        recentActivities = recentActivities ?? <GuildActivity>[],
        challenges = challenges ?? <GuildChallenge>[],
        createdAt = createdAt ?? DateTime.now(),
        rules = rules ?? <String>[],
        benefits = benefits ?? <String>[];

  factory Guild.fromMap(Map<String, dynamic> map) {
    return Guild(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      type: map['type'] ?? 'academic',
      isPublic: map['isPublic'] ?? true,
      isOwner: map['isOwner'] ?? false,
      isMember: map['isMember'] ?? false,
      isInvited: map['isInvited'] ?? false,
      level: (map['level'] ?? 1) as int,
      totalXP: (map['totalXP'] ?? 0) as int,
      rank: (map['rank'] ?? 0) as int,
      memberCount: (map['memberCount'] ?? 0) as int,
      maxMembers: (map['maxMembers'] ?? 50) as int,
      ownerName: map['ownerName'],
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      rules: List<String>.from(map['rules'] ?? []),
      benefits: List<String>.from(map['benefits'] ?? []),
      members: (map['members'] as List<dynamic>? ?? [])
          .map((m) => GuildMember.fromMap(Map<String, dynamic>.from(m)))
          .toList(),
      recentActivities: (map['recentActivities'] as List<dynamic>? ?? [])
          .map((a) => GuildActivity.fromMap(Map<String, dynamic>.from(a)))
          .toList(),
      challenges: (map['challenges'] as List<dynamic>? ?? [])
          .map((c) => GuildChallenge.fromMap(Map<String, dynamic>.from(c)))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type,
      'isPublic': isPublic,
      'isOwner': isOwner,
      'isMember': isMember,
      'isInvited': isInvited,
      'level': level,
      'totalXP': totalXP,
      'rank': rank,
      'memberCount': memberCount,
      'maxMembers': maxMembers,
      'ownerName': ownerName,
      'createdAt': Timestamp.fromDate(createdAt),
      'rules': rules,
      'benefits': benefits,
      'members': members.map((e) => e.toMap()).toList(),
      'recentActivities': recentActivities.map((e) => e.toMap()).toList(),
      'challenges': challenges.map((e) => e.toMap()).toList(),
    };
  }

  final String id;
  final String name;
  final String description;
  final String type; // academic, competitive, casual, study
  final bool isPublic;
  final bool isOwner;
  final bool isMember;
  final bool isInvited;
  final int level;
  final int totalXP;
  final int rank;
  final int memberCount;
  final int maxMembers;
  final List<GuildMember> members;
  final List<GuildActivity> recentActivities;
  final List<GuildChallenge> challenges;
  final String? ownerName;
  final DateTime createdAt;
  final List<String> rules;
  final List<String> benefits;
}

class GuildMember {
  GuildMember({
    required this.id,
    required this.name,
    this.role = 'member',
    this.level = 1,
    this.contributionXP = 0,
    this.isOnline = false,
    DateTime? lastSeen,
    DateTime? joinedAt,
  })  : lastSeen = lastSeen ?? DateTime.now(),
        joinedAt = joinedAt ?? DateTime.now();

  factory GuildMember.fromMap(Map<String, dynamic> map) {
    return GuildMember(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      role: map['role'] ?? 'member',
      level: (map['level'] ?? 1) as int,
      contributionXP: (map['contributionXP'] ?? 0) as int,
      isOnline: map['isOnline'] ?? false,
      lastSeen: map['lastSeen'] is Timestamp
          ? (map['lastSeen'] as Timestamp).toDate()
          : DateTime.tryParse(map['lastSeen']?.toString() ?? ''),
      joinedAt: map['joinedAt'] is Timestamp
          ? (map['joinedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'role': role,
      'level': level,
      'contributionXP': contributionXP,
      'isOnline': isOnline,
      'lastSeen': Timestamp.fromDate(lastSeen),
      'joinedAt': joinedAt != null ? Timestamp.fromDate(joinedAt!) : null,
    };
  }

  final String id;
  final String name;
  final String role; // owner, admin, member
  final int level;
  final int contributionXP;
  final bool isOnline;
  final DateTime lastSeen;
  final DateTime? joinedAt;
}

class GuildActivity {
  GuildActivity({
    required this.type, // study, battle, achievement, join
    required this.description,
    required this.memberName,
    required this.timestamp,
    this.xpGained = 0,
  });

  factory GuildActivity.fromMap(Map<String, dynamic> map) {
    return GuildActivity(
      type: map['type'] ?? 'study',
      description: map['description'] ?? '',
      memberName: map['memberName'] ?? '',
      timestamp: map['timestamp'] is Timestamp
          ? (map['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      xpGained: (map['xpGained'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'description': description,
      'memberName': memberName,
      'timestamp': Timestamp.fromDate(timestamp),
      'xpGained': xpGained,
    };
  }

  final String type;
  final String description;
  final String memberName;
  final DateTime timestamp;
  final int xpGained;
}

class GuildChallenge {
  GuildChallenge({
    required this.title,
    required this.description,
    required this.status, // active, completed, upcoming
    required this.endDate,
    required this.rewardXP,
    this.progress = 0.0,
  });

  factory GuildChallenge.fromMap(Map<String, dynamic> map) {
    return GuildChallenge(
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      status: map['status'] ?? 'active',
      endDate: map['endDate'] is Timestamp
          ? (map['endDate'] as Timestamp).toDate()
          : DateTime.now(),
      rewardXP: (map['rewardXP'] ?? 0) as int,
      progress: (map['progress'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'status': status,
      'endDate': Timestamp.fromDate(endDate),
      'rewardXP': rewardXP,
      'progress': progress,
    };
  }

  final String title;
  final String description;
  final String status;
  final DateTime endDate;
  final int rewardXP;
  final double progress;
}

class SkillTree {
  SkillTree({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.requiredLevel,
    required this.xpCost,
    required this.skills,
    this.prerequisites = const <String>[],
    this.benefits = const <String>[],
  });

  factory SkillTree.fromMap(Map<String, dynamic> map) {
    return SkillTree(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? 'academic',
      requiredLevel: (map['requiredLevel'] ?? 1) as int,
      xpCost: (map['xpCost'] ?? 0) as int,
      skills: (map['skills'] as List<dynamic>? ?? [])
          .map((s) => Skill.fromMap(Map<String, dynamic>.from(s)))
          .toList(),
      prerequisites: List<String>.from(map['prerequisites'] ?? []),
      benefits: List<String>.from(map['benefits'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'requiredLevel': requiredLevel,
      'xpCost': xpCost,
      'skills': skills.map((e) => e.toMap()).toList(),
      'prerequisites': prerequisites,
      'benefits': benefits,
    };
  }

  final String id;
  final String name;
  final String description;
  final String category;
  final int requiredLevel;
  final int xpCost;
  final List<Skill> skills;
  final List<String> prerequisites;
  final List<String> benefits;
}

/// Virtual store item used by Virtual Economy screen
class VirtualItem {
  VirtualItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    this.imageUrl,
    this.purchaseCount = 0,
    this.isAvailable = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String name;
  final String description;
  final String category; // theme, avatar, boost, badge
  final int price;
  final String? imageUrl;
  final int purchaseCount;
  final bool isAvailable;
  final DateTime createdAt;

  /// Create VirtualItem from Firestore map
  factory VirtualItem.fromMap(Map<String, dynamic> map) {
    return VirtualItem(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? 'general',
      price: map['price'] is int
          ? map['price'] as int
          : map['price'] is num
              ? (map['price'] as num).toInt()
              : 0,
      imageUrl: map['imageUrl'] as String?,
      purchaseCount: map['purchaseCount'] is int
          ? map['purchaseCount'] as int
          : map['purchaseCount'] is num
              ? (map['purchaseCount'] as num).toInt()
              : 0,
      isAvailable: map['isAvailable'] as bool? ?? true,
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  /// Convert VirtualItem to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'imageUrl': imageUrl,
      'purchaseCount': purchaseCount,
      'isAvailable': isAvailable,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

// Removed fake DocumentSnapshot shim to avoid implementing a sealed class.
