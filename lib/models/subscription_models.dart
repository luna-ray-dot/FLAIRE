import 'package:cloud_firestore/cloud_firestore.dart';
import 'subscription_enums.dart';

/// Subscription plan configuration with pricing and features
class SubscriptionPlanConfig {
  final SubscriptionDuration duration;
  final double monthlyPrice;
  final double totalPrice;
  final int discountPercentage;
  final List<String> features;
  final bool isPopular;
  final String stripeProductId;
  final String stripePriceId;
  final String flutterwavePlanId;

  SubscriptionPlanConfig({
    required this.duration,
    required this.monthlyPrice,
    required this.totalPrice,
    required this.discountPercentage,
    required this.features,
    this.isPopular = false,
    required this.stripeProductId,
    required this.stripePriceId,
    required this.flutterwavePlanId,
  });

  double get savingsAmount => (monthlyPrice * duration.months) - totalPrice;

  String get savingsText =>
      discountPercentage > 0 ? 'Save $discountPercentage%' : 'Standard Price';

  Map<String, dynamic> toMap() {
    return {
      'duration': duration.name,
      'monthlyPrice': monthlyPrice,
      'totalPrice': totalPrice,
      'discountPercentage': discountPercentage,
      'features': features,
      'isPopular': isPopular,
      'stripeProductId': stripeProductId,
      'stripePriceId': stripePriceId,
      'flutterwavePlanId': flutterwavePlanId,
    };
  }

  factory SubscriptionPlanConfig.fromMap(Map<String, dynamic> map) {
    return SubscriptionPlanConfig(
      duration: SubscriptionDuration.values.firstWhere(
        (e) => e.name == map['duration'],
      ),
      monthlyPrice: (map['monthlyPrice'] as num).toDouble(),
      totalPrice: (map['totalPrice'] as num).toDouble(),
      discountPercentage: map['discountPercentage'] as int,
      features: List<String>.from(map['features'] as List),
      isPopular: map['isPopular'] as bool? ?? false,
      stripeProductId: map['stripeProductId'] as String,
      stripePriceId: map['stripePriceId'] as String,
      flutterwavePlanId: map['flutterwavePlanId'] as String,
    );
  }
}

/// User subscription model
class UserSubscription {
  final String id;
  final String userId;
  final SubscriptionDuration duration;
  final SubscriptionStatus status;
  final PaymentProvider provider;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime? trialEndDate;
  final double amountPaid;
  final String currency;
  final String? stripeSubscriptionId;
  final String? stripeCustomerId;
  final String? flutterwaveTransactionId;
  final String? flutterwaveCustomerId;
  final bool autoRenew;
  final DateTime? cancelledAt;
  final String? cancellationReason;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserSubscription({
    required this.id,
    required this.userId,
    required this.duration,
    required this.status,
    required this.provider,
    required this.startDate,
    required this.endDate,
    this.trialEndDate,
    required this.amountPaid,
    required this.currency,
    this.stripeSubscriptionId,
    this.stripeCustomerId,
    this.flutterwaveTransactionId,
    this.flutterwaveCustomerId,
    this.autoRenew = true,
    this.cancelledAt,
    this.cancellationReason,
    required this.createdAt,
    required this.updatedAt,
  });

  // 🔧 DEVELOPMENT MODE: Always return true to bypass subscription checks
  // TODO: Restore original logic before production release:
  // bool get isActive => status.isActive && DateTime.now().isBefore(endDate);
  bool get isActive => true;
  bool get isTrial => status == SubscriptionStatus.trial;
  bool get isExpired => DateTime.now().isAfter(endDate);
  int get daysRemaining => endDate.difference(DateTime.now()).inDays;

  UserSubscription copyWith({
    String? id,
    String? userId,
    SubscriptionDuration? duration,
    SubscriptionStatus? status,
    PaymentProvider? provider,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? trialEndDate,
    double? amountPaid,
    String? currency,
    String? stripeSubscriptionId,
    String? stripeCustomerId,
    String? flutterwaveTransactionId,
    String? flutterwaveCustomerId,
    bool? autoRenew,
    DateTime? cancelledAt,
    String? cancellationReason,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserSubscription(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      duration: duration ?? this.duration,
      status: status ?? this.status,
      provider: provider ?? this.provider,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      trialEndDate: trialEndDate ?? this.trialEndDate,
      amountPaid: amountPaid ?? this.amountPaid,
      currency: currency ?? this.currency,
      stripeSubscriptionId: stripeSubscriptionId ?? this.stripeSubscriptionId,
      stripeCustomerId: stripeCustomerId ?? this.stripeCustomerId,
      flutterwaveTransactionId:
          flutterwaveTransactionId ?? this.flutterwaveTransactionId,
      flutterwaveCustomerId:
          flutterwaveCustomerId ?? this.flutterwaveCustomerId,
      autoRenew: autoRenew ?? this.autoRenew,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'duration': duration.name,
      'status': status.name,
      'provider': provider.name,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'trialEndDate':
          trialEndDate != null ? Timestamp.fromDate(trialEndDate!) : null,
      'amountPaid': amountPaid,
      'currency': currency,
      'stripeSubscriptionId': stripeSubscriptionId,
      'stripeCustomerId': stripeCustomerId,
      'flutterwaveTransactionId': flutterwaveTransactionId,
      'flutterwaveCustomerId': flutterwaveCustomerId,
      'autoRenew': autoRenew,
      'cancelledAt':
          cancelledAt != null ? Timestamp.fromDate(cancelledAt!) : null,
      'cancellationReason': cancellationReason,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory UserSubscription.fromMap(
      Map<String, dynamic> map, String documentId) {
    return UserSubscription(
      id: documentId,
      userId: map['userId'] as String,
      duration: SubscriptionDuration.values.firstWhere(
        (e) => e.name == map['duration'],
      ),
      status: SubscriptionStatus.values.firstWhere(
        (e) => e.name == map['status'],
      ),
      provider: PaymentProvider.values.firstWhere(
        (e) => e.name == map['provider'],
      ),
      startDate: (map['startDate'] as Timestamp).toDate(),
      endDate: (map['endDate'] as Timestamp).toDate(),
      trialEndDate: map['trialEndDate'] != null
          ? (map['trialEndDate'] as Timestamp).toDate()
          : null,
      amountPaid: (map['amountPaid'] as num).toDouble(),
      currency: map['currency'] as String,
      stripeSubscriptionId: map['stripeSubscriptionId'] as String?,
      stripeCustomerId: map['stripeCustomerId'] as String?,
      flutterwaveTransactionId: map['flutterwaveTransactionId'] as String?,
      flutterwaveCustomerId: map['flutterwaveCustomerId'] as String?,
      autoRenew: map['autoRenew'] as bool? ?? true,
      cancelledAt: map['cancelledAt'] != null
          ? (map['cancelledAt'] as Timestamp).toDate()
          : null,
      cancellationReason: map['cancellationReason'] as String?,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }
}

/// Payment transaction record
class PaymentTransaction {
  final String id;
  final String userId;
  final String subscriptionId;
  final PaymentProvider provider;
  final PaymentStatus status;
  final double amount;
  final String currency;
  final String? stripePaymentIntentId;
  final String? flutterwaveTransactionId;
  final String? errorMessage;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime updatedAt;

  PaymentTransaction({
    required this.id,
    required this.userId,
    required this.subscriptionId,
    required this.provider,
    required this.status,
    required this.amount,
    required this.currency,
    this.stripePaymentIntentId,
    this.flutterwaveTransactionId,
    this.errorMessage,
    this.metadata,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'subscriptionId': subscriptionId,
      'provider': provider.name,
      'status': status.name,
      'amount': amount,
      'currency': currency,
      'stripePaymentIntentId': stripePaymentIntentId,
      'flutterwaveTransactionId': flutterwaveTransactionId,
      'errorMessage': errorMessage,
      'metadata': metadata,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory PaymentTransaction.fromMap(
      Map<String, dynamic> map, String documentId) {
    return PaymentTransaction(
      id: documentId,
      userId: map['userId'] as String,
      subscriptionId: map['subscriptionId'] as String,
      provider: PaymentProvider.values.firstWhere(
        (e) => e.name == map['provider'],
      ),
      status: PaymentStatus.values.firstWhere(
        (e) => e.name == map['status'],
      ),
      amount: (map['amount'] as num).toDouble(),
      currency: map['currency'] as String,
      stripePaymentIntentId: map['stripePaymentIntentId'] as String?,
      flutterwaveTransactionId: map['flutterwaveTransactionId'] as String?,
      errorMessage: map['errorMessage'] as String?,
      metadata: map['metadata'] as Map<String, dynamic>?,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }
}
