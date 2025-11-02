import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../theme/app_theme.dart';
import '../../widgets/common/loading_button.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
// glass_card already imported above; duplicate removed

class ImageAnalysisScreen extends StatefulWidget {
  final File? initialImage;

  const ImageAnalysisScreen({
    super.key,
    this.initialImage,
  });

  @override
  State<ImageAnalysisScreen> createState() => _ImageAnalysisScreenState();
}

class _ImageAnalysisScreenState extends State<ImageAnalysisScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  File? _selectedImage;
  bool _isAnalyzing = false;
  String _analysisResult = '';
  List<String> _extractedText = [];
  Map<String, dynamic> _imageMetadata = {};

  @override
  void initState() {
    super.initState();
    // Initialize with the passed image if available
    if (widget.initialImage != null) {
      _selectedImage = widget.initialImage;
      // Auto-analyze if image was provided
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedImage != null) {
          _analyzeImage();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    // ✅ FIX: Add PopScope to handle back button properly
    return PopScope(
      canPop: !_isAnalyzing,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        // If already popped or not analyzing, do nothing
        if (didPop || !_isAnalyzing) return;

        // If analysis is in progress, show confirmation dialog
        final shouldPop = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Analysis in Progress'),
            content: const Text(
              'Image analysis is currently running. Are you sure you want to go back?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Stay'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Leave'),
              ),
            ],
          ),
        );

        if (shouldPop == true && mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: Text(
            'Image Analysis',
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: Colors.white,
            ),
          ),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          backgroundColor: AppTheme.primaryColor,
          // ✅ FIX: Ensure proper back button handling
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              if (_isAnalyzing) {
                final shouldPop = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Analysis in Progress'),
                    content: const Text(
                      'Image analysis is currently running. Are you sure you want to go back?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Stay'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('Leave'),
                      ),
                    ],
                  ),
                );
                if (shouldPop == true && mounted) {
                  Navigator.of(context).pop();
                }
              } else {
                if (mounted) {
                  Navigator.of(context).pop();
                }
              }
            },
          ),
        ),
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            gradient: gradientProvider.currentGradient,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: AppTheme.spacingXL),
                _buildImageSelectionSection(),
                const SizedBox(height: AppTheme.spacingXL),
                if (_selectedImage != null) ...[
                  _buildImagePreview(),
                  const SizedBox(height: AppTheme.spacingXL),
                  _buildAnalysisSection(),
                ],
                if (_analysisResult.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spacingXL),
                  _buildResultsSection(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AI Image Analysis',
          style: ResponsiveTypography.headline1(context).copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Text(
          'Upload an image to extract text, analyze content, and get AI-powered insights',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }

  Widget _buildImageSelectionSection() {
    return GlassCard(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Image',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickImageFromCamera,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Camera'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    side: const BorderSide(color: AppTheme.primaryColor),
                    minimumSize: const Size(0, 48),
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _pickImageFromGallery,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    minimumSize: const Size(0, 48),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    return GlassCard(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Selected Image',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          Container(
            width: double.infinity,
            height: 300,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              child: Image.file(
                _selectedImage!,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          LoadingButton(
            onPressed: _isAnalyzing ? null : _analyzeImage,
            isLoading: _isAnalyzing,
            text: 'Analyze Image',
            backgroundColor: AppTheme.primaryColor,
            fullWidth: true,
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisSection() {
    return GlassCard(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analysis Features',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          _buildFeatureItem(
            'Text Recognition',
            'Extract text from images using OCR',
            Icons.text_fields,
            () => _extractText(),
          ),
          const SizedBox(height: AppTheme.spacingM),
          _buildFeatureItem(
            'Content Analysis',
            'Analyze image content and objects',
            Icons.analytics,
            () => _analyzeContent(),
          ),
          const SizedBox(height: AppTheme.spacingM),
          _buildFeatureItem(
            'Study Material Detection',
            'Identify educational content',
            Icons.school,
            () => _detectStudyMaterial(),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(
      String title, String description, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusM),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: AppTheme.primaryColor,
              size: 32,
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    description,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey[400],
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Analysis Results',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            if (_extractedText.isNotEmpty) ...[
              _buildTextExtractionResults(),
              const SizedBox(height: AppTheme.spacingL),
            ],
            if (_analysisResult.isNotEmpty) ...[
              _buildAnalysisResults(),
              const SizedBox(height: AppTheme.spacingL),
            ],
            if (_imageMetadata.isNotEmpty) ...[
              _buildMetadataResults(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTextExtractionResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Extracted Text',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTheme.spacingM),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
          ),
          child: Text(
            _extractedText.join('\n'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalysisResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Content Analysis',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTheme.spacingM),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
          ),
          child: Text(
            _analysisResult,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildMetadataResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Image Metadata',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        ..._imageMetadata.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spacingS),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 100,
                  child: Text(
                    '${entry.key}:',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: Text(entry.value.toString()),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      // Check if widget is still mounted after async operation
      if (!mounted) return;

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _analysisResult = '';
          _extractedText = [];
          _imageMetadata = {};
        });
      }
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar('Error accessing camera: ${e.toString()}');
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      // Check if widget is still mounted after async operation
      if (!mounted) return;

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _analysisResult = '';
          _extractedText = [];
          _imageMetadata = {};
        });
      }
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar('Error accessing gallery: ${e.toString()}');
    }
  }

  Future<void> _analyzeImage() async {
    if (_selectedImage == null || !mounted) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      // Simulate AI analysis
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;

      setState(() {
        _analysisResult =
            'This image appears to contain educational content with mathematical equations and diagrams. The content seems to be related to calculus or advanced mathematics.';
        _imageMetadata = {
          'File Size': '${_selectedImage!.lengthSync()} bytes',
          'Dimensions': '1920x1080',
          'Format': 'JPEG',
          'Analysis Confidence': '85%',
        };
      });
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar('Error analyzing image: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  Future<void> _extractText() async {
    if (_selectedImage == null || !mounted) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      // Simulate OCR text extraction
      await Future.delayed(const Duration(seconds: 1));

      if (!mounted) return;

      setState(() {
        _extractedText = [
          'f(x) = x² + 2x + 1',
          'Derivative: f\'(x) = 2x + 2',
          'Integration: ∫f(x)dx = (x³/3) + x² + x + C',
          'This is a quadratic function with vertex at (-1, 0)',
        ];
      });
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar('Error extracting text: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  Future<void> _analyzeContent() async {
    if (_selectedImage == null || !mounted) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      // Simulate content analysis
      await Future.delayed(const Duration(seconds: 1));

      if (!mounted) return;

      setState(() {
        _analysisResult =
            'Content Analysis:\n\n• Mathematical equations detected\n• Graph/chart elements identified\n• Educational material classification: Mathematics\n• Difficulty level: Intermediate to Advanced\n• Recommended study topics: Calculus, Algebra';
      });
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar('Error analyzing content: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  Future<void> _detectStudyMaterial() async {
    if (_selectedImage == null || !mounted) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      // Simulate study material detection
      await Future.delayed(const Duration(seconds: 1));

      if (!mounted) return;

      setState(() {
        _analysisResult =
            'Study Material Detection:\n\n✓ Educational content identified\n✓ Mathematical formulas present\n✓ Suitable for study session\n✓ Can be converted to flashcards\n✓ Recommended for practice questions generation';
      });
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar('Error detecting study material: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }
}
