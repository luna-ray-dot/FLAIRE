import 'package:cloud_firestore/cloud_firestore.dart';

/// Learning Points (LP) Transaction Model
/// Represents a single LP transaction (earning or spending)
class LPTransaction {
  final String id;
  final String userId;
  final int amount; // Positive = earned, Negative = spent
  final LPTransactionType type;
  final String source; // What generated this transaction
  final String? relatedItemId; // e.g., noteId, achievementId
  final String? relatedUserId; // For peer-to-peer transactions
  final DateTime timestamp;
  final Map<String, dynamic> metadata; // Additional context

  LPTransaction({
    required this.id,
    required this.userId,
    required this.amount,
    required this.type,
    required this.source,
    this.relatedItemId,
    this.relatedUserId,
    required this.timestamp,
    this.metadata = const {},
  });

  // Convert to Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'amount': amount,
      'type': type.toString().split('.').last,
      'source': source,
      'relatedItemId': relatedItemId,
      'relatedUserId': relatedUserId,
      'timestamp': Timestamp.fromDate(timestamp),
      'metadata': metadata,
    };
  }

  // Create from Firestore
  factory LPTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LPTransaction(
      id: doc.id,
      userId: data['userId'] ?? '',
      amount: data['amount'] ?? 0,
      type: LPTransactionType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => LPTransactionType.other,
      ),
      source: data['source'] ?? '',
      relatedItemId: data['relatedItemId'],
      relatedUserId: data['relatedUserId'],
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
    );
  }

  // Copy with modifications
  LPTransaction copyWith({
    String? id,
    String? userId,
    int? amount,
    LPTransactionType? type,
    String? source,
    String? relatedItemId,
    String? relatedUserId,
    DateTime? timestamp,
    Map<String, dynamic>? metadata,
  }) {
    return LPTransaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      source: source ?? this.source,
      relatedItemId: relatedItemId ?? this.relatedItemId,
      relatedUserId: relatedUserId ?? this.relatedUserId,
      timestamp: timestamp ?? this.timestamp,
      metadata: metadata ?? this.metadata,
    );
  }

  // Check if this is an earning transaction
  bool get isEarning => amount > 0;

  // Check if this is a spending transaction
  bool get isSpending => amount < 0;

  // Get absolute amount
  int get absoluteAmount => amount.abs();

  // Get formatted amount with sign
  String get formattedAmount {
    final sign = amount >= 0 ? '+' : '';
    return '$sign$amount LP';
  }

  // Get transaction description
  String get description {
    switch (type) {
      case LPTransactionType.studySession:
        return 'Study Session Completed';
      case LPTransactionType.achievement:
        return 'Achievement Unlocked';
      case LPTransactionType.dailyLogin:
        return 'Daily Login Bonus';
      case LPTransactionType.streak:
        return 'Streak Bonus';
      case LPTransactionType.notePublished:
        return 'Note Published';
      case LPTransactionType.deckPublished:
        return 'Deck Published';
      case LPTransactionType.notePurchased:
        return 'Note Purchased';
      case LPTransactionType.deckPurchased:
        return 'Deck Purchased';
      case LPTransactionType.noteSold:
        return 'Note Sold';
      case LPTransactionType.deckSold:
        return 'Deck Sold';
      case LPTransactionType.bundleSold:
        return 'Bundle Sold';
      case LPTransactionType.tip:
        return 'Tip Received';
      case LPTransactionType.refund:
        return 'Refund Processed';
      case LPTransactionType.refundIssued:
        return 'Refund Issued';
      case LPTransactionType.penalty:
        return 'Penalty Applied';
      case LPTransactionType.bonus:
        return 'Special Bonus';
      case LPTransactionType.referral:
        return 'Referral Reward';
      case LPTransactionType.cartCheckout:
        return 'Cart Checkout';
      case LPTransactionType.bundlePurchased:
        return 'Bundle Purchased';
      case LPTransactionType.reviewSubmitted:
        return 'Review Submitted';
      case LPTransactionType.streakFreezePurchase:
        return 'Streak Freeze Purchased';
      case LPTransactionType.other:
        return source;
    }
  }

  @override
  String toString() {
    return 'LPTransaction(id: $id, amount: $amount, type: $type, source: $source)';
  }
}

/// Types of LP transactions
enum LPTransactionType {
  // Earning LP
  studySession, // Complete study session
  achievement, // Unlock achievement
  dailyLogin, // Daily login bonus
  streak, // Streak milestone
  notePublished, // Publish a note (small bonus)
  noteSold, // Note purchased by someone (70% of price)
  deckPublished, // Publish a flashcard deck (same bonus as note)
  deckSold, // Deck purchased by someone (70% of price)
  tip, // Receive tip from buyer
  bonus, // Special bonus (contests, events)
  referral, // Refer a friend
  bundleSold, // Bundle purchased by someone
  reviewSubmitted, // Submit a review (small bonus)
  streakFreezePurchase, // Purchase streak freeze

  // Spending LP
  notePurchased, // Buy a note from marketplace
  deckPurchased, // Buy a flashcard deck from marketplace
  cartCheckout, // Multi-item cart checkout
  bundlePurchased, // Buy a bundle/collection

  // System
  refund, // Refund for removed/plagiarized content
  refundIssued, // Refund issued to buyer
  penalty, // Penalty for policy violation
  other, // Other transactions
}
