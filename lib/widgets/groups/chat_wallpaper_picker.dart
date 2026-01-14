import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';

/// WhatsApp-style chat wallpaper picker
/// Supports solid colors, gradients, patterns, and custom images
class ChatWallpaperPicker extends StatefulWidget {
  final String? currentWallpaper;
  final Color? currentColor;
  final Function(String? wallpaperUrl, Color? solidColor, List<Color>? gradient)
      onWallpaperSelected;
  final VoidCallback? onDismiss;

  const ChatWallpaperPicker({
    super.key,
    this.currentWallpaper,
    this.currentColor,
    required this.onWallpaperSelected,
    this.onDismiss,
  });

  @override
  State<ChatWallpaperPicker> createState() => _ChatWallpaperPickerState();
}

class _ChatWallpaperPickerState extends State<ChatWallpaperPicker>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedColorIndex = -1;
  int _selectedGradientIndex = -1;
  int _selectedPatternIndex = -1;
  File? _customImage;
  bool _isDimmed = false;
  double _dimLevel = 0.3;

  // Predefined solid colors (WhatsApp style)
  static const List<Color> solidColors = [
    Color(0xFF075E54), // WhatsApp teal
    Color(0xFF128C7E), // WhatsApp green
    Color(0xFF25D366), // WhatsApp light green
    Color(0xFF34B7F1), // WhatsApp blue
    Color(0xFFECE5DD), // WhatsApp beige
    Color(0xFF1F2C34), // Dark blue-grey
    Color(0xFF0D1418), // Near black
    Color(0xFF2D4A5E), // Blue-grey
    Color(0xFF4A3728), // Brown
    Color(0xFF1E3A2F), // Forest green
    Color(0xFF3D2645), // Purple
    Color(0xFF4A1942), // Maroon
    Color(0xFF0F4C5C), // Deep teal
    Color(0xFF5C4033), // Coffee
    Color(0xFF2C3E50), // Midnight blue
    Color(0xFF1A1A2E), // Dark navy
    Color(0xFF16213E), // Navy
    Color(0xFF0F3460), // Royal blue
    Color(0xFFE94560), // Coral pink
    Color(0xFF533483), // Purple
  ];

  // Predefined gradients
  static const List<List<Color>> gradients = [
    [Color(0xFF667eea), Color(0xFF764ba2)], // Purple-violet
    [Color(0xFF11998e), Color(0xFF38ef7d)], // Green
    [Color(0xFFfc5c7d), Color(0xFF6a82fb)], // Pink-blue
    [Color(0xFF4568DC), Color(0xFFB06AB3)], // Blue-purple
    [Color(0xFFf093fb), Color(0xFFf5576c)], // Pink
    [Color(0xFF4facfe), Color(0xFF00f2fe)], // Cyan
    [Color(0xFF43e97b), Color(0xFF38f9d7)], // Mint
    [Color(0xFFfa709a), Color(0xFFfee140)], // Sunset
    [Color(0xFF30cfd0), Color(0xFF330867)], // Ocean
    [Color(0xFFa8edea), Color(0xFFfed6e3)], // Pastel
    [Color(0xFF5ee7df), Color(0xFFb490ca)], // Aqua-lavender
    [Color(0xFFd299c2), Color(0xFFfef9d7)], // Rose-cream
    [Color(0xFF89f7fe), Color(0xFF66a6ff)], // Sky
    [Color(0xFFf6d365), Color(0xFFfda085)], // Peach
    [Color(0xFFffecd2), Color(0xFFfcb69f)], // Warm
    [Color(0xFF667eea), Color(0xFF764ba2)], // Cool
  ];

  // Pattern assets bundled with the app for offline availability
  // Custom patterns uploaded by users would be stored in Firebase Storage
  static const List<String> patternAssets = [
    'assets/patterns/doodle_light.png',
    'assets/patterns/doodle_dark.png',
    'assets/patterns/geometric.png',
    'assets/patterns/floral.png',
    'assets/patterns/abstract.png',
    'assets/patterns/minimal.png',
    'assets/patterns/bubbles.png',
    'assets/patterns/waves.png',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickCustomImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _customImage = File(pickedFile.path);
          _selectedColorIndex = -1;
          _selectedGradientIndex = -1;
          _selectedPatternIndex = -1;
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  void _selectColor(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedColorIndex = index;
      _selectedGradientIndex = -1;
      _selectedPatternIndex = -1;
      _customImage = null;
    });
  }

  void _selectGradient(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedGradientIndex = index;
      _selectedColorIndex = -1;
      _selectedPatternIndex = -1;
      _customImage = null;
    });
  }

  void _selectPattern(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPatternIndex = index;
      _selectedColorIndex = -1;
      _selectedGradientIndex = -1;
      _customImage = null;
    });
  }

  void _applySelection() {
    HapticFeedback.mediumImpact();

    if (_selectedColorIndex >= 0) {
      widget.onWallpaperSelected(null, solidColors[_selectedColorIndex], null);
    } else if (_selectedGradientIndex >= 0) {
      widget.onWallpaperSelected(null, null, gradients[_selectedGradientIndex]);
    } else if (_selectedPatternIndex >= 0) {
      widget.onWallpaperSelected(
          patternAssets[_selectedPatternIndex], null, null);
    } else if (_customImage != null) {
      widget.onWallpaperSelected(_customImage!.path, null, null);
    }

    widget.onDismiss?.call();
  }

  void _resetToDefault() {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedColorIndex = -1;
      _selectedGradientIndex = -1;
      _selectedPatternIndex = -1;
      _customImage = null;
    });
    widget.onWallpaperSelected(null, null, null);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade700,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => widget.onDismiss?.call(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                const Text(
                  'Chat Wallpaper',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: _applySelection,
                  child: const Text(
                    'Apply',
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Preview
          _buildPreview(),

          // Tab bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade800,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(10),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.grey,
              labelStyle:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              tabs: const [
                Tab(text: 'Solid'),
                Tab(text: 'Gradient'),
                Tab(text: 'Pattern'),
                Tab(text: 'Custom'),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSolidColorsTab(),
                _buildGradientsTab(),
                _buildPatternsTab(),
                _buildCustomTab(),
              ],
            ),
          ),

          // Dim option
          _buildDimOption(),

          // Reset button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _resetToDefault,
                  icon: const Icon(Icons.refresh, color: Colors.white70),
                  label: const Text(
                    'Reset to Default',
                    style: TextStyle(color: Colors.white70),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.grey),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    return Container(
      margin: const EdgeInsets.all(16),
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Wallpaper preview
            _buildWallpaperPreview(),

            // Dim overlay
            if (_isDimmed)
              Container(
                color: Colors.black.withValues(alpha: _dimLevel),
              ),

            // Sample messages
            _buildSampleMessages(),
          ],
        ),
      ),
    );
  }

  Widget _buildWallpaperPreview() {
    if (_customImage != null) {
      return Image.file(
        _customImage!,
        fit: BoxFit.cover,
      );
    }

    if (_selectedColorIndex >= 0) {
      return Container(
        color: solidColors[_selectedColorIndex],
      );
    }

    if (_selectedGradientIndex >= 0) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradients[_selectedGradientIndex],
          ),
        ),
      );
    }

    if (_selectedPatternIndex >= 0) {
      return Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(patternAssets[_selectedPatternIndex]),
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    // Default wallpaper
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.grey.shade800,
            Colors.grey.shade900,
          ],
        ),
      ),
    );
  }

  Widget _buildSampleMessages() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Incoming message
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Hey! How are you? 👋',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Outgoing message
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF128C7E).withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                "I'm doing great! 🎉",
                style: TextStyle(fontSize: 13, color: Colors.white),
              ),
            ),
          ),
          const Spacer(),
          // Timestamp
          Text(
            'Preview',
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSolidColorsTab() {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: solidColors.length,
      itemBuilder: (context, index) {
        final isSelected = _selectedColorIndex == index;
        return GestureDetector(
          onTap: () => _selectColor(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: solidColors[index],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? Colors.white : Colors.transparent,
                width: 3,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: solidColors[index].withValues(alpha: 0.5),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 24)
                : null,
          ),
        );
      },
    );
  }

  Widget _buildGradientsTab() {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: gradients.length,
      itemBuilder: (context, index) {
        final isSelected = _selectedGradientIndex == index;
        return GestureDetector(
          onTap: () => _selectGradient(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradients[index],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? Colors.white : Colors.transparent,
                width: 3,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: gradients[index][0].withValues(alpha: 0.5),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 24)
                : null,
          ),
        );
      },
    );
  }

  Widget _buildPatternsTab() {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: patternAssets.length,
      itemBuilder: (context, index) {
        final isSelected = _selectedPatternIndex == index;
        return GestureDetector(
          onTap: () => _selectPattern(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? Colors.blue : Colors.grey.shade700,
                width: isSelected ? 3 : 1,
              ),
              image: DecorationImage(
                image: AssetImage(patternAssets[index]),
                fit: BoxFit.cover,
                onError: (exception, stackTrace) {},
              ),
            ),
            child: Stack(
              children: [
                // Placeholder if asset doesn't exist
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade800,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Icon(
                      _getPatternIcon(index),
                      color: Colors.grey.shade600,
                      size: 32,
                    ),
                  ),
                ),
                if (isSelected)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Icon(Icons.check, color: Colors.white, size: 32),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _getPatternIcon(int index) {
    switch (index) {
      case 0:
        return Icons.draw_outlined;
      case 1:
        return Icons.dark_mode_outlined;
      case 2:
        return Icons.grid_4x4;
      case 3:
        return Icons.local_florist_outlined;
      case 4:
        return Icons.blur_on;
      case 5:
        return Icons.remove;
      case 6:
        return Icons.bubble_chart_outlined;
      case 7:
        return Icons.waves;
      default:
        return Icons.pattern;
    }
  }

  Widget _buildCustomTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Custom image preview or picker
          Expanded(
            child: GestureDetector(
              onTap: _pickCustomImage,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade800,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.grey.shade700,
                    width: 2,
                    style: BorderStyle.solid,
                  ),
                ),
                child: _customImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(
                              _customImage!,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _customImage = null;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade700,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.add_photo_alternate_outlined,
                              color: Colors.white,
                              size: 48,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Choose from Gallery',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tap to select a custom wallpaper',
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Tips
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  color: Colors.blue.shade300,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'For best results, use images with 1080x1920 resolution or higher',
                    style: TextStyle(
                      color: Colors.blue.shade200,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDimOption() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Dim Wallpaper',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
              Switch(
                value: _isDimmed,
                onChanged: (value) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _isDimmed = value;
                  });
                },
                activeColor: Colors.blue,
              ),
            ],
          ),
          if (_isDimmed) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.brightness_low, color: Colors.grey, size: 20),
                Expanded(
                  child: Slider(
                    value: _dimLevel,
                    min: 0.1,
                    max: 0.7,
                    onChanged: (value) {
                      setState(() {
                        _dimLevel = value;
                      });
                    },
                    activeColor: Colors.blue,
                    inactiveColor: Colors.grey.shade700,
                  ),
                ),
                const Icon(Icons.brightness_high, color: Colors.grey, size: 20),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Compact wallpaper preview widget for settings
class WallpaperPreviewTile extends StatelessWidget {
  final String? wallpaperUrl;
  final Color? solidColor;
  final List<Color>? gradient;
  final VoidCallback onTap;

  const WallpaperPreviewTile({
    super.key,
    this.wallpaperUrl,
    this.solidColor,
    this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 80,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade700),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Row(
            children: [
              // Preview
              AspectRatio(
                aspectRatio: 9 / 16,
                child: _buildPreview(),
              ),

              // Info
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Chat Wallpaper',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getWallpaperType(),
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Arrow
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Icon(
                  Icons.chevron_right,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview() {
    if (wallpaperUrl != null) {
      if (wallpaperUrl!.startsWith('http')) {
        return CachedNetworkImage(
          imageUrl: wallpaperUrl!,
          fit: BoxFit.cover,
        );
      } else if (wallpaperUrl!.startsWith('assets/')) {
        return Image.asset(
          wallpaperUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildDefaultPreview(),
        );
      } else {
        return Image.file(
          File(wallpaperUrl!),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildDefaultPreview(),
        );
      }
    }

    if (solidColor != null) {
      return Container(color: solidColor);
    }

    if (gradient != null) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient!,
          ),
        ),
      );
    }

    return _buildDefaultPreview();
  }

  Widget _buildDefaultPreview() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.grey.shade800,
            Colors.grey.shade900,
          ],
        ),
      ),
    );
  }

  String _getWallpaperType() {
    if (wallpaperUrl != null) {
      if (wallpaperUrl!.startsWith('assets/patterns')) {
        return 'Pattern';
      }
      return 'Custom Image';
    }
    if (solidColor != null) return 'Solid Color';
    if (gradient != null) return 'Gradient';
    return 'Default';
  }
}

/// Helper to show wallpaper picker as bottom sheet
void showWallpaperPicker({
  required BuildContext context,
  String? currentWallpaper,
  Color? currentColor,
  required Function(String?, Color?, List<Color>?) onWallpaperSelected,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => ChatWallpaperPicker(
      currentWallpaper: currentWallpaper,
      currentColor: currentColor,
      onWallpaperSelected: onWallpaperSelected,
      onDismiss: () => Navigator.pop(context),
    ),
  );
}
