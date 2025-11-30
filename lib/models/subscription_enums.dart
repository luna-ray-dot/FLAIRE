/// Subscription plan durations
enum SubscriptionDuration {
  oneMonth,
  threeMonths,
  sixMonths,
  oneYear;

  String get displayName {
    switch (this) {
      case SubscriptionDuration.oneMonth:
        return '1 Month';
      case SubscriptionDuration.threeMonths:
        return '3 Months';
      case SubscriptionDuration.sixMonths:
        return '6 Months';
      case SubscriptionDuration.oneYear:
        return '1 Year';
    }
  }

  int get months {
    switch (this) {
      case SubscriptionDuration.oneMonth:
        return 1;
      case SubscriptionDuration.threeMonths:
        return 3;
      case SubscriptionDuration.sixMonths:
        return 6;
      case SubscriptionDuration.oneYear:
        return 12;
    }
  }

  String get shortName {
    switch (this) {
      case SubscriptionDuration.oneMonth:
        return '1M';
      case SubscriptionDuration.threeMonths:
        return '3M';
      case SubscriptionDuration.sixMonths:
        return '6M';
      case SubscriptionDuration.oneYear:
        return '1Y';
    }
  }
}

/// Subscription status
enum SubscriptionStatus {
  trial,
  active,
  expired,
  cancelled,
  paymentFailed;

  String get displayName {
    switch (this) {
      case SubscriptionStatus.trial:
        return 'Free Trial';
      case SubscriptionStatus.active:
        return 'Active';
      case SubscriptionStatus.expired:
        return 'Expired';
      case SubscriptionStatus.cancelled:
        return 'Cancelled';
      case SubscriptionStatus.paymentFailed:
        return 'Payment Failed';
    }
  }

  // 🔧 DEVELOPMENT MODE: Always return true to bypass subscription checks
  // TODO: Restore original logic before production release:
  // bool get isActive => this == SubscriptionStatus.trial || this == SubscriptionStatus.active;
  bool get isActive => true;
}

/// Payment provider
enum PaymentProvider {
  stripe,
  flutterwave;

  String get displayName {
    switch (this) {
      case PaymentProvider.stripe:
        return 'Stripe';
      case PaymentProvider.flutterwave:
        return 'Flutterwave';
    }
  }
}

/// Payment status
enum PaymentStatus {
  pending,
  success,
  failed,
  refunded;

  String get displayName {
    switch (this) {
      case PaymentStatus.pending:
        return 'Pending';
      case PaymentStatus.success:
        return 'Success';
      case PaymentStatus.failed:
        return 'Failed';
      case PaymentStatus.refunded:
        return 'Refunded';
    }
  }
}
