import 'package:cloud_firestore/cloud_firestore.dart';

/// Immutable LP Ledger Entry
/// This is the single source of truth for ALL LP movements
/// Once created, it can NEVER be modified (blockchain-style ledger)
class LPLedgerEntry {
  final String txId; // Unique transaction ID
  final DateTime timestamp;
  final String type; // Transaction type

  // Parties involved
  final String userId; // Primary user
  final String? counterpartyUserId; // Secondary user (for P2P)

  // Amounts
  final int amount; // User's LP change (- = spend, + = earn)
  final int counterpartyAmount; // Counterparty's LP change
  final int platformFee; // Platform's cut (30%)

  // Balances (snapshot at transaction time)
  final int userBalanceBefore;
  final int userBalanceAfter;
  final int counterpartyBalanceBefore;
  final int counterpartyBalanceAfter;

  // Context
  final String? noteId; // Related content (if applicable)
  final String? noteTitle;
  final int? notePrice;

  // Metadata
  final String status; // completed | pending | refunded | cancelled
  final String? refundedTxId; // If refunded, links to refund tx
  final String? originalTxId; // If this IS a refund, links to original
  final String source; // Where transaction originated
  final String? deviceId; // For fraud detection
  final String? ipAddressHash; // Hashed IP for abuse detection

  // Audit trail
  final bool immutable; // Always true
  final String createdBy; // Which service created this
  final String version; // Ledger schema version

  // Compliance & reporting
  final String fiscalMonth; // YYYY-MM format
  final String userTier; // free | premium
  final bool taxable; // Always false (no real money)

  // Fraud prevention
  final double fraudScore; // AI-calculated risk (0-1)
  final List<String> fraudFlags; // Any detected issues
  final bool reviewRequired; // If true, held for admin review

  LPLedgerEntry({
    required this.txId,
    required this.timestamp,
    required this.type,
    required this.userId,
    this.counterpartyUserId,
    required this.amount,
    this.counterpartyAmount = 0,
    this.platformFee = 0,
    required this.userBalanceBefore,
    required this.userBalanceAfter,
    this.counterpartyBalanceBefore = 0,
    this.counterpartyBalanceAfter = 0,
    this.noteId,
    this.noteTitle,
    this.notePrice,
    this.status = 'completed',
    this.refundedTxId,
    this.originalTxId,
    required this.source,
    this.deviceId,
    this.ipAddressHash,
    this.immutable = true,
    required this.createdBy,
    this.version = '1.0',
    required this.fiscalMonth,
    this.userTier = 'free',
    this.taxable = false,
    this.fraudScore = 0.0,
    this.fraudFlags = const [],
    this.reviewRequired = false,
  });

  // Convert to Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'txId': txId,
      'timestamp': Timestamp.fromDate(timestamp),
      'type': type,
      'userId': userId,
      'counterpartyUserId': counterpartyUserId,
      'amount': amount,
      'counterpartyAmount': counterpartyAmount,
      'platformFee': platformFee,
      'userBalanceBefore': userBalanceBefore,
      'userBalanceAfter': userBalanceAfter,
      'counterpartyBalanceBefore': counterpartyBalanceBefore,
      'counterpartyBalanceAfter': counterpartyBalanceAfter,
      'noteId': noteId,
      'noteTitle': noteTitle,
      'notePrice': notePrice,
      'status': status,
      'refundedTxId': refundedTxId,
      'originalTxId': originalTxId,
      'source': source,
      'deviceId': deviceId,
      'ipAddressHash': ipAddressHash,
      'immutable': immutable,
      'createdBy': createdBy,
      'version': version,
      'fiscalMonth': fiscalMonth,
      'userTier': userTier,
      'taxable': taxable,
      'fraudScore': fraudScore,
      'fraudFlags': fraudFlags,
      'reviewRequired': reviewRequired,
    };
  }

  // Create from Firestore
  factory LPLedgerEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LPLedgerEntry(
      txId: data['txId'] ?? doc.id,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      type: data['type'] ?? '',
      userId: data['userId'] ?? '',
      counterpartyUserId: data['counterpartyUserId'],
      amount: data['amount'] ?? 0,
      counterpartyAmount: data['counterpartyAmount'] ?? 0,
      platformFee: data['platformFee'] ?? 0,
      userBalanceBefore: data['userBalanceBefore'] ?? 0,
      userBalanceAfter: data['userBalanceAfter'] ?? 0,
      counterpartyBalanceBefore: data['counterpartyBalanceBefore'] ?? 0,
      counterpartyBalanceAfter: data['counterpartyBalanceAfter'] ?? 0,
      noteId: data['noteId'],
      noteTitle: data['noteTitle'],
      notePrice: data['notePrice'],
      status: data['status'] ?? 'completed',
      refundedTxId: data['refundedTxId'],
      originalTxId: data['originalTxId'],
      source: data['source'] ?? '',
      deviceId: data['deviceId'],
      ipAddressHash: data['ipAddressHash'],
      immutable: data['immutable'] ?? true,
      createdBy: data['createdBy'] ?? '',
      version: data['version'] ?? '1.0',
      fiscalMonth: data['fiscalMonth'] ?? '',
      userTier: data['userTier'] ?? 'free',
      taxable: data['taxable'] ?? false,
      fraudScore: (data['fraudScore'] ?? 0.0).toDouble(),
      fraudFlags: List<String>.from(data['fraudFlags'] ?? []),
      reviewRequired: data['reviewRequired'] ?? false,
    );
  }

  // Get formatted amount for display
  String get formattedAmount {
    final sign = amount >= 0 ? '+' : '';
    return '$sign$amount LP';
  }

  // Get human-readable description
  String get description {
    switch (type) {
      case 'unlock':
        return 'Unlocked: $noteTitle';
      case 'tip':
        return 'Tipped creator';
      case 'refund':
        return 'Refund: $noteTitle';
      case 'study_reward':
        return 'Study session completed';
      case 'daily_login':
        return 'Daily login bonus';
      case 'publish_bonus':
        return 'Published note bonus';
      case 'penalty':
        return 'Penalty applied';
      default:
        return source;
    }
  }

  @override
  String toString() {
    return 'LPLedgerEntry(txId: $txId, type: $type, amount: $amount, status: $status)';
  }
}

/// Ledger query result with pagination
class LedgerQueryResult {
  final List<LPLedgerEntry> entries;
  final DocumentSnapshot? lastDocument; // For pagination
  final bool hasMore;
  final int totalCount;

  LedgerQueryResult({
    required this.entries,
    this.lastDocument,
    this.hasMore = false,
    this.totalCount = 0,
  });
}
