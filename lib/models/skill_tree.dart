import 'package:cloud_firestore/cloud_firestore.dart';

// DEPRECATION NOTICE
// This legacy SkillTree/SkillNode model is superseded by the gamification models in
// `lib/models/gamification.dart` and is not referenced by the current UI/services.
// Prefer using `gamification.SkillTree` and related types. This file is retained
// temporarily for archival context and should not be used in new code.

/// Skill tree model
class SkillTree {
  SkillTree({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.nodes,
    required this.requirements,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
    this.iconUrl,
    required this.metadata,
    this.maxLevel = 100,
    required this.prerequisites,
    this.parentSkillTreeId,
  });

  factory SkillTree.fromMap(Map<String, dynamic> map) {
    return SkillTree(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? '',
      nodes: (map['nodes'] as List<dynamic>?)
              ?.map((node) => SkillNode.fromMap(node as Map<String, dynamic>))
              .toList() ??
          [],
      requirements: Map<String, dynamic>.from(map['requirements'] ?? {}),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: map['isActive'] ?? true,
      iconUrl: map['iconUrl'],
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
      maxLevel: map['maxLevel'] ?? 100,
      prerequisites: List<String>.from(map['prerequisites'] ?? []),
      parentSkillTreeId: map['parentSkillTreeId'],
    );
  }
  final String id;
  final String name;
  final String description;
  final String category;
  final List<SkillNode> nodes;
  final Map<String, dynamic> requirements;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  final String? iconUrl;
  final Map<String, dynamic> metadata;
  final int maxLevel;
  final List<String> prerequisites;
  final String? parentSkillTreeId;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'nodes': nodes.map((node) => node.toMap()).toList(),
      'requirements': requirements,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isActive': isActive,
      'iconUrl': iconUrl,
      'metadata': metadata,
      'maxLevel': maxLevel,
      'prerequisites': prerequisites,
      'parentSkillTreeId': parentSkillTreeId,
    };
  }

  SkillTree copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    List<SkillNode>? nodes,
    Map<String, dynamic>? requirements,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
    String? iconUrl,
    Map<String, dynamic>? metadata,
    int? maxLevel,
    List<String>? prerequisites,
    String? parentSkillTreeId,
  }) {
    return SkillTree(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      nodes: nodes ?? this.nodes,
      requirements: requirements ?? this.requirements,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      iconUrl: iconUrl ?? this.iconUrl,
      metadata: metadata ?? this.metadata,
      maxLevel: maxLevel ?? this.maxLevel,
      prerequisites: prerequisites ?? this.prerequisites,
      parentSkillTreeId: parentSkillTreeId ?? this.parentSkillTreeId,
    );
  }
}

/// Skill node model
class SkillNode {
  SkillNode({
    required this.id,
    required this.name,
    required this.description,
    required this.level,
    required this.xpRequired,
    required this.prerequisites,
    required this.rewards,
    this.isUnlocked = false,
    this.unlockedAt,
    this.iconUrl,
    required this.metadata,
  });

  factory SkillNode.fromMap(Map<String, dynamic> map) {
    return SkillNode(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      level: map['level'] ?? 1,
      xpRequired: map['xpRequired'] ?? 0,
      prerequisites: List<String>.from(map['prerequisites'] ?? []),
      rewards: Map<String, dynamic>.from(map['rewards'] ?? {}),
      isUnlocked: map['isUnlocked'] ?? false,
      unlockedAt: (map['unlockedAt'] as Timestamp?)?.toDate(),
      iconUrl: map['iconUrl'],
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
    );
  }
  final String id;
  final String name;
  final String description;
  final int level;
  final int xpRequired;
  final List<String> prerequisites;
  final Map<String, dynamic> rewards;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final String? iconUrl;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'level': level,
      'xpRequired': xpRequired,
      'prerequisites': prerequisites,
      'rewards': rewards,
      'isUnlocked': isUnlocked,
      'unlockedAt': unlockedAt != null ? Timestamp.fromDate(unlockedAt!) : null,
      'iconUrl': iconUrl,
      'metadata': metadata,
    };
  }

  SkillNode copyWith({
    String? id,
    String? name,
    String? description,
    int? level,
    int? xpRequired,
    List<String>? prerequisites,
    Map<String, dynamic>? rewards,
    bool? isUnlocked,
    DateTime? unlockedAt,
    String? iconUrl,
    Map<String, dynamic>? metadata,
  }) {
    return SkillNode(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      level: level ?? this.level,
      xpRequired: xpRequired ?? this.xpRequired,
      prerequisites: prerequisites ?? this.prerequisites,
      rewards: rewards ?? this.rewards,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      iconUrl: iconUrl ?? this.iconUrl,
      metadata: metadata ?? this.metadata,
    );
  }
}
