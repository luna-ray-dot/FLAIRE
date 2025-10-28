import 'package:cloud_firestore/cloud_firestore.dart';

/// LP Wallet Model
/// Stores user's Learning Points balance and transaction summaries
class LPWallet {
  final String userId;
  final int balance; // Current LP balance
  final int totalEarned; // Lifetime earnings
  final int totalSpent; // Lifetime spending
  final int lifetimeBalance; // Total earned (never decreases)
  final DateTime createdAt;
  final DateTime lastUpdated;

  LPWallet({
    required this.userId,
    required this.balance,
    required this.totalEarned,
    required this.totalSpent,
    required this.lifetimeBalance,
    required this.createdAt,
    required this.lastUpdated,
  });

  /// Create empty wallet for new user
  factory LPWallet.empty(String userId) {
    final now = DateTime.now();
    return LPWallet(
      userId: userId,
      balance: 0,
      totalEarned: 0,
      totalSpent: 0,
      lifetimeBalance: 0,
      createdAt: now,
      lastUpdated: now,
    );
  }

  /// Create from Firestore document
  factory LPWallet.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LPWallet(
      userId: doc.id,
      balance: data['balance'] ?? 0,
      totalEarned: data['totalEarned'] ?? 0,
      totalSpent: data['totalSpent'] ?? 0,
      lifetimeBalance: data['lifetimeBalance'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastUpdated:
          (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'balance': balance,
      'totalEarned': totalEarned,
      'totalSpent': totalSpent,
      'lifetimeBalance': lifetimeBalance,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }

  /// Copy with updated fields
  LPWallet copyWith({
    int? balance,
    int? totalEarned,
    int? totalSpent,
    int? lifetimeBalance,
    DateTime? lastUpdated,
  }) {
    return LPWallet(
      userId: userId,
      balance: balance ?? this.balance,
      totalEarned: totalEarned ?? this.totalEarned,
      totalSpent: totalSpent ?? this.totalSpent,
      lifetimeBalance: lifetimeBalance ?? this.lifetimeBalance,
      createdAt: createdAt,
      lastUpdated: lastUpdated ?? DateTime.now(),
    );
  }
}
