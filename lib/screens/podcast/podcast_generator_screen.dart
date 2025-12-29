import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../models/podcast/podcast.dart';
import '../../services/podcast/podcast_service.dart';
import '../../utils/logger.dart';
import '../../navigation/app_router.dart';
import '../../widgets/common/glassmorphic_background.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';

class PodcastGeneratorScreen extends StatefulWidget {
  const PodcastGeneratorScreen({super.key});

  @override
  State<PodcastGeneratorScreen> createState() => _PodcastGeneratorScreenState();
}

class _PodcastGeneratorScreenState extends State<PodcastGeneratorScreen>
    with SingleTickerProviderStateMixin {
  final PodcastService _podcastService = PodcastService();

  // Input type selection (0=File, 1=YouTube, 2=Web)
  int _selectedInputType = 0;

  // File upload state
  File? _selectedFile;
  String? _fileName;
  int? _fileSize;

  // YouTube URL state
  final TextEditingController _youtubeController = TextEditingController();
  String? _youtubeUrl;

  // Web URL state
  final TextEditingController _webController = TextEditingController();
  String? _webUrl;

  PodcastQuality _selectedQuality = PodcastQuality.standard;
  PodcastLength _selectedLength = PodcastLength.average;
  bool _isUploading = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _youtubeController.dispose();
    _webController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          // Documents
          'pdf', 'txt',
          // Audio files
          'mp3', 'wav', 'm4a', 'flac',
          // Subtitle files
          'srt', 'vtt',
          // Image files
          'jpg', 'jpeg', 'png',
        ],
        withData: false,
        withReadStream: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedFile = File(result.files.single.path!);
          _fileName = result.files.single.name;
          _fileSize = result.files.single.size;
        });

        Logger.info('Document selected: $_fileName');
      }
    } catch (e) {
      Logger.error('Error picking document', null, e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting file: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _generatePodcast() async {
    // Validate input based on selected type
    String? documentUrl;
    String? documentName;

    try {
      switch (_selectedInputType) {
        case 0: // File Upload
          if (_selectedFile == null || _fileName == null) {
            _showError('Please select a file first');
            return;
          }

          setState(() => _isUploading = true);

          // Upload document
          documentUrl = await _podcastService.uploadDocument(
            _selectedFile!,
            _fileName!,
          );
          documentName = _fileName!;
          break;

        case 1: // YouTube URL
          if (_youtubeUrl == null || _youtubeUrl!.trim().isEmpty) {
            _showError('Please enter a YouTube URL');
            return;
          }

          if (!_youtubeUrl!.contains('youtube.com') &&
              !_youtubeUrl!.contains('youtu.be')) {
            _showError('Please enter a valid YouTube URL');
            return;
          }

          setState(() => _isUploading = true);
          documentUrl = _youtubeUrl!.trim();
          documentName = 'YouTube: ${_extractVideoTitle(_youtubeUrl!)}';
          break;

        case 2: // Web URL
          if (_webUrl == null || _webUrl!.trim().isEmpty) {
            _showError('Please enter a web URL');
            return;
          }

          if (!_webUrl!.startsWith('http://') &&
              !_webUrl!.startsWith('https://')) {
            _showError(
                'Please enter a valid URL starting with http:// or https://');
            return;
          }

          setState(() => _isUploading = true);
          documentUrl = _webUrl!.trim();
          documentName = 'Web: ${_extractDomain(_webUrl!)}';
          break;
      }

      // Create podcast
      final podcastId = await _podcastService.createPodcast(
        documentUrl: documentUrl!,
        documentName: documentName!,
        title: documentName.replaceAll(RegExp(r'\.[^.]+$'), ''),
        quality: _selectedQuality,
        length: _selectedLength,
      );

      if (mounted) {
        // Navigate to progress screen to watch generation in real-time
        Navigator.pushNamed(
          context,
          AppRouter.podcastGenerationProgressRoute,
          arguments: {'podcastId': podcastId},
        );
      }
    } catch (e) {
      Logger.error('Error generating podcast', null, e);
      if (mounted) {
        _showError('Error generating podcast: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  String _extractVideoTitle(String url) {
    // Extract video ID from YouTube URL
    final uri = Uri.parse(url);
    if (uri.host.contains('youtube.com')) {
      return uri.queryParameters['v'] ?? 'Video';
    } else if (uri.host.contains('youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.last : 'Video';
    }
    return 'Video';
  }

  String _extractDomain(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.host.replaceFirst('www.', '');
    } catch (e) {
      return 'Article';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassmorphicScrollableScreen(
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.black.withValues(alpha: 0.3),
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.white),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              title: const Text(
                'Create AI Podcast',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              actions: [
                IconButton(
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      AppRouter.podcastLibraryRoute,
                    );
                  },
                  icon: const Icon(
                    Icons.library_music_rounded,
                    color: Colors.white,
                  ),
                  tooltip: 'My Podcasts',
                ),
              ],
            ),
            body: CustomScrollView(
              slivers: [
                // Header
                SliverToBoxAdapter(child: _buildHeader()),

                // Main content
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildDocumentUploadCard(),
                      const SizedBox(height: 16),
                      _buildQualitySelectionCard(),
                      const SizedBox(height: 16),
                      _buildLengthSelectionCard(),
                      const SizedBox(height: 16),
                      _buildCostEstimate(),
                      const SizedBox(height: 24),
                      _buildGenerateButton(),
                      const SizedBox(height: 32),
                      const SizedBox(height: 100), // Space for bottom nav
                    ]),
                  ),
                ),
              ],
            ),
          ),
          // Glassmorphic bottom navigation
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GlassmorphicBottomNav(
              currentRoute: AppRouter.podcastGeneratorRoute,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Animated microphone icon
          ScaleTransition(
            scale: _pulseAnimation,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.3),
                    Colors.white.withValues(alpha: 0.1),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.2),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: const Icon(
                Icons.mic_rounded,
                size: 40,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Title
          const Text(
            'AI Podcast Generator',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              shadows: [
                Shadow(
                  color: Colors.black26,
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Subtitle
          Text(
            'Turn your documents into engaging conversations',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.8),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentUploadCard() {
    return _GlassmorphicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Add Content',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Supports: YouTube, Audio, PDFs, Images, Web articles, Subtitles',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),

          // Input type selector tabs
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildTabButton(
                    icon: Icons.upload_file,
                    label: 'File',
                    index: 0,
                  ),
                ),
                Expanded(
                  child: _buildTabButton(
                    icon: Icons.video_library,
                    label: 'YouTube',
                    index: 1,
                  ),
                ),
                Expanded(
                  child: _buildTabButton(
                    icon: Icons.language,
                    label: 'Web',
                    index: 2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Content based on selected tab
          if (_selectedInputType == 0) ..._buildFileUploadSection(),
          if (_selectedInputType == 1) ..._buildYouTubeSection(),
          if (_selectedInputType == 2) ..._buildWebUrlSection(),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required IconData icon,
    required String label,
    required int index,
  }) {
    final isSelected = _selectedInputType == index;
    return InkWell(
      onTap: () {
        setState(() => _selectedInputType = index);
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildFileUploadSection() {
    if (_selectedFile == null) {
      return [
        InkWell(
          onTap: _pickDocument,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 150,
            decoration: BoxDecoration(
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 2,
                strokeAlign: BorderSide.strokeAlignInside,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.cloud_upload_rounded,
                  size: 48,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tap to upload your file',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'PDF, Audio, Images, or Subtitles',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    } else {
      return [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.description_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _fileName!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(_fileSize! / 1024).toStringAsFixed(1)} KB',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _selectedFile = null;
                    _fileName = null;
                    _fileSize = null;
                  });
                },
                icon: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Colors.red[400]!, Colors.red[700]!],
                    ),
                  ),
                  child: const Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ];
    }
  }

  List<Widget> _buildYouTubeSection() {
    return [
      Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
          ),
        ),
        child: TextField(
          controller: _youtubeController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'https://www.youtube.com/watch?v=...',
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
            ),
            prefixIcon: Icon(
              Icons.video_library,
              color: Colors.white.withValues(alpha: 0.7),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.all(16),
          ),
          onChanged: (value) {
            setState(() => _youtubeUrl = value);
          },
        ),
      ),
      const SizedBox(height: 8),
      Text(
        '💡 Enter any YouTube video URL to generate a podcast',
        style: TextStyle(
          fontSize: 12,
          color: Colors.white.withValues(alpha: 0.6),
        ),
      ),
    ];
  }

  List<Widget> _buildWebUrlSection() {
    return [
      Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
          ),
        ),
        child: TextField(
          controller: _webController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'https://example.com/article',
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
            ),
            prefixIcon: Icon(
              Icons.language,
              color: Colors.white.withValues(alpha: 0.7),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.all(16),
          ),
          onChanged: (value) {
            setState(() => _webUrl = value);
          },
        ),
      ),
      const SizedBox(height: 8),
      Text(
        '💡 Enter any web article URL to generate a podcast',
        style: TextStyle(
          fontSize: 12,
          color: Colors.white.withValues(alpha: 0.6),
        ),
      ),
    ];
  }

  Widget _buildQualitySelectionCard() {
    // Google Cloud TTS Studio voices - Premium quality
    return _GlassmorphicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Voice Quality',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue[600]!, Colors.cyan[600]!],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.white, size: 12),
                    SizedBox(width: 4),
                    Text(
                      'GOOGLE AI',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Google TTS Studio quality option - always selected
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.blue.withValues(alpha: 0.3),
                  Colors.cyan.withValues(alpha: 0.1),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.blue,
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.blue.withValues(alpha: 0.3),
                        Colors.cyan.withValues(alpha: 0.1),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.stars_rounded,
                    color: Colors.blue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ultra-Realistic Studio Voices',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Powered by Google Cloud TTS Studio',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blue[400]!, Colors.cyan[400]!],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'PREMIUM',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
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

  Widget _buildLengthSelectionCard() {
    return _GlassmorphicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Podcast Length',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildLengthOption(
                  length: PodcastLength.short,
                  icon: Icons.timer_rounded,
                  color: const Color(0xFF4CAF50),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildLengthOption(
                  length: PodcastLength.average,
                  icon: Icons.schedule_rounded,
                  color: const Color(0xFF2196F3),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildLengthOption(
                  length: PodcastLength.long,
                  icon: Icons.hourglass_full_rounded,
                  color: const Color(0xFF9C27B0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLengthOption({
    required PodcastLength length,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _selectedLength == length;

    return InkWell(
      onTap: () => setState(() => _selectedLength = length),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.3)
              : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.white.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 24, color: Colors.white),
            const SizedBox(height: 8),
            Text(
              length.displayName.split(' ')[0],
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              length.displayName.split(' ')[1],
              style: TextStyle(
                fontSize: 10,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              length.subtitle,
              style: TextStyle(
                fontSize: 9,
                color: Colors.white.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCostEstimate() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: Colors.white.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 8),
          Text(
            'Free for all users • No charges',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenerateButton() {
    // Check if input is available based on selected type
    bool canGenerate = !_isUploading;

    switch (_selectedInputType) {
      case 0: // File
        canGenerate = canGenerate && _selectedFile != null;
        break;
      case 1: // YouTube
        canGenerate = canGenerate &&
            _youtubeUrl != null &&
            _youtubeUrl!.trim().isNotEmpty;
        break;
      case 2: // Web
        canGenerate =
            canGenerate && _webUrl != null && _webUrl!.trim().isNotEmpty;
        break;
    }

    // Use consistent gradient colors
    const gradientColors = [Color(0xFF7B1FA2), Color(0xFFE91E63)];

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: canGenerate ? _pulseAnimation.value : 1.0,
          child: child,
        );
      },
      child: ElevatedButton(
        onPressed: canGenerate ? _generatePodcast : null,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: canGenerate ? 8 : 0,
        ),
        child: Ink(
          decoration: BoxDecoration(
            gradient:
                canGenerate ? LinearGradient(colors: gradientColors) : null,
            color: canGenerate ? null : Colors.grey.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            height: 60,
            alignment: Alignment.center,
            child: _isUploading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.mic_rounded,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Generate Podcast',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _GlassmorphicCard extends StatelessWidget {
  final Widget child;

  const _GlassmorphicCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
