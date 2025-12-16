import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Occlusion region on an image
class OcclusionRegion {
  final String id;
  final double x; // 0-1 relative to image width
  final double y; // 0-1 relative to image height
  final double width; // 0-1 relative to image width
  final double height; // 0-1 relative to image height
  final String? label;
  final String? hint;
  final int groupIndex; // For grouped reveals (c1, c2, etc.)

  const OcclusionRegion({
    required this.id,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.label,
    this.hint,
    this.groupIndex = 1,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'label': label,
        'hint': hint,
        'groupIndex': groupIndex,
      };

  factory OcclusionRegion.fromMap(Map<String, dynamic> map) => OcclusionRegion(
        id: map['id'] ?? '',
        x: (map['x'] ?? 0).toDouble(),
        y: (map['y'] ?? 0).toDouble(),
        width: (map['width'] ?? 0.1).toDouble(),
        height: (map['height'] ?? 0.1).toDouble(),
        label: map['label'],
        hint: map['hint'],
        groupIndex: map['groupIndex'] ?? 1,
      );

  /// Parse JSON list of occlusion regions
  static List<OcclusionRegion> parseRegions(String? json) {
    if (json == null || json.isEmpty) return [];
    try {
      final list = jsonDecode(json) as List;
      return list.map((e) => OcclusionRegion.fromMap(e)).toList();
    } catch (e) {
      return [];
    }
  }

  /// Serialize regions to JSON
  static String serializeRegions(List<OcclusionRegion> regions) {
    return jsonEncode(regions.map((r) => r.toMap()).toList());
  }
}

/// Widget for displaying images with occlusion regions
///
/// Features:
/// - Show/hide individual regions
/// - Group-based reveals (c1, c2, etc.)
/// - Tap to reveal
/// - Hint display on hover/long-press
class ImageOcclusionWidget extends StatefulWidget {
  final String? base64Image;
  final Uint8List? imageBytes;
  final String? imageUrl;
  final List<OcclusionRegion> regions;
  final Set<int> revealedGroups;
  final bool revealAll;
  final void Function(int groupIndex)? onRegionTapped;
  final Color occlusionColor;
  final double borderRadius;

  const ImageOcclusionWidget({
    super.key,
    this.base64Image,
    this.imageBytes,
    this.imageUrl,
    required this.regions,
    this.revealedGroups = const {},
    this.revealAll = false,
    this.onRegionTapped,
    this.occlusionColor = Colors.blue,
    this.borderRadius = 4,
  });

  @override
  State<ImageOcclusionWidget> createState() => _ImageOcclusionWidgetState();
}

class _ImageOcclusionWidgetState extends State<ImageOcclusionWidget> {
  Uint8List? _imageBytes;
  int? _hoveredGroup;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(ImageOcclusionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.base64Image != oldWidget.base64Image ||
        widget.imageBytes != oldWidget.imageBytes ||
        widget.imageUrl != oldWidget.imageUrl) {
      _loadImage();
    }
  }

  void _loadImage() {
    if (widget.imageBytes != null) {
      _imageBytes = widget.imageBytes;
    } else if (widget.base64Image != null && widget.base64Image!.isNotEmpty) {
      try {
        _imageBytes = base64Decode(widget.base64Image!);
      } catch (e) {
        _imageBytes = null;
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_imageBytes == null && widget.imageUrl == null) {
      return _buildNoImage();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            // Base image
            _buildImage(constraints),

            // Occlusion overlays
            ...widget.regions.map((region) => _buildOcclusionOverlay(
                  region,
                  constraints,
                )),
          ],
        );
      },
    );
  }

  Widget _buildNoImage() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_not_supported,
                size: 48, color: AppTheme.textSecondary),
            const SizedBox(height: 8),
            Text(
              'No image available',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(BoxConstraints constraints) {
    if (_imageBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        child: Image.memory(
          _imageBytes!,
          fit: BoxFit.contain,
          width: constraints.maxWidth,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (frame == null) {
              return SizedBox(
                height: 200,
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryColor,
                  ),
                ),
              );
            }
            return child;
          },
        ),
      );
    } else if (widget.imageUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        child: Image.network(
          widget.imageUrl!,
          fit: BoxFit.contain,
          width: constraints.maxWidth,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return SizedBox(
              height: 200,
              child: Center(
                child: CircularProgressIndicator(
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                      : null,
                  color: AppTheme.primaryColor,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) => _buildNoImage(),
        ),
      );
    }

    return _buildNoImage();
  }

  Widget _buildOcclusionOverlay(
    OcclusionRegion region,
    BoxConstraints constraints,
  ) {
    // Estimate image display size (assuming 4:3 aspect ratio if unknown)
    final imageWidth = constraints.maxWidth;
    final imageHeight =
        constraints.maxHeight > 0 ? constraints.maxHeight : imageWidth * 0.75;

    final left = region.x * imageWidth;
    final top = region.y * imageHeight;
    final width = region.width * imageWidth;
    final height = region.height * imageHeight;

    final isRevealed =
        widget.revealAll || widget.revealedGroups.contains(region.groupIndex);
    final isHovered = _hoveredGroup == region.groupIndex;

    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hoveredGroup = region.groupIndex),
        onExit: (_) => setState(() => _hoveredGroup = null),
        child: GestureDetector(
          onTap: () => widget.onRegionTapped?.call(region.groupIndex),
          onLongPress: () => _showHint(region),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: isRevealed
                  ? Colors.transparent
                  : isHovered
                      ? widget.occlusionColor.withOpacity(0.7)
                      : widget.occlusionColor.withOpacity(0.9),
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(
                color: isRevealed
                    ? Colors.green.withOpacity(0.5)
                    : widget.occlusionColor,
                width: 2,
              ),
              boxShadow: isRevealed
                  ? null
                  : [
                      BoxShadow(
                        color: widget.occlusionColor.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: isRevealed
                ? null
                : Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'c${region.groupIndex}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        if (isHovered && region.hint != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            region.hint!,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (isHovered && region.hint == null)
                          const Icon(
                            Icons.touch_app,
                            color: Colors.white70,
                            size: 16,
                          ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  void _showHint(OcclusionRegion region) {
    if (region.hint == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('💡 Hint: ${region.hint}'),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.primaryColor.withOpacity(0.9),
      ),
    );
  }
}

/// Widget for creating occlusion regions on an image
class ImageOcclusionEditor extends StatefulWidget {
  final String? base64Image;
  final Uint8List? imageBytes;
  final List<OcclusionRegion> initialRegions;
  final void Function(List<OcclusionRegion> regions) onRegionsChanged;

  const ImageOcclusionEditor({
    super.key,
    this.base64Image,
    this.imageBytes,
    this.initialRegions = const [],
    required this.onRegionsChanged,
  });

  @override
  State<ImageOcclusionEditor> createState() => _ImageOcclusionEditorState();
}

class _ImageOcclusionEditorState extends State<ImageOcclusionEditor> {
  late List<OcclusionRegion> _regions;
  Uint8List? _imageBytes;
  Offset? _dragStart;
  Offset? _dragEnd;
  int _nextGroupIndex = 1;
  bool _isDrawing = false;

  @override
  void initState() {
    super.initState();
    _regions = List.from(widget.initialRegions);
    _loadImage();

    if (_regions.isNotEmpty) {
      _nextGroupIndex =
          _regions.map((r) => r.groupIndex).reduce((a, b) => a > b ? a : b) + 1;
    }
  }

  void _loadImage() {
    if (widget.imageBytes != null) {
      _imageBytes = widget.imageBytes;
    } else if (widget.base64Image != null && widget.base64Image!.isNotEmpty) {
      try {
        _imageBytes = base64Decode(widget.base64Image!);
      } catch (e) {
        _imageBytes = null;
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Toolbar
        Row(
          children: [
            Text(
              'Draw occlusion regions',
              style: AppTheme.labelLarge,
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.undo),
              onPressed: _regions.isNotEmpty ? _undoLastRegion : null,
              tooltip: 'Undo last region',
            ),
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: _regions.isNotEmpty ? _clearAllRegions : null,
              tooltip: 'Clear all regions',
            ),
          ],
        ),

        const SizedBox(height: 8),

        // Image with drawing canvas
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                onPanStart: (details) => _onPanStart(details, constraints),
                onPanUpdate: (details) => _onPanUpdate(details, constraints),
                onPanEnd: (_) => _onPanEnd(constraints),
                child: Stack(
                  children: [
                    // Image
                    if (_imageBytes != null)
                      Image.memory(
                        _imageBytes!,
                        fit: BoxFit.contain,
                        width: constraints.maxWidth,
                      )
                    else
                      Container(
                        color: AppTheme.surfaceColor,
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                        child: const Center(
                          child: Text('No image loaded'),
                        ),
                      ),

                    // Existing regions
                    ..._regions.map((region) => _buildRegionOverlay(
                          region,
                          constraints,
                        )),

                    // Drawing preview
                    if (_isDrawing && _dragStart != null && _dragEnd != null)
                      _buildDrawingPreview(constraints),
                  ],
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 8),

        // Region count
        Text(
          '${_regions.length} region${_regions.length == 1 ? '' : 's'} defined',
          style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _buildRegionOverlay(
      OcclusionRegion region, BoxConstraints constraints) {
    final imageWidth = constraints.maxWidth;
    final imageHeight =
        constraints.maxHeight > 0 ? constraints.maxHeight : imageWidth * 0.75;

    return Positioned(
      left: region.x * imageWidth,
      top: region.y * imageHeight,
      width: region.width * imageWidth,
      height: region.height * imageHeight,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.blue.withOpacity(0.5),
          border: Border.all(color: Colors.blue, width: 2),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Center(
          child: Text(
            'c${region.groupIndex}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawingPreview(BoxConstraints constraints) {
    final left = _dragStart!.dx.clamp(0.0, constraints.maxWidth);
    final top = _dragStart!.dy.clamp(0.0, constraints.maxHeight);
    final right = _dragEnd!.dx.clamp(0.0, constraints.maxWidth);
    final bottom = _dragEnd!.dy.clamp(0.0, constraints.maxHeight);

    return Positioned(
      left: left < right ? left : right,
      top: top < bottom ? top : bottom,
      width: (right - left).abs(),
      height: (bottom - top).abs(),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.blue.withOpacity(0.3),
          border: Border.all(color: Colors.blue, width: 2),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  void _onPanStart(DragStartDetails details, BoxConstraints constraints) {
    setState(() {
      _isDrawing = true;
      _dragStart = details.localPosition;
      _dragEnd = details.localPosition;
    });
  }

  void _onPanUpdate(DragUpdateDetails details, BoxConstraints constraints) {
    setState(() {
      _dragEnd = details.localPosition;
    });
  }

  void _onPanEnd(BoxConstraints constraints) {
    if (_dragStart == null || _dragEnd == null) {
      setState(() => _isDrawing = false);
      return;
    }

    final imageWidth = constraints.maxWidth;
    final imageHeight =
        constraints.maxHeight > 0 ? constraints.maxHeight : imageWidth * 0.75;

    final left = (_dragStart!.dx < _dragEnd!.dx ? _dragStart!.dx : _dragEnd!.dx)
        .clamp(0.0, imageWidth);
    final top = (_dragStart!.dy < _dragEnd!.dy ? _dragStart!.dy : _dragEnd!.dy)
        .clamp(0.0, imageHeight);
    final width = (_dragEnd!.dx - _dragStart!.dx).abs();
    final height = (_dragEnd!.dy - _dragStart!.dy).abs();

    // Minimum size check
    if (width > 10 && height > 10) {
      final newRegion = OcclusionRegion(
        id: 'region_${DateTime.now().millisecondsSinceEpoch}',
        x: left / imageWidth,
        y: top / imageHeight,
        width: width / imageWidth,
        height: height / imageHeight,
        groupIndex: _nextGroupIndex++,
      );

      setState(() {
        _regions.add(newRegion);
      });

      widget.onRegionsChanged(_regions);
    }

    setState(() {
      _isDrawing = false;
      _dragStart = null;
      _dragEnd = null;
    });
  }

  void _undoLastRegion() {
    if (_regions.isNotEmpty) {
      setState(() {
        _regions.removeLast();
      });
      widget.onRegionsChanged(_regions);
    }
  }

  void _clearAllRegions() {
    setState(() {
      _regions.clear();
      _nextGroupIndex = 1;
    });
    widget.onRegionsChanged(_regions);
  }
}
