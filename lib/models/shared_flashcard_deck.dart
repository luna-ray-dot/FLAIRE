import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a flashcard deck shared in a group chat
class SharedFlashcardDeck {
  final String id;
  final String messageId;
  final String groupId;
  final String deckId;
  final String deckName;
  final String? subject;
  final String? description;
  final int cardCount;
  final String sharedBy;
  final String sharedByName;
  final DateTime sharedAt;
  final List<PreviewCard> previewCards;

  const SharedFlashcardDeck({
    required this.id,
    required this.messageId,
    required this.groupId,
    required this.deckId,
    required this.deckName,
    this.subject,
    this.description,
    required this.cardCount,
    required this.sharedBy,
    required this.sharedByName,
    required this.sharedAt,
    this.previewCards = const [],
  });

  /// Get a summary string for the deck
  String get summary {
    final subjectStr = subject != null ? ' - $subject' : '';
    return '$deckName$subjectStr ($cardCount cards)';
  }

  /// Check if user can save this deck
  bool canSave(String userId) {
    // User can save if they didn't share it
    return sharedBy != userId;
  }

  /// Create from Firestore document
  factory SharedFlashcardDeck.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return SharedFlashcardDeck(
      id: doc.id,
      messageId: data['messageId'] as String? ?? doc.id,
      groupId: data['groupId'] as String,
      deckId: data['deckId'] as String,
      deckName: data['deckName'] as String,
      subject: data['subject'] as String?,
      description: data['description'] as String?,
      cardCount: data['cardCount'] as int,
      sharedBy: data['sharedBy'] as String,
      sharedByName: data['sharedByName'] as String,
      sharedAt: (data['sharedAt'] as Timestamp).toDate(),
      previewCards: (data['previewCards'] as List<dynamic>?)
              ?.map((card) => PreviewCard.fromMap(card as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'messageId': messageId,
      'groupId': groupId,
      'deckId': deckId,
      'deckName': deckName,
      'subject': subject,
      'description': description,
      'cardCount': cardCount,
      'sharedBy': sharedBy,
      'sharedByName': sharedByName,
      'sharedAt': Timestamp.fromDate(sharedAt),
      'previewCards': previewCards.map((card) => card.toMap()).toList(),
    };
  }

  /// Create a copy with updated fields
  SharedFlashcardDeck copyWith({
    String? id,
    String? messageId,
    String? groupId,
    String? deckId,
    String? deckName,
    String? subject,
    String? description,
    int? cardCount,
    String? sharedBy,
    String? sharedByName,
    DateTime? sharedAt,
    List<PreviewCard>? previewCards,
  }) {
    return SharedFlashcardDeck(
      id: id ?? this.id,
      messageId: messageId ?? this.messageId,
      groupId: groupId ?? this.groupId,
      deckId: deckId ?? this.deckId,
      deckName: deckName ?? this.deckName,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      cardCount: cardCount ?? this.cardCount,
      sharedBy: sharedBy ?? this.sharedBy,
      sharedByName: sharedByName ?? this.sharedByName,
      sharedAt: sharedAt ?? this.sharedAt,
      previewCards: previewCards ?? this.previewCards,
    );
  }

  @override
  String toString() {
    return 'SharedFlashcardDeck(id: $id, deckName: $deckName, '
        'cardCount: $cardCount, sharedBy: $sharedByName)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is SharedFlashcardDeck &&
        other.id == id &&
        other.deckId == deckId &&
        other.groupId == groupId;
  }

  @override
  int get hashCode {
    return id.hashCode ^ deckId.hashCode ^ groupId.hashCode;
  }
}

/// Represents a preview card from a deck
class PreviewCard {
  final String front;
  final String back;

  const PreviewCard({
    required this.front,
    required this.back,
  });

  /// Create from map
  factory PreviewCard.fromMap(Map<String, dynamic> map) {
    return PreviewCard(
      front: map['front'] as String,
      back: map['back'] as String,
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'front': front,
      'back': back,
    };
  }

  @override
  String toString() {
    return 'PreviewCard(front: ${front.substring(0, front.length > 20 ? 20 : front.length)}...)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is PreviewCard && other.front == front && other.back == back;
  }

  @override
  int get hashCode {
    return front.hashCode ^ back.hashCode;
  }
}
