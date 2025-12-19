import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/marketplace/bundle_discount_service.dart';
import '../../services/backend/user_management_service.dart';
import '../../models/marketplace/bundle_discount.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/logger.dart';

/// Bundle Form Screen
/// Create or edit a bundle discount
class BundleFormScreen extends StatefulWidget {
  final String creatorId;
  final BundleDiscount? bundle; // Null for create, populated for edit

  const BundleFormScreen({
    super.key,
    required this.creatorId,
    this.bundle,
  });

  @override
  State<BundleFormScreen> createState() => _BundleFormScreenState();
}

class _BundleFormScreenState extends State<BundleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final BundleDiscountService _bundleService = BundleDiscountService();
  final UserManagementService _userService = UserManagementService();

  // Form controllers
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _discountPercentController;
  late TextEditingController _fixedPriceController;
  late TextEditingController _maxPurchasesController;
  late TextEditingController _maxPerUserController;

  // Form state
  BundleType _selectedType = BundleType.fixedDiscount;
  List<MarketplaceItem> _selectedItems = [];
  List<MarketplaceItem> _availableItems = [];
  DateTime? _startDate;
  DateTime? _endDate;
  bool _loadingItems = true;

  // Pricing calculation
  int _originalTotal = 0;
  int _bundlePrice = 0;
  int _savingsPercent = 0;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _loadCreatorItems();
  }

  void _initializeControllers() {
    final bundle = widget.bundle;

    _titleController = TextEditingController(text: bundle?.title ?? '');
    _descriptionController =
        TextEditingController(text: bundle?.description ?? '');
    _discountPercentController = TextEditingController(
      text: bundle?.savingsPercent.toString() ?? '20',
    );
    _fixedPriceController = TextEditingController();
    _maxPurchasesController = TextEditingController(
      text: bundle?.maxPurchases?.toString() ?? '',
    );
    _maxPerUserController = TextEditingController(
      text: bundle?.maxPerUser?.toString() ?? '',
    );

    if (bundle != null) {
      _selectedType = bundle.type;
      _startDate = bundle.scheduledStart;
      _endDate = bundle.scheduledEnd;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _discountPercentController.dispose();
    _fixedPriceController.dispose();
    _maxPurchasesController.dispose();
    _maxPerUserController.dispose();
    super.dispose();
  }

  Future<void> _loadCreatorItems() async {
    try {
      setState(() => _loadingItems = true);

      // Load creator's marketplace items
      final querySnapshot = await FirebaseFirestore.instance
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: widget.creatorId)
          .where('status', isEqualTo: 'published')
          .get();

      final items = querySnapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();

      setState(() {
        _availableItems = items;
        _loadingItems = false;
      });

      // If editing, load selected items
      if (widget.bundle != null) {
        await _loadSelectedItems(widget.bundle!.itemIds);
      }
    } catch (e) {
      Logger.error('Error loading creator items: $e');
      setState(() => _loadingItems = false);
    }
  }

  Future<void> _loadSelectedItems(List<String> itemIds) async {
    final selected =
        _availableItems.where((item) => itemIds.contains(item.id)).toList();
    setState(() {
      _selectedItems = selected;
    });
    _calculatePricing();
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

    // Calculate original total
    final total =
        _selectedItems.fold<int>(0, (sum, item) => sum + item.priceLP);

    setState(() {
      _originalTotal = total;

      // Calculate bundle price based on type
      switch (_selectedType) {
        case BundleType.fixedDiscount:
        case BundleType.tieredDiscount:
        case BundleType.flashSale:
        case BundleType.seasonalBundle:
        case BundleType.creatorBundle:
        case BundleType.subjectBundle:
          final discount = int.tryParse(_discountPercentController.text) ?? 20;
          _bundlePrice = (total * (100 - discount) / 100).round();
          _savingsPercent = discount;
          break;

        case BundleType.fixedPrice:
          _bundlePrice = int.tryParse(_fixedPriceController.text) ?? total;
          _savingsPercent =
              total > 0 ? ((total - _bundlePrice) / total * 100).round() : 0;
          break;

        case BundleType.buyXGetY:
          // Simplified: 33% off for buy 2 get 1 free
          _bundlePrice = (total * 0.67).round();
          _savingsPercent = 33;
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.bundle != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Bundle' : 'Create Bundle'),
        actions: [
          if (isEditing)
            TextButton(
              onPressed: _saveAsDraft,
              child: const Text('Save Draft'),
            ),
          TextButton(
            onPressed: _publishBundle,
            child: Text(isEditing ? 'Update' : 'Publish'),
          ),
        ],
      ),
      body: _loadingItems
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Bundle Type Selection
                  _buildSectionTitle('Bundle Type'),
                  _buildBundleTypeSelector(),
                  const SizedBox(height: 24),

                  // Basic Information
                  _buildSectionTitle('Basic Information'),
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Bundle Title *',
                      hintText: 'e.g., Math Mastery Bundle',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value?.isEmpty ?? true ? 'Title is required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description *',
                      hintText: 'Describe what\'s included in this bundle',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                    validator: (value) => value?.isEmpty ?? true
                        ? 'Description is required'
                        : null,
                  ),
                  const SizedBox(height: 24),

                  // Item Selection
                  _buildSectionTitle('Select Items (${_selectedItems.length})'),
                  _buildItemSelector(),
                  const SizedBox(height: 24),

                  // Pricing
                  _buildSectionTitle('Pricing'),
                  _buildPricingSection(),
                  const SizedBox(height: 24),

                  // Schedule (Optional)
                  _buildSectionTitle('Schedule (Optional)'),
                  _buildScheduleSection(),
                  const SizedBox(height: 24),

                  // Limits (Optional)
                  _buildSectionTitle('Purchase Limits (Optional)'),
                  _buildLimitsSection(),
                  const SizedBox(height: 24),

                  // Preview
                  _buildSectionTitle('Preview'),
                  _buildPreviewCard(),
                  const SizedBox(height: 80), // Space for FAB
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildBundleTypeSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: BundleType.values.map((type) {
        final isSelected = _selectedType == type;
        return ChoiceChip(
          label: Text(_getBundleTypeLabel(type)),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              _selectedType = type;
              _calculatePricing();
            });
          },
        );
      }).toList(),
    );
  }

  String _getBundleTypeLabel(BundleType type) {
    switch (type) {
      case BundleType.fixedDiscount:
        return 'Fixed Discount';
      case BundleType.tieredDiscount:
        return 'Tiered Discount';
      case BundleType.buyXGetY:
        return 'Buy X Get Y';
      case BundleType.fixedPrice:
        return 'Fixed Price';
      case BundleType.flashSale:
        return 'Flash Sale';
      case BundleType.seasonalBundle:
        return 'Seasonal';
      case BundleType.creatorBundle:
        return 'Creator Bundle';
      case BundleType.subjectBundle:
        return 'Subject Bundle';
    }
  }

  Widget _buildItemSelector() {
    if (_availableItems.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.inventory_2, size: 48, color: Colors.grey),
              const SizedBox(height: 8),
              const Text(
                'No items available',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () {
                  // Navigate to create item
                },
                child: const Text('Create Item'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Selected items
        if (_selectedItems.isNotEmpty) ...[
          for (var item in _selectedItems) _buildSelectedItemCard(item),
          const SizedBox(height: 16),
        ],

        // Add item button
        OutlinedButton.icon(
          onPressed: _showItemSelectionDialog,
          icon: const Icon(Icons.add),
          label: const Text('Add Items'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedItemCard(MarketplaceItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.blue[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.description),
        ),
        title: Text(item.title),
        subtitle: Text('${item.priceLP} LP'),
        trailing: IconButton(
          icon: const Icon(Icons.remove_circle, color: Colors.red),
          onPressed: () {
            setState(() {
              _selectedItems.remove(item);
              _calculatePricing();
            });
          },
        ),
      ),
    );
  }

  void _showItemSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Items'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _availableItems.length,
            itemBuilder: (context, index) {
              final item = _availableItems[index];
              final isSelected = _selectedItems.contains(item);

              return CheckboxListTile(
                value: isSelected,
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      _selectedItems.add(item);
                    } else {
                      _selectedItems.remove(item);
                    }
                  });
                  Navigator.pop(context);
                  _calculatePricing();
                },
                title: Text(item.title),
                subtitle: Text('${item.priceLP} LP'),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingSection() {
    return Column(
      children: [
        // Discount percentage (for most bundle types)
        if (_selectedType != BundleType.fixedPrice &&
            _selectedType != BundleType.buyXGetY) ...[
          TextFormField(
            controller: _discountPercentController,
            decoration: const InputDecoration(
              labelText: 'Discount Percentage',
              hintText: '20',
              suffixText: '%',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            onChanged: (_) => _calculatePricing(),
            validator: (value) {
              final val = int.tryParse(value ?? '');
              if (val == null) return 'Enter a valid number';
              if (val < 1 || val > 90) return 'Must be between 1-90%';
              return null;
            },
          ),
          const SizedBox(height: 16),
        ],

        // Fixed price (for fixedPrice type)
        if (_selectedType == BundleType.fixedPrice) ...[
          TextFormField(
            controller: _fixedPriceController,
            decoration: const InputDecoration(
              labelText: 'Bundle Price',
              hintText: '1000',
              suffixText: 'LP',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            onChanged: (_) => _calculatePricing(),
            validator: (value) {
              final val = int.tryParse(value ?? '');
              if (val == null) return 'Enter a valid price';
              if (val < 1) return 'Price must be positive';
              return null;
            },
          ),
          const SizedBox(height: 16),
        ],

        // Pricing summary
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Original Total:'),
                  Text(
                    '$_originalTotal LP',
                    style: const TextStyle(
                      decoration: TextDecoration.lineThrough,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Bundle Price:',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '$_bundlePrice LP',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Savings:'),
                  Text(
                    '${_originalTotal - _bundlePrice} LP ($_savingsPercent% OFF)',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleSection() {
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.event),
          title: const Text('Start Date'),
          subtitle: Text(_startDate?.toString() ?? 'Immediately'),
          trailing: const Icon(Icons.edit),
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _startDate ?? DateTime.now(),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (date != null) {
              setState(() => _startDate = date);
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.event_busy),
          title: const Text('End Date'),
          subtitle: Text(_endDate?.toString() ?? 'No expiration'),
          trailing: const Icon(Icons.edit),
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate:
                  _endDate ?? DateTime.now().add(const Duration(days: 30)),
              firstDate: _startDate ?? DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (date != null) {
              setState(() => _endDate = date);
            }
          },
        ),
        if (_startDate != null || _endDate != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ElevatedButton(
              onPressed: () {
                setState(() {
                  _startDate = null;
                  _endDate = null;
                });
              },
              child: const Text('Clear Schedule'),
            ),
          ),
      ],
    );
  }

  Widget _buildLimitsSection() {
    return Column(
      children: [
        TextFormField(
          controller: _maxPurchasesController,
          decoration: const InputDecoration(
            labelText: 'Max Total Purchases',
            hintText: 'Unlimited',
            helperText: 'Total number of times this bundle can be purchased',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
          validator: (value) {
            if (value?.isEmpty ?? true) return null;
            final val = int.tryParse(value!);
            if (val == null || val < 1) return 'Must be positive';
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _maxPerUserController,
          decoration: const InputDecoration(
            labelText: 'Max Purchases Per User',
            hintText: 'Unlimited',
            helperText: 'How many times one user can purchase this bundle',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
          validator: (value) {
            if (value?.isEmpty ?? true) return null;
            final val = int.tryParse(value!);
            if (val == null || val < 1) return 'Must be positive';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildPreviewCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _titleController.text.isEmpty
                  ? 'Bundle Title'
                  : _titleController.text,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _descriptionController.text.isEmpty
                  ? 'Bundle description will appear here'
                  : _descriptionController.text,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Original', style: TextStyle(fontSize: 12)),
                      Text(
                        '$_originalTotal LP',
                        style: const TextStyle(
                          decoration: TextDecoration.lineThrough,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const Icon(Icons.arrow_forward, color: Colors.grey),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Bundle', style: TextStyle(fontSize: 12)),
                      Text(
                        '$_bundlePrice LP',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(20),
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
            Text(
              'Includes ${_selectedItems.length} items',
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveAsDraft() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedItems.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least 2 items')),
      );
      return;
    }

    await _saveBundle(BundleStatus.draft);
  }

  Future<void> _publishBundle() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedItems.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least 2 items')),
      );
      return;
    }

    await _saveBundle(BundleStatus.active);
  }

  Future<void> _saveBundle(BundleStatus status) async {
    try {
      final itemIds = _selectedItems.map((item) => item.id).toList();

      // Create bundle rule based on type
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

      if (widget.bundle == null) {
        // Create new bundle
        // Get creator name from user profile
        final userProfile = await _userService.getUserProfile(widget.creatorId);
        final creatorName = userProfile?['displayName'] ??
            userProfile?['name'] ??
            userProfile?['username'] ??
            'Creator';

        await _bundleService.createBundle(
          creatorId: widget.creatorId,
          creatorName: creatorName,
          title: _titleController.text,
          description: _descriptionController.text,
          type: _selectedType,
          rules: [rule],
          itemIds: itemIds,
          scheduledStart: _startDate,
          scheduledEnd: _endDate,
          maxPurchases: int.tryParse(_maxPurchasesController.text),
          maxPerUser: int.tryParse(_maxPerUserController.text),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                status == BundleStatus.draft
                    ? 'Bundle saved as draft'
                    : 'Bundle published successfully!',
              ),
            ),
          );
          Navigator.pop(context);
        }
      } else {
        // Update existing bundle
        await _bundleService.updateBundle(
          bundleId: widget.bundle!.id,
          title: _titleController.text,
          description: _descriptionController.text,
          scheduledStart: _startDate,
          scheduledEnd: _endDate,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bundle updated successfully!')),
          );
          Navigator.pop(context);
        }
      }
    } catch (e) {
      Logger.error('Error saving bundle: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
}
