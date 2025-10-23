import 'package:cloud_firestore/cloud_firestore.dart';

// DEPRECATION NOTICE
// This legacy Guild model is superseded by canonical models in `lib/models/gamification.dart`.
// Prefer using `gamification.Guild` and related types. Retained temporarily for backward-compat.

/// Guild model
class Guild {
  Guild({
    required this.id,
    required this.name,
    required this.description,
    this.iconUrl,
    required this.leaderId,
    required this.leaderName,
    required this.members,
    required this.officers,
    this.maxMembers = 50,
    required this.category,
    required this.requirements,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
    this.isPublic = true,
    required this.statistics,
    required this.tags,
    this.inviteCode,
    required this.settings,
    required this.announcements,
    required this.metadata,
  });

  factory Guild.fromMap(Map<String, dynamic> map) {
    return Guild(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      iconUrl: map['iconUrl'],
      leaderId: map['leaderId'] ?? '',
      leaderName: map['leaderName'] ?? '',
      members: List<String>.from(map['members'] ?? []),
      officers: List<String>.from(map['officers'] ?? []),
      maxMembers: map['maxMembers'] ?? 50,
      category: map['category'] ?? '',
      requirements: Map<String, dynamic>.from(map['requirements'] ?? {}),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: map['isActive'] ?? true,
      isPublic: map['isPublic'] ?? true,
      statistics: Map<String, dynamic>.from(map['statistics'] ?? {}),
      tags: List<String>.from(map['tags'] ?? []),
      inviteCode: map['inviteCode'],
      settings: Map<String, dynamic>.from(map['settings'] ?? {}),
      announcements:
          List<Map<String, dynamic>>.from(map['announcements'] ?? []),
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
    );
  }
  final String id;
  final String name;
  final String description;
  final String? iconUrl;
  final String leaderId;
  final String leaderName;
  final List<String> members;
  final List<String> officers;
  final int maxMembers;
  final String category;
  final Map<String, dynamic> requirements;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  final bool isPublic;
  final Map<String, dynamic> statistics;
  final List<String> tags;
  final String? inviteCode;
  final Map<String, dynamic> settings;
  final List<Map<String, dynamic>> announcements;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'iconUrl': iconUrl,
      'leaderId': leaderId,
      'leaderName': leaderName,
      'members': members,
      'officers': officers,
      'maxMembers': maxMembers,
      'category': category,
      'requirements': requirements,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isActive': isActive,
      'isPublic': isPublic,
      'statistics': statistics,
      'tags': tags,
      'inviteCode': inviteCode,
      'settings': settings,
      'announcements': announcements,
      'metadata': metadata,
    };
  }

  Guild copyWith({
    String? id,
    String? name,
    String? description,
    String? iconUrl,
    String? leaderId,
    String? leaderName,
    List<String>? members,
    List<String>? officers,
    int? maxMembers,
    String? category,
    Map<String, dynamic>? requirements,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
    bool? isPublic,
    Map<String, dynamic>? statistics,
    List<String>? tags,
    String? inviteCode,
    Map<String, dynamic>? settings,
    List<Map<String, dynamic>>? announcements,
    Map<String, dynamic>? metadata,
  }) {
    return Guild(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconUrl: iconUrl ?? this.iconUrl,
      leaderId: leaderId ?? this.leaderId,
      leaderName: leaderName ?? this.leaderName,
      members: members ?? this.members,
      officers: officers ?? this.officers,
      maxMembers: maxMembers ?? this.maxMembers,
      category: category ?? this.category,
      requirements: requirements ?? this.requirements,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      isPublic: isPublic ?? this.isPublic,
      statistics: statistics ?? this.statistics,
      tags: tags ?? this.tags,
      inviteCode: inviteCode ?? this.inviteCode,
      settings: settings ?? this.settings,
      announcements: announcements ?? this.announcements,
      metadata: metadata ?? this.metadata,
    );
  }
}
