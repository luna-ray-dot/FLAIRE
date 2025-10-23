import 'package:cloud_firestore/cloud_firestore.dart';

class Subject { // 0-100

  Subject({
    required this.id,
    required this.userId,
    required this.name,
    required this.color,
    required this.createdAt,
    required this.documentCount,
    required this.totalCards,
    required this.masteryLevel,
  });

  factory Subject.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return Subject(
      id: doc.id,
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      color: data['color'] ?? '#2563EB',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      documentCount: data['documentCount'] ?? 0,
      totalCards: data['totalCards'] ?? 0,
      masteryLevel: (data['masteryLevel'] ?? 0).toDouble(),
    );
  }

  /// Create from Map
  factory Subject.fromMap(Map<String, dynamic> data) {
    return Subject(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      color: data['color'] ?? '#2563EB',
      createdAt: data['createdAt'] is Timestamp 
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is String
              ? DateTime.parse(data['createdAt'])
              : DateTime.now(),
      documentCount: data['documentCount'] ?? 0,
      totalCards: data['totalCards'] ?? 0,
      masteryLevel: (data['masteryLevel'] ?? 0).toDouble(),
    );
  }
  final String id;
  final String userId;
  final String name;
  final String color;
  final DateTime createdAt;
  final int documentCount;
  final int totalCards;
  final double masteryLevel;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'name': name,
      'color': color,
      'createdAt': Timestamp.fromDate(createdAt),
      'documentCount': documentCount,
      'totalCards': totalCards,
      'masteryLevel': masteryLevel,
    };
  }

  Subject copyWith({
    String? id,
    String? userId,
    String? name,
    String? color,
    DateTime? createdAt,
    int? documentCount,
    int? totalCards,
    double? masteryLevel,
  }) {
    return Subject(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      color: color ?? this.color,
      createdAt: createdAt ?? this.createdAt,
      documentCount: documentCount ?? this.documentCount,
      totalCards: totalCards ?? this.totalCards,
      masteryLevel: masteryLevel ?? this.masteryLevel,
    );
  }
}

