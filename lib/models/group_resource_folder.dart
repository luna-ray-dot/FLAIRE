import 'package:cloud_firestore/cloud_firestore.dart';

/// Model for organizing group resources into folders/categories
class GroupResourceFolder {
  final String id;
  final String groupId;
  final String name;
  final String? description;
  final String? parentFolderId; // For nested folders
  final String color; // Hex color code
  final String icon; // Icon name/emoji
  final DateTime createdAt;
  final String createdBy;
  final DateTime? updatedAt;
  final int resourceCount; // Cached count
  final int subfolderCount; // Cached count
  final Map<String, dynamic>? metadata;

  GroupResourceFolder({
    required this.id,
    required this.groupId,
    required this.name,
    this.description,
    this.parentFolderId,
    required this.color,
    required this.icon,
    required this.createdAt,
    required this.createdBy,
    this.updatedAt,
    this.resourceCount = 0,
    this.subfolderCount = 0,
    this.metadata,
  });

  factory GroupResourceFolder.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GroupResourceFolder(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      name: data['name'] ?? 'Unnamed Folder',
      description: data['description'],
      parentFolderId: data['parentFolderId'],
      color: data['color'] ?? '#6366F1',
      icon: data['icon'] ?? '📁',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: data['createdBy'] ?? '',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      resourceCount: data['resourceCount'] ?? 0,
      subfolderCount: data['subfolderCount'] ?? 0,
      metadata: data['metadata'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'name': name,
      'description': description,
      'parentFolderId': parentFolderId,
      'color': color,
      'icon': icon,
      'createdAt': Timestamp.fromDate(createdAt),
      'createdBy': createdBy,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'resourceCount': resourceCount,
      'subfolderCount': subfolderCount,
      'metadata': metadata,
    };
  }

  GroupResourceFolder copyWith({
    String? id,
    String? groupId,
    String? name,
    String? description,
    String? parentFolderId,
    String? color,
    String? icon,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    int? resourceCount,
    int? subfolderCount,
    Map<String, dynamic>? metadata,
  }) {
    return GroupResourceFolder(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      description: description ?? this.description,
      parentFolderId: parentFolderId ?? this.parentFolderId,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      resourceCount: resourceCount ?? this.resourceCount,
      subfolderCount: subfolderCount ?? this.subfolderCount,
      metadata: metadata ?? this.metadata,
    );
  }

  bool get isRootFolder => parentFolderId == null;
  bool get hasSubfolders => subfolderCount > 0;
  bool get hasResources => resourceCount > 0;
  bool get isEmpty => resourceCount == 0 && subfolderCount == 0;
}
