import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/subscription_enums.dart';
import '../models/subscription_models.dart';
import '../services/subscription_service.dart';
import '../config/payment_config.dart';
import '../l10n/app_localizations.dart';

/// Beautiful pricing page with all subscription plans
class PricingPage extends StatefulWidget {
  final String userId;
  final String userEmail;
  final String userName;

  const PricingPage({
    super.key,
    required this.userId,
    required this.userEmail,
    required this.userName,
  });

  @override
  State<PricingPage> createState() => _PricingPageState();
}

class _PricingPageState extends State<PricingPage>
    with SingleTickerProviderStateMixin {
  final _subscriptionService = SubscriptionService(); // UPDATED: New service
  PaymentProvider _selectedProvider = PaymentProvider.stripe;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isLoading = false;
  UserSubscription? _currentSubscription;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
    _loadCurrentSubscription();
  }

  Future<void> _loadCurrentSubscription() async {
    final subscription =
        await _subscriptionService.getCurrentSubscription(widget.userId);
    if (mounted) {
      setState(() {
        _currentSubscription = subscription;
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plans = _subscriptionService.getAllPlans();

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        leading: IconButton(
          icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // TESTING MODE BANNER
                  if (PaymentConfig.isTestingMode) _buildTestingModeBanner(),
                  if (PaymentConfig.isTestingMode) const SizedBox(height: 24),

                  // Header
                  _buildHeader(theme),
                  const SizedBox(height: 32),

                  // Trial Banner
                  if (_currentSubscription == null) _buildTrialBanner(theme),
                  if (_currentSubscription == null) const SizedBox(height: 24),

                  // Payment Provider Selector
                  _buildPaymentProviderSelector(theme),
                  const SizedBox(height: 32),

                  // Pricing Cards
                  _buildPricingCards(plans, theme),
                  const SizedBox(height: 32),

                  // Features Comparison
                  _buildFeaturesComparison(theme),
                  const SizedBox(height: 32),

                  // FAQ or Additional Info
                  _buildAdditionalInfo(theme),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// **TESTING MODE BANNER**
  /// Shown when ENABLE_PAYMENTS=false in .env
  Widget _buildTestingModeBanner() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.orange.shade400,
            Colors.deepOrange.shade500,
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.science_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n?.testingMode ?? 'TESTING MODE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n?.noPaymentsRequired ??
                      'No payments required • Free premium access for testing',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'DEV',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.2),
                theme.colorScheme.secondary.withValues(alpha: 0.2),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '✨ ${l10n?.premium ?? 'PREMIUM'}',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          l10n?.unlockYourFullLearningPotential ??
              'Unlock Your Full\nLearning Potential',
          style: theme.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n?.choosePerfectPlan ??
              'Choose the perfect plan for your educational journey',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildTrialBanner(ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.secondary,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.celebration,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n?.sevenDayFreeTrial ?? '7-Day Free Trial',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n?.experienceAllPremiumFeatures ??
                      'Experience all premium features risk-free!',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentProviderSelector(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildProviderButton(
              theme,
              PaymentProvider.stripe,
              'Stripe',
              Icons.credit_card,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildProviderButton(
              theme,
              PaymentProvider.flutterwave,
              'Flutterwave',
              Icons.account_balance,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderButton(
    ThemeData theme,
    PaymentProvider provider,
    String label,
    IconData icon,
  ) {
    final isSelected = _selectedProvider == provider;
    return GestureDetector(
      onTap: () => setState(() => _selectedProvider = provider),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected
                  ? Colors.white
                  : theme.colorScheme.onSurface.withValues(alpha: 0.6),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: isSelected
                    ? Colors.white
                    : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPricingCards(
    List<SubscriptionPlanConfig> plans,
    ThemeData theme,
  ) {
    return Column(
      children: plans.asMap().entries.map((entry) {
        final index = entry.key;
        final plan = entry.value;
        return Padding(
          padding: EdgeInsets.only(
            bottom: index < plans.length - 1 ? 16 : 0,
          ),
          child: _buildPricingCard(plan, theme),
        );
      }).toList(),
    );
  }

  Widget _buildPricingCard(
    SubscriptionPlanConfig plan,
    ThemeData theme,
  ) {
    final l10n = AppLocalizations.of(context);
    final isPopular = plan.isPopular;
    final isCurrent = _currentSubscription?.duration == plan.duration &&
        _currentSubscription?.isActive == true;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + (plan.duration.months * 100)),
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.8 + (value * 0.2),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          border: isPopular
              ? Border.all(color: theme.colorScheme.primary, width: 2)
              : null,
          borderRadius: BorderRadius.circular(20),
          color: theme.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: isPopular
                  ? theme.colorScheme.primary.withValues(alpha: 0.2)
                  : Colors.black.withValues(alpha: 0.05),
              blurRadius: isPopular ? 30 : 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Popular Badge
            if (isPopular)
              Positioned(
                top: -1,
                left: 0,
                right: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.secondary,
                      ],
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                    ),
                  ),
                  child: Text(
                    '⭐ ${l10n?.mostPopular ?? 'MOST POPULAR'}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),

            // Current Plan Badge
            if (isCurrent)
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    l10n?.current ?? 'CURRENT',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),

            Padding(
              padding: EdgeInsets.only(
                top: isPopular ? 48 : 24,
                left: 24,
                right: 24,
                bottom: 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Plan Name and Duration
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plan.duration.displayName,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (plan.discountPercentage > 0)
                              Text(
                                plan.savingsText,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Discount Badge
                      if (plan.discountPercentage > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 6,
                            horizontal: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.green, width: 1.5),
                          ),
                          child: Text(
                            '-${plan.discountPercentage}%',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Price
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '\$${plan.totalPrice.toStringAsFixed(2)}',
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '/ ${plan.duration.months} ${plan.duration.months == 1 ? (l10n?.month ?? 'month') : (l10n?.months ?? 'months')}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (plan.discountPercentage > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      '\$${(plan.monthlyPrice * plan.duration.months).toStringAsFixed(2)} ${l10n?.withoutDiscount ?? 'without discount'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        decoration: TextDecoration.lineThrough,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Features
                  ...plan.features.map((feature) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: theme.colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              feature,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 20),

                  // Subscribe Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: isCurrent || _isLoading
                          ? null
                          : () => _handleSubscribe(plan),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isPopular
                            ? theme.colorScheme.primary
                            : theme.colorScheme.secondary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        elevation: isPopular ? 8 : 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              isCurrent
                                  ? (l10n?.currentPlan ?? 'Current Plan')
                                  : _currentSubscription == null
                                      ? (l10n?.startFreeTrial ??
                                          'Start Free Trial')
                                      : (l10n?.subscribeNow ?? 'Subscribe Now'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturesComparison(ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n?.allPlansInclude ?? 'All Plans Include',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildFeatureItem(
            theme,
            Icons.psychology,
            l10n?.aiPoweredStudyAssistant ?? 'AI-Powered Study Assistant',
          ),
          _buildFeatureItem(
            theme,
            Icons.analytics,
            l10n?.advancedLearningAnalytics ?? 'Advanced Learning Analytics',
          ),
          _buildFeatureItem(
            theme,
            Icons.support_agent,
            l10n?.prioritySupport ?? '24/7 Priority Support',
          ),
          _buildFeatureItem(
            theme,
            Icons.cloud_sync,
            l10n?.crossDeviceSync ?? 'Cross-Device Sync',
          ),
          _buildFeatureItem(
            theme,
            Icons.security,
            l10n?.secureAndPrivate ?? 'Secure & Private',
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(ThemeData theme, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdditionalInfo(ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: theme.colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                l10n?.goodToKnow ?? 'Good to Know',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '• ${l10n?.cancelAnytime ?? 'Cancel anytime, no questions asked'}\n'
            '• ${l10n?.securePaymentsVia ?? 'Secure payments via'} ${_selectedProvider.displayName}\n'
            '• ${l10n?.moneyBackGuarantee ?? '7-day money-back guarantee'}\n'
            '• ${l10n?.instantAccess ?? 'Instant access to all features'}\n'
            '• ${l10n?.noHiddenFees ?? 'No hidden fees or charges'}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubscribe(SubscriptionPlanConfig plan) async {
    setState(() => _isLoading = true);

    try {
      if (_selectedProvider == PaymentProvider.stripe) {
        await _handleStripeSubscription(plan);
      } else {
        await _handleFlutterwaveSubscription(plan);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleStripeSubscription(SubscriptionPlanConfig plan) async {
    try {
      // Show loading dialog
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      PaymentConfig.isTestingMode
                          ? 'Creating test subscription...'
                          : 'Initializing payment...',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      // **PRODUCTION-READY**: Uses real Stripe or test subscription based on config
      final subscription = await _subscriptionService.createSubscription(
        userId: widget.userId,
        email: widget.userEmail,
        customerName: widget.userName,
        duration: plan.duration,
        provider: PaymentProvider.stripe,
      );

      debugPrint('✅ Subscription created: ${subscription.id}');
      debugPrint('   Mode: ${PaymentConfig.currentMode}');
      debugPrint('   Amount: \$${subscription.amountPaid}');

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Show success message
      if (mounted) {
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 32),
                SizedBox(width: 12),
                Text(PaymentConfig.isTestingMode
                    ? 'Test Access Granted!'
                    : 'Success!'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (PaymentConfig.isTestingMode) ...[
                  Text(
                    '🧪 Testing Mode: FREE Premium Access',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange),
                  ),
                  SizedBox(height: 8),
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'No charges applied. This is a test subscription for development.',
                      style: TextStyle(
                          fontSize: 13, color: Colors.orange.shade700),
                    ),
                  ),
                  SizedBox(height: 12),
                ] else ...[
                  Text(
                    'Your subscription has been activated!',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 12),
                ],
                Text('Plan: ${plan.duration.displayName}'),
                Text(
                    'Amount: \$${subscription.amountPaid.toStringAsFixed(2)}${PaymentConfig.isTestingMode ? ' (FREE)' : ''}'),
                Text(
                  'Expires: ${subscription.endDate.toString().split(' ')[0]}',
                ),
                SizedBox(height: 12),
                Text(
                  'You now have full access to all premium features!',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(
                      context, subscription); // Return the subscription
                },
                child: Text('Get Started'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if open
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // Show detailed error
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.error, color: Colors.red, size: 32),
                SizedBox(width: 12),
                Text('Payment Failed'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'We couldn\'t process your payment.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 12),
                Text('Error: ${e.toString()}'),
                SizedBox(height: 12),
                Text(
                  'Please check your payment details and try again.',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Close'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _handleSubscribe(plan);
                },
                child: Text('Try Again'),
              ),
            ],
          ),
        );
      }
      rethrow;
    }
  }

  Future<void> _handleFlutterwaveSubscription(
      SubscriptionPlanConfig plan) async {
    try {
      // Show loading dialog
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(PaymentConfig.isTestingMode
                        ? 'Activating free trial...'
                        : 'Processing payment...'),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      // Convert USD to NGN (approximate rate: 1 USD = 750 NGN)
      final amountInNGN = plan.totalPrice * 750;

      // Check if we're in testing mode
      if (PaymentConfig.isTestingMode) {
        // Testing mode: Start free trial directly without payment
        final subscription =
            await _subscriptionService.startFreeTrial(widget.userId);
        debugPrint('✅ Free trial started: ${subscription.id}');

        // Close loading dialog
        if (mounted) Navigator.pop(context);

        // Show success message for free trial
        if (mounted) {
          await showDialog(
            context: context,
            builder: (dialogContext) {
              final dialogL10n = AppLocalizations.of(dialogContext);
              return AlertDialog(
                title: Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: Colors.green, size: 32),
                    const SizedBox(width: 12),
                    Text(dialogL10n?.success ?? 'Success!'),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dialogL10n?.freeTrialActivated ??
                          'Your free trial has been activated!',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(
                        '${dialogL10n?.plan ?? 'Plan'}: ${plan.duration.displayName}'),
                    Text(
                        '${dialogL10n?.amount ?? 'Amount'}: ₦${amountInNGN.toStringAsFixed(2)}'),
                    Text('(~ \$${plan.totalPrice.toStringAsFixed(2)} USD)'),
                    const SizedBox(height: 12),
                    Text(
                      '${dialogL10n?.trialEnds ?? 'Trial ends'}: ${DateTime.now().add(const Duration(days: 7)).toString().split(' ')[0]}',
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info, color: Colors.amber, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              dialogL10n?.testingModeNoCharges ??
                                  'TESTING MODE: No charges applied',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      dialogL10n?.fullAccessToPremiumFeatures ??
                          'You now have full access to all premium features!',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
                actions: [
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      Navigator.pop(
                          context, subscription); // Return the subscription
                    },
                    child: Text(dialogL10n?.getStarted ?? 'Get Started'),
                  ),
                ],
              );
            },
          );
        }
      } else {
        // Production mode: Process real Flutterwave payment
        // NOTE: Uncomment and implement FlutterwavePaymentService when going live
        // final flutterwaveService = FlutterwavePaymentService();
        // await flutterwaveService.initialize();
        //
        // final paymentData = await flutterwaveService.initializePayment(
        //   amount: amountInNGN,
        //   currency: 'NGN',
        //   email: widget.userEmail,
        //   customerName: widget.userName,
        //   phoneNumber: '', // Collect from user if needed
        //   redirectUrl: 'flaire://payment-callback',
        //   metadata: {
        //     'userId': widget.userId,
        //     'plan': plan.duration.name,
        //     'originalAmount': plan.totalPrice.toString(),
        //     'originalCurrency': 'USD',
        //   },
        // );
        //
        // final paymentLink = paymentData['link'] as String;
        // final transactionRef = paymentData['tx_ref'] as String;
        //
        // await _launchFlutterwavePayment(
        //   paymentLink: paymentLink,
        //   transactionRef: transactionRef,
        //   plan: plan,
        //   amountInNGN: amountInNGN,
        // );

        // Close loading dialog
        if (mounted) Navigator.pop(context);

        // Temporary: Show not available in production mode message
        if (mounted) {
          await showDialog(
            context: context,
            builder: (dialogContext) {
              final dialogL10n = AppLocalizations.of(dialogContext);
              return AlertDialog(
                title: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Colors.blue, size: 32),
                    const SizedBox(width: 12),
                    Text(dialogL10n?.comingSoon ?? 'Coming Soon'),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dialogL10n?.flutterwaveBeingConfigured ??
                          'Flutterwave payments are being configured.',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(
                        '${dialogL10n?.plan ?? 'Plan'}: ${plan.duration.displayName}'),
                    Text(
                        '${dialogL10n?.amount ?? 'Amount'}: ₦${amountInNGN.toStringAsFixed(2)}'),
                    const SizedBox(height: 12),
                    Text(
                      dialogL10n?.useStripeOrContactSupport ??
                          'Please use Stripe for now or contact support.',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(dialogL10n?.ok ?? 'OK'),
                  ),
                ],
              );
            },
          );
        }
      }
    } catch (e) {
      // Close loading dialog if open
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // Show error dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (dialogContext) {
            final dialogL10n = AppLocalizations.of(dialogContext);
            return AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.error, color: Colors.red, size: 32),
                  const SizedBox(width: 12),
                  Text(dialogL10n?.paymentError ?? 'Payment Error'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dialogL10n?.unableToInitializePayment ??
                        'Unable to initialize payment.',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Text('${dialogL10n?.error ?? 'Error'}: ${e.toString()}'),
                  const SizedBox(height: 12),
                  Text(
                    dialogL10n?.tryAgainOrContactSupport ??
                        'Please try again or contact support.',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(dialogL10n?.close ?? 'Close'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _handleSubscribe(plan);
                  },
                  child: Text(dialogL10n?.tryAgain ?? 'Try Again'),
                ),
              ],
            );
          },
        );
      }
      rethrow;
    }
  }

  /* COMMENTED OUT FOR DEVELOPMENT - Re-enable for production
  Future<void> _launchFlutterwavePayment({
    required String paymentLink,
    required String transactionRef,
    required SubscriptionPlanConfig plan,
    required double amountInNGN,
  }) async {
    // Show WebView with payment link
    if (mounted) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Dialog(
          insetPadding: EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Complete Payment',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.open_in_browser,
                          size: 64,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        SizedBox(height: 24),
                        Text(
                          'Opening Payment Page',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Please complete your payment in the browser.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        SizedBox(height: 24),
                        Container(
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              Text('Transaction Reference:'),
                              SizedBox(height: 4),
                              SelectableText(
                                transactionRef,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () async {
                            // In production, this would launch the actual WebView
                            // For now, simulate payment verification
                            Navigator.pop(context);
                            await _verifyFlutterwavePayment(
                              transactionRef: transactionRef,
                              plan: plan,
                            );
                          },
                          icon: Icon(Icons.refresh),
                          label: Text('I\'ve Completed Payment'),
                        ),
                        SizedBox(height: 12),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Cancel Payment'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
  */ // END COMMENTED OUT _launchFlutterwavePayment

  /* COMMENTED OUT FOR DEVELOPMENT - Re-enable for production
  Future<void> _verifyFlutterwavePayment({
    required String transactionRef,
    required SubscriptionPlanConfig plan,
  }) async {
    try {
      // Show verification dialog
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Verifying payment...'),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      final flutterwaveService = FlutterwavePaymentService();
      await flutterwaveService.initialize();

      // Verify the transaction
      final transactionData = await flutterwaveService.verifyTransaction(
        transactionRef,
      );

      if (transactionData['status'] == 'successful') {
        // Create subscription
        final subscription =
            await _subscriptionService.createFlutterwaveSubscription(
          userId: widget.userId,
          email: widget.userEmail,
          customerName: widget.userName,
          duration: plan.duration,
          transactionId: transactionRef,
        );

        // Close verification dialog
        if (mounted) Navigator.pop(context);

        // Show success dialog
        if (mounted) {
          await showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 32),
                  SizedBox(width: 12),
                  Text('Payment Successful!'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your subscription is now active!',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 12),
                  Text('Plan: ${plan.duration.displayName}'),
                  Text('Transaction: $transactionRef'),
                  SizedBox(height: 12),
                  Text(
                    'Welcome to FLAIRE Premium! 🎉',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
              actions: [
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context, subscription);
                  },
                  child: Text('Get Started'),
                ),
              ],
            ),
          );
        }
      } else {
        throw Exception('Payment not successful');
      }
    } catch (e) {
      // Close verification dialog if open
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // Show error
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.warning, color: Colors.orange, size: 32),
                SizedBox(width: 12),
                Text('Verification Failed'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Unable to verify your payment.'),
                SizedBox(height: 12),
                Text('Reference: $transactionRef'),
                SizedBox(height: 12),
                Text(
                  'If you completed the payment, please contact support with your transaction reference.',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Close'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _verifyFlutterwavePayment(
                    transactionRef: transactionRef,
                    plan: plan,
                  );
                },
                child: Text('Try Again'),
              ),
            ],
          ),
        );
      }
    }
  }
  */ // END COMMENTED OUT _verifyFlutterwavePayment
}
