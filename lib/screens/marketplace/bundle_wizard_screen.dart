import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/marketplace/bundle_discount_service.dart';
import '../../services/backend/user_management_service.dart';
import '../../models/marketplace/bundle_discount.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/haptics_service.dart';
import '../../utils/logger.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';

/// Bundle Creation Wizard
/// A step-by-step guided experience for creating bundles
class BundleWizardScreen extends StatefulWidget {
  final String creatorId;

  const BundleWizardScreen({
    super.key,
    required this.creatorId,
  });

  @override
  State<BundleWizardScreen> createState() => _BundleWizardScreenState();
}

class _BundleWizardScreenState extends State<BundleWizardScreen>
    with TickerProviderStateMixin {
  final BundleDiscountService _bundleService = BundleDiscountService();
  final UserManagementService _userService = UserManagementService();
  final HapticsService _haptics = HapticsService();
  final PageController _pageController = PageController();

  // Wizard state
  int _currentStep = 0;
  final int _totalSteps = 5;

  // Form controllers
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _discountController = TextEditingController(text: '20');
  final _fixedPriceController = TextEditingController();

  // Wizard data
  List<MarketplaceItem> _availableItems = [];
  List<MarketplaceItem> _selectedItems = [];
  BundleType _selectedType = BundleType.fixedDiscount;
  DateTime? _startDate;
  DateTime? _endDate;
  int? _maxPurchases;
  int? _maxPerUser;

  // Loading states
  bool _isLoading = true;
  bool _isSubmitting = false;

  // Calculated pricing
  int _originalTotal = 0;
  int _bundlePrice = 0;
  int _savingsPercent = 0;

  // Animation controllers
  late AnimationController _progressController;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _progressAnimation = Tween<double>(begin: 0.0, end: 0.2).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOut),
    );
    _progressController.forward();
    _loadItems();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _progressController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _discountController.dispose();
    _fixedPriceController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: widget.creatorId)
          .where('status', isEqualTo: 'published')
          .get();

      final items =
          snapshot.docs.map((d) => MarketplaceItem.fromFirestore(d)).toList();

      setState(() {
        _availableItems = items;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading items: $e');
      setState(() => _isLoading = false);
    }
  }

  void _calculatePricing() {
    if (_selectedItems.isEmpty) {
      setState(() {
        _originalTotal = 0;
        _bundlePrice = 0;
        _savingsPercent = 0;
      });
      return;
    }

    final total =
        _selectedItems.fold<int>(0, (sum, item) => sum + item.priceLP);

    setState(() {
      _originalTotal = total;

      if (_selectedType == BundleType.fixedPrice) {
        _bundlePrice = int.tryParse(_fixedPriceController.text) ?? total;
        _savingsPercent =
            total > 0 ? ((total - _bundlePrice) / total * 100).round() : 0;
      } else {
        final discount = int.tryParse(_discountController.text) ?? 20;
        _bundlePrice = (total * (100 - discount) / 100).round();
        _savingsPercent = discount;
      }
    });
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      // Validate current step
      if (!_validateCurrentStep()) return;

      _haptics.lightImpact();
      setState(() {
        _currentStep++;
      });
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
      _updateProgress();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      _haptics.lightImpact();
      setState(() {
        _currentStep--;
      });
      _pageController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
      _updateProgress();
    }
  }

  void _updateProgress() {
    final newProgress = (_currentStep + 1) / _totalSteps;
    _progressController.animateTo(newProgress);
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0: // Items selection
        if (_selectedItems.length < 2) {
          _showError('Select at least 2 items for your bundle');
          return false;
        }
        return true;

      case 1: // Bundle type
        return true;

      case 2: // Pricing
        if (_selectedType == BundleType.fixedPrice) {
          final price = int.tryParse(_fixedPriceController.text);
          if (price == null || price < 1) {
            _showError('Enter a valid price');
            return false;
          }
        } else {
          final discount = int.tryParse(_discountController.text);
          if (discount == null || discount < 1 || discount > 90) {
            _showError('Discount must be between 1-90%');
            return false;
          }
        }
        return true;

      case 3: // Details
        if (_titleController.text.trim().isEmpty) {
          _showError('Enter a bundle title');
          return false;
        }
        if (_descriptionController.text.trim().isEmpty) {
          _showError('Enter a bundle description');
          return false;
        }
        return true;

      case 4: // Review
        return true;

      default:
        return true;
    }
  }

  void _showError(String message) {
    _haptics.error();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  Future<void> _createBundle() async {
    setState(() => _isSubmitting = true);

    try {
      final userProfile = await _userService.getUserProfile(widget.creatorId);
      final creatorName =
          userProfile?['displayName'] ?? userProfile?['name'] ?? 'Creator';

      final itemIds = _selectedItems.map((item) => item.id).toList();

      final rule = BundleRule(
        minItems: _selectedItems.length,
        maxItems: _selectedItems.length,
        discountPercent: _selectedType == BundleType.fixedPrice
            ? 0.0
            : _savingsPercent.toDouble(),
        fixedPriceLP:
            _selectedType == BundleType.fixedPrice ? _bundlePrice : null,
        requiredItemIds: itemIds,
      );

      await _bundleService.createBundle(
        creatorId: widget.creatorId,
        creatorName: creatorName,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        type: _selectedType,
        rules: [rule],
        itemIds: itemIds,
        scheduledStart: _startDate,
        scheduledEnd: _endDate,
        maxPurchases: _maxPurchases,
        maxPerUser: _maxPerUser,
      );

      _haptics.success();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Bundle created successfully! 🎉'),
              ],
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context, true); // Return success
      }
    } catch (e) {
      Logger.error('Error creating bundle: $e');
      _haptics.error();
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showError('Failed to create bundle: ${e.toString()}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1128),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF0A1128),
              const Color(0xFF1A2137).withValues(alpha: 0.8),
              const Color(0xFF0A1128),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header with progress
              _buildHeader(),

              // Step indicator
              _buildStepIndicator(),

              // Content
              Expanded(
                child: _isLoading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.accentColor,
                        ),
                      )
                    : PageView(
                        controller: _pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _buildItemSelectionStep(),
                          _buildBundleTypeStep(),
                          _buildPricingStep(),
                          _buildDetailsStep(),
                          _buildReviewStep(),
                        ],
                      ),
              ),

              // Navigation buttons
              _buildNavigationButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.close, color: context.textPrimary),
            onPressed: () {
              _haptics.lightImpact();
              _showExitConfirmation();
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Bundle',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedBuilder(
                  animation: _progressAnimation,
                  builder: (context, child) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _progressAnimation.value,
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        valueColor:
                            AlwaysStoppedAnimation(AppTheme.accentColor),
                        minHeight: 6,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.accentColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Step ${_currentStep + 1}/$_totalSteps',
              style: TextStyle(
                color: AppTheme.accentColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    final steps = [
      ('Items', Icons.library_books),
      ('Type', Icons.category),
      ('Pricing', Icons.monetization_on),
      ('Details', Icons.edit),
      ('Review', Icons.check_circle),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: List.generate(steps.length, (index) {
          final isActive = index == _currentStep;
          final isCompleted = index < _currentStep;

          return Expanded(
            child: Row(
              children: [
                if (index > 0)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: isCompleted
                          ? AppTheme.successColor
                          : Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                GestureDetector(
                  onTap: isCompleted
                      ? () {
                          setState(() => _currentStep = index);
                          _pageController.animateToPage(
                            index,
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                          );
                          _updateProgress();
                        }
                      : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: isActive ? 40 : 32,
                    height: isActive ? 40 : 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isActive || isCompleted
                          ? LinearGradient(
                              colors: isCompleted
                                  ? [
                                      AppTheme.successColor,
                                      AppTheme.successColor
                                          .withValues(alpha: 0.8),
                                    ]
                                  : [
                                      AppTheme.accentColor,
                                      AppTheme.primaryColor,
                                    ],
                            )
                          : null,
                      color: isActive || isCompleted
                          ? null
                          : Colors.white.withValues(alpha: 0.1),
                      border: Border.all(
                        color: isActive || isCompleted
                            ? Colors.transparent
                            : Colors.white.withValues(alpha: 0.3),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      isCompleted ? Icons.check : steps[index].$2,
                      color: isActive || isCompleted
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.5),
                      size: isActive ? 20 : 16,
                    ),
                  ),
                ),
                if (index < steps.length - 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: isCompleted
                          ? AppTheme.successColor
                          : Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // STEP 1: Item Selection
  Widget _buildItemSelectionStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepTitle(
            '📦 Select Items for Your Bundle',
            'Choose at least 2 items to include in your bundle deal.',
          ),
          const SizedBox(height: 24),

          // Selected items count
          if (_selectedItems.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.successColor.withValues(alpha: 0.2),
                    AppTheme.successColor.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.successColor.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: AppTheme.successColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${_selectedItems.length} items selected',
                      style: TextStyle(
                        color: context.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    'Total: $_originalTotal LP',
                    style: TextStyle(
                      color: AppTheme.accentColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Available items
          if (_availableItems.isEmpty)
            _buildEmptyItemsState()
          else
            ...List.generate(_availableItems.length, (index) {
              final item = _availableItems[index];
              final isSelected = _selectedItems.contains(item);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildSelectableItemCard(item, isSelected),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSelectableItemCard(MarketplaceItem item, bool isSelected) {
    return GestureDetector(
      onTap: () {
        _haptics.selectionClick();
        setState(() {
          if (isSelected) {
            _selectedItems.remove(item);
          } else {
            _selectedItems.add(item);
          }
          _calculatePricing();
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isSelected
                ? [
                    AppTheme.accentColor.withValues(alpha: 0.2),
                    AppTheme.accentColor.withValues(alpha: 0.1),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.08),
                    Colors.white.withValues(alpha: 0.04),
                  ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppTheme.accentColor.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.1),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Checkbox
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isSelected
                    ? LinearGradient(
                        colors: [AppTheme.accentColor, AppTheme.primaryColor],
                      )
                    : null,
                border: Border.all(
                  color: isSelected
                      ? Colors.transparent
                      : Colors.white.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : null,
            ),
            const SizedBox(width: 16),

            // Item icon
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: item.isNote
                    ? Colors.blue.withValues(alpha: 0.2)
                    : Colors.green.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                item.isNote ? Icons.description : Icons.style,
                color: item.isNote ? Colors.blue : Colors.green,
              ),
            ),
            const SizedBox(width: 12),

            // Item details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: item.isNote
                              ? Colors.blue.withValues(alpha: 0.2)
                              : Colors.green.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.typeDisplayName,
                          style: TextStyle(
                            color: item.isNote ? Colors.blue : Colors.green,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        item.subject,
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Price
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.accentColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${item.priceLP} LP',
                style: TextStyle(
                  color: AppTheme.accentColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyItemsState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 64,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No Published Items',
            style: TextStyle(
              color: context.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Publish some notes or decks first to create bundles',
            style: TextStyle(
              color: context.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to publish screen
            },
            icon: const Icon(Icons.add),
            label: const Text('Publish Content'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
            ),
          ),
        ],
      ),
    );
  }

  // STEP 2: Bundle Type
  Widget _buildBundleTypeStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepTitle(
            '🎯 Choose Bundle Type',
            'Select how you want to structure your bundle discount.',
          ),
          const SizedBox(height: 24),
          _buildBundleTypeOption(
            type: BundleType.fixedDiscount,
            icon: Icons.percent,
            title: 'Percentage Discount',
            description: 'Apply a fixed percentage off the total price',
            example: 'e.g., 20% off all items',
            color: Colors.blue,
          ),
          _buildBundleTypeOption(
            type: BundleType.fixedPrice,
            icon: Icons.attach_money,
            title: 'Fixed Price',
            description: 'Set a specific LP price for the entire bundle',
            example: 'e.g., Get all 5 items for 500 LP',
            color: Colors.green,
          ),
          _buildBundleTypeOption(
            type: BundleType.flashSale,
            icon: Icons.flash_on,
            title: 'Flash Sale',
            description: 'Limited-time deep discount to drive urgency',
            example: 'e.g., 50% off for 24 hours',
            color: Colors.orange,
          ),
          _buildBundleTypeOption(
            type: BundleType.buyXGetY,
            icon: Icons.card_giftcard,
            title: 'Buy X Get Y Free',
            description: 'Buy some items, get others free',
            example: 'e.g., Buy 2 Get 1 Free',
            color: Colors.purple,
          ),
          _buildBundleTypeOption(
            type: BundleType.subjectBundle,
            icon: Icons.school,
            title: 'Subject Bundle',
            description: 'Group items by subject for focused learning',
            example: 'e.g., Complete Math Package',
            color: Colors.teal,
          ),
        ],
      ),
    );
  }

  Widget _buildBundleTypeOption({
    required BundleType type,
    required IconData icon,
    required String title,
    required String description,
    required String example,
    required Color color,
  }) {
    final isSelected = _selectedType == type;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () {
          _haptics.selectionClick();
          setState(() {
            _selectedType = type;
            _calculatePricing();
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isSelected
                  ? [
                      color.withValues(alpha: 0.3),
                      color.withValues(alpha: 0.15),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.04),
                    ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? color.withValues(alpha: 0.6)
                  : Colors.white.withValues(alpha: 0.1),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      example,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isSelected
                      ? LinearGradient(
                          colors: [color, color.withValues(alpha: 0.7)])
                      : null,
                  border: Border.all(
                    color: isSelected
                        ? Colors.transparent
                        : Colors.white.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // STEP 3: Pricing
  Widget _buildPricingStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepTitle(
            '💰 Set Your Pricing',
            'Configure the discount or price for your bundle.',
          ),
          const SizedBox(height: 24),

          // Pricing input based on type
          if (_selectedType == BundleType.fixedPrice) ...[
            _buildPricingInputCard(
              title: 'Bundle Price',
              controller: _fixedPriceController,
              suffix: 'LP',
              hint: 'Enter fixed price',
              icon: Icons.attach_money,
            ),
          ] else ...[
            _buildPricingInputCard(
              title: 'Discount Percentage',
              controller: _discountController,
              suffix: '%',
              hint: '20',
              icon: Icons.percent,
            ),
          ],

          const SizedBox(height: 32),

          // Pricing summary
          _buildPricingSummary(),
        ],
      ),
    );
  }

  Widget _buildPricingInputCard({
    required String title,
    required TextEditingController controller,
    required String suffix,
    required String hint,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.accentColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: TextStyle(
              color: context.textPrimary,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.3),
              ),
              suffixText: suffix,
              suffixStyle: TextStyle(
                color: AppTheme.accentColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppTheme.accentColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppTheme.accentColor, width: 2),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
            ),
            onChanged: (_) => _calculatePricing(),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingSummary() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.successColor.withValues(alpha: 0.2),
            AppTheme.successColor.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.successColor.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Original Price',
                style: TextStyle(color: context.textSecondary),
              ),
              Text(
                '$_originalTotal LP',
                style: TextStyle(
                  color: context.textSecondary,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white24),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bundle Price',
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$_bundlePrice LP',
                style: TextStyle(
                  color: AppTheme.successColor,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.successColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Buyers save ${_originalTotal - _bundlePrice} LP ($_savingsPercent% OFF)',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // STEP 4: Details
  Widget _buildDetailsStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepTitle(
            '✏️ Bundle Details',
            'Give your bundle a catchy title and description.',
          ),
          const SizedBox(height: 24),

          // Title
          TextField(
            controller: _titleController,
            style: TextStyle(color: context.textPrimary),
            decoration: InputDecoration(
              labelText: 'Bundle Title',
              labelStyle: TextStyle(color: context.textSecondary),
              hintText: 'e.g., Complete Math Mastery Bundle',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppTheme.accentColor, width: 2),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
            ),
          ),
          const SizedBox(height: 20),

          // Description
          TextField(
            controller: _descriptionController,
            style: TextStyle(color: context.textPrimary),
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Description',
              labelStyle: TextStyle(color: context.textSecondary),
              hintText:
                  'Describe what\'s included and why buyers should get this bundle...',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppTheme.accentColor, width: 2),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
            ),
          ),
          const SizedBox(height: 32),

          // Optional: Schedule
          _buildOptionalSection(
            title: 'Schedule (Optional)',
            icon: Icons.schedule,
            child: Column(
              children: [
                _buildDatePicker(
                  label: 'Start Date',
                  date: _startDate,
                  onSelect: (date) => setState(() => _startDate = date),
                ),
                const SizedBox(height: 12),
                _buildDatePicker(
                  label: 'End Date',
                  date: _endDate,
                  onSelect: (date) => setState(() => _endDate = date),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDatePicker({
    required String label,
    required DateTime? date,
    required Function(DateTime) onSelect,
  }) {
    return GestureDetector(
      onTap: () async {
        final selected = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (selected != null) {
          onSelect(selected);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, color: context.textSecondary, size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(color: context.textSecondary),
            ),
            const Spacer(),
            Text(
              date != null
                  ? '${date.day}/${date.month}/${date.year}'
                  : 'Not set',
              style: TextStyle(
                color:
                    date != null ? AppTheme.accentColor : context.textSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionalSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: context.textSecondary),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: context.textSecondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  // STEP 5: Review
  Widget _buildReviewStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepTitle(
            '🎉 Review Your Bundle',
            'Make sure everything looks good before publishing.',
          ),
          const SizedBox(height: 24),

          // Bundle preview card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.accentColor.withValues(alpha: 0.2),
                  AppTheme.primaryColor.withValues(alpha: 0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppTheme.accentColor.withValues(alpha: 0.4),
                width: 2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Type badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.accentColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getBundleTypeName(_selectedType),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Title
                Text(
                  _titleController.text.isEmpty
                      ? 'Bundle Title'
                      : _titleController.text,
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                // Description
                Text(
                  _descriptionController.text.isEmpty
                      ? 'Bundle description'
                      : _descriptionController.text,
                  style: TextStyle(
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),

                // Pricing
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bundle Price',
                            style: TextStyle(color: context.textSecondary),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                '$_bundlePrice LP',
                                style: TextStyle(
                                  color: AppTheme.accentColor,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '$_originalTotal LP',
                                style: TextStyle(
                                  color: context.textSecondary,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.successColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '$_savingsPercent% OFF',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Items count
                Row(
                  children: [
                    Icon(Icons.inventory_2, color: context.textSecondary),
                    const SizedBox(width: 8),
                    Text(
                      '${_selectedItems.length} items included',
                      style: TextStyle(color: context.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Items list
          Text(
            'Included Items',
            style: TextStyle(
              color: context.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(_selectedItems.length, (index) {
            final item = _selectedItems[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    item.isNote ? Icons.description : Icons.style,
                    color: context.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.title,
                      style: TextStyle(color: context.textPrimary),
                    ),
                  ),
                  Text(
                    '${item.priceLP} LP',
                    style: TextStyle(
                      color: context.textSecondary,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _getBundleTypeName(BundleType type) {
    switch (type) {
      case BundleType.fixedDiscount:
        return '% Discount';
      case BundleType.fixedPrice:
        return 'Fixed Price';
      case BundleType.flashSale:
        return '⚡ Flash Sale';
      case BundleType.buyXGetY:
        return '🎁 Buy X Get Y';
      case BundleType.subjectBundle:
        return '📚 Subject Bundle';
      default:
        return type.name;
    }
  }

  Widget _buildStepTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(
            color: context.textSecondary,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationButtons() {
    final isLastStep = _currentStep == _totalSteps - 1;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          // Back button
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: _previousStep,
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.textPrimary,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Back'),
              ),
            ),

          if (_currentStep > 0) const SizedBox(width: 16),

          // Next / Create button
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _isSubmitting
                  ? null
                  : isLastStep
                      ? _createBundle
                      : _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isLastStep ? AppTheme.successColor : AppTheme.accentColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isLastStep ? 'Create Bundle' : 'Continue',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (!isLastStep) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward, size: 20),
                        ],
                        if (isLastStep) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.check, size: 20),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _showExitConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A2137),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Discard Bundle?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Your progress will be lost. Are you sure?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep Editing'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text(
              'Discard',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
