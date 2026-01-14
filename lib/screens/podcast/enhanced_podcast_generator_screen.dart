import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';
import '../../models/podcast/podcast.dart';
import '../../models/podcast/podcast_enhanced.dart';
import '../../models/podcast/podcast_error.dart';
import '../../services/podcast/podcast_generation_service.dart';
import '../../services/podcast/podcast_notification_service.dart';
import '../../services/podcast/voice_library.dart';
import '../../services/pdf_processing_service.dart';
import '../../services/podcast/chapter_generation_service.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';
import '../../widgets/common/glassmorphic_background.dart';
import '../../widgets/v3_alpha_voice_selector.dart';

/// Enhanced Podcast Generator Screen with all enterprise features
/// Supports: Multi-document, voice selection, tone/style/pacing, music, chapters, show notes
class EnhancedPodcastGeneratorScreen extends StatefulWidget {
  const EnhancedPodcastGeneratorScreen({super.key});

  @override
  State<EnhancedPodcastGeneratorScreen> createState() =>
      _EnhancedPodcastGeneratorScreenState();
}

class _EnhancedPodcastGeneratorScreenState
    extends State<EnhancedPodcastGeneratorScreen> {
  late final PodcastGenerationService _service;
  late final PDFProcessingService _pdfService;
  late final ChapterGenerationService _chapterService;
  final List<DocumentSource> _documents = [];
  final _uuid = const Uuid();
  bool _isGenerating = false;

  // Generation mode - determines which API to use
  PodcastGenerationMode _generationMode = PodcastGenerationMode.elevenlabs;

  // Google Podcast API specific options
  GooglePodcastLengthOption _googlePodcastLength =
      GooglePodcastLengthOption.standard;
  final TextEditingController _focusPromptController = TextEditingController();

  // Simplified options - only essentials
  PodcastLength _length = PodcastLength.average;
  PodcastVoiceStyle _voiceStyle = PodcastVoiceStyle.dualConversation;

  // Auto-configured advanced options (hidden from user)
  final PodcastQuality _quality =
      PodcastQuality.standard; // Always best quality
  final PodcastTone _tone = PodcastTone.professional;
  final PodcastPacing _pacing = PodcastPacing.moderate;
  final ContentDepth _depth = ContentDepth.standard;
  final MusicMood _musicMood = MusicMood.professional;
  VoiceProfile? _host1Voice;
  VoiceProfile? _host2Voice;
  final List<String> _focusTopics = [];
  final List<String> _excludeTopics = [];
  // Always include all features
  final bool _includeChapters = true;
  final bool _includeShowNotes = true;
  final bool _includeTranscript = true;

  @override
  void initState() {
    super.initState();
    // Initialize services
    _service = PodcastGenerationService(PodcastNotificationService());
    _pdfService = PDFProcessingService();
    _chapterService = ChapterGenerationService();
    // Set default voices
    final defaultPair = VoiceLibrary.getDefaultConversationPair();
    _host1Voice = defaultPair.$1;
    _host2Voice = defaultPair.$2;
  }

  @override
  void dispose() {
    _focusPromptController.dispose();
    super.dispose();
  }

  Future<void> _pickDocuments() async {
    if (_documents.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 5 documents allowed')),
      );
      return;
    }

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        // Support more document types for better user experience
        allowedExtensions: ['pdf', 'txt', 'docx', 'doc', 'md', 'rtf', 'odt'],
        allowMultiple: true,
      );

      if (result != null) {
        for (final file in result.files) {
          if (_documents.length < 5 && file.path != null) {
            // Extract topics from document content
            final topics = await _extractTopicsFromFile(file);

            setState(() {
              _documents.add(DocumentSource(
                id: _uuid.v4(),
                name: file.name,
                url: file.path!, // Local path until uploaded
                type: file.extension?.toUpperCase() ?? 'Unknown',
                uploadedAt: DateTime.now(),
                extractedTopics: topics,
              ));
            });
          }
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking documents: $e')),
      );
    }
  }

  void _removeDocument(int index) {
    setState(() {
      _documents.removeAt(index);
    });
  }

  /// Extract topics from document file using AI
  Future<List<String>> _extractTopicsFromFile(PlatformFile file) async {
    try {
      if (file.path == null) return [];

      String? extractedText;
      final ext = file.extension?.toLowerCase();

      // Extract text based on file type
      if (ext == 'pdf') {
        final result = await _pdfService.extractTextFromPDF(File(file.path!));
        if (result.isSuccess && result.data != null) {
          extractedText = result.data!;
        }
      } else if (ext == 'txt' || ext == 'md') {
        // Plain text and markdown files
        extractedText = await File(file.path!).readAsString();
      } else if (ext == 'docx' ||
          ext == 'doc' ||
          ext == 'rtf' ||
          ext == 'odt') {
        // Binary document formats - try reading or fallback to filename
        try {
          // These will be processed properly in the generation service
          // For now, use filename for topic extraction
          extractedText = file.name;
        } catch (_) {
          extractedText = file.name;
        }
      } else {
        // Unknown format - try reading as text
        try {
          extractedText = await File(file.path!).readAsString();
        } catch (_) {
          extractedText = file.name;
        }
      }

      if (extractedText == null || extractedText.isEmpty) {
        return _extractTopicsFromFilename(file.name);
      }

      // Limit text size for API efficiency (first 2000 characters)
      final textSample = extractedText.length > 2000
          ? extractedText.substring(0, 2000)
          : extractedText;

      // Use AI to extract topics
      final topics = await _chapterService.extractTopics(textSample);

      // If AI extraction fails, fall back to keyword extraction
      if (topics.isEmpty) {
        return _extractKeywordsFromText(textSample);
      }

      return topics;
    } catch (e) {
      debugPrint('Error extracting topics from file: $e');
      // Fallback to filename-based topics
      return _extractTopicsFromFilename(file.name);
    }
  }

  /// Extract topics from filename as fallback
  List<String> _extractTopicsFromFilename(String filename) {
    // Remove extension
    final nameWithoutExt = filename.replaceAll(RegExp(r'\.[^.]+$'), '');

    // Split by common separators
    final words = nameWithoutExt
        .split(RegExp(r'[-_\s]+'))
        .where((w) => w.length > 2)
        .take(3)
        .toList();

    return words.isEmpty ? ['Document'] : words;
  }

  /// Extract keywords from text using frequency analysis
  List<String> _extractKeywordsFromText(String text, {int limit = 5}) {
    final words = text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.length > 4) // Skip short words
        .map((word) => word.replaceAll(RegExp(r'[^\w]'), '')) // Clean
        .where((word) => word.isNotEmpty)
        .toList();

    // Count frequency
    final wordFreq = <String, int>{};
    for (final word in words) {
      // Skip common stop words
      if (_isStopWord(word)) continue;
      wordFreq[word] = (wordFreq[word] ?? 0) + 1;
    }

    // Sort by frequency and take top N
    final sorted = wordFreq.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(limit).map((e) => e.key).toList();
  }

  /// Check if word is a common stop word
  bool _isStopWord(String word) {
    const stopWords = {
      'the',
      'be',
      'to',
      'of',
      'and',
      'a',
      'in',
      'that',
      'have',
      'i',
      'it',
      'for',
      'not',
      'on',
      'with',
      'he',
      'as',
      'you',
      'do',
      'at',
      'this',
      'but',
      'his',
      'by',
      'from',
      'they',
      'we',
      'say',
      'her',
      'she',
      'or',
      'an',
      'will',
      'my',
      'one',
      'all',
      'would',
      'there',
      'their',
      'what',
      'so',
      'up',
      'out',
      'if',
      'about',
      'who',
      'get',
      'which',
      'go',
      'me',
      'when',
      'make',
      'can',
      'like',
      'time',
      'no',
      'just',
      'him',
      'know',
      'take',
      'people',
      'into',
      'year',
      'your',
      'good',
      'some',
      'could',
      'them',
      'see',
      'other',
      'than',
      'then',
      'now',
      'look',
      'only',
      'come',
      'its',
      'over',
      'think',
      'also',
      'back',
      'after',
      'use',
      'two',
      'how',
      'our',
      'work',
      'first',
      'well',
      'way',
      'even',
      'new',
      'want',
      'because',
      'any',
      'these',
      'give',
      'day',
      'most',
      'us'
    };
    return stopWords.contains(word);
  }

  Future<void> _generatePodcast() async {
    if (_documents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one document')),
      );
      return;
    }

    setState(() => _isGenerating = true);

    try {
      final preferences = PodcastGenerationPreferences(
        generationMode: _generationMode,
        voiceStyle: _voiceStyle,
        tone: _tone,
        pacing: _pacing,
        depth: _depth,
        musicMood: _musicMood,
        host1Voice: _host1Voice,
        host2Voice: _host2Voice,
        focusTopics: _focusTopics,
        excludeTopics: _excludeTopics,
        includeChapters: _includeChapters,
        includeShowNotes: _includeShowNotes,
        includeTranscript: _includeTranscript,
        focusPrompt: _focusPromptController.text.isNotEmpty
            ? _focusPromptController.text
            : null,
        googlePodcastLength: _googlePodcastLength,
      );

      // Generate podcast ID
      final podcastId = _uuid.v4();

      // Get document URLs and names
      final documentUrls = _documents.map((d) => d.url).toList();
      final documentNames = _documents.map((d) => d.name).toList();

      debugPrint('🎙️ Starting podcast generation...');
      debugPrint('📄 Documents: $documentNames');
      debugPrint('📍 Paths: $documentUrls');

      // Start generation in background (non-blocking)
      _service.generateEnhancedPodcast(
        podcastId: podcastId,
        documentUrls: documentUrls,
        documentNames: documentNames,
        length: _length.name,
        quality: _quality.name,
        preferences: preferences,
      );

      if (mounted) {
        // Navigate to real-time progress screen
        Navigator.pushReplacementNamed(
          context,
          AppRouter.podcastGenerationProgressRoute,
          arguments: {'podcastId': podcastId},
        );
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Podcast generation error: $e');
      debugPrint('Stack trace: $stackTrace');

      if (mounted) {
        // Handle PodcastGenerationException with specific error messages
        if (e is PodcastGenerationException) {
          _showPodcastError(context, e);
        } else {
          // Generic error handler for unknown errors
          String errorMessage = e.toString();
          if (errorMessage.contains('API key') ||
              errorMessage.contains('GEMINI')) {
            errorMessage =
                'API configuration error. Please check your settings.';
          } else if (errorMessage.contains('File not found')) {
            errorMessage = 'Could not read document file. Please try again.';
          } else if (errorMessage.contains('network') ||
              errorMessage.contains('connection')) {
            errorMessage =
                'Network error. Please check your internet connection.';
          } else if (errorMessage.length > 100) {
            errorMessage =
                'Generation failed. Please try with a different document.';
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $errorMessage'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  /// Show specific error messages based on error type
  void _showPodcastError(
      BuildContext context, PodcastGenerationException error) {
    String message;
    IconData icon;
    List<Widget> actions = [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('OK'),
      ),
    ];

    switch (error.type) {
      case PodcastErrorType.quotaExceeded:
        message = '⚠️ ElevenLabs quota exceeded.\n\n'
            'Your account has run out of credits. Please:\n'
            '1. Wait until your quota resets\n'
            '2. Upgrade your ElevenLabs plan\n'
            '3. Contact support for assistance';
        icon = Icons.credit_card;
        actions.add(
          TextButton(
            onPressed: () {
              launchUrl(
                Uri.parse('https://elevenlabs.io/app/settings/billing'),
                mode: LaunchMode.externalApplication,
              );
            },
            child: const Text('Upgrade Plan'),
          ),
        );
        break;

      case PodcastErrorType.authError:
        message = '🔒 Invalid API Key\n\n'
            'Your ElevenLabs API key is invalid or expired. '
            'Please check your .env configuration.';
        icon = Icons.key;
        break;

      case PodcastErrorType.synthesisError:
        message = '🎙️ Audio Synthesis Failed\n\n'
            '${error.message}\n\n'
            'Please try again or select different voices.';
        icon = Icons.mic_off;
        break;

      case PodcastErrorType.scriptError:
        message = '📝 Script Generation Failed\n\n'
            '${error.message}\n\n'
            'Please ensure your document has sufficient text (at least 500 words).';
        icon = Icons.description;
        break;

      case PodcastErrorType.mergingError:
        message = '🔗 Audio Merge Failed\n\n'
            '${error.message}\n\n'
            'Could not combine audio segments. Please try again.';
        icon = Icons.merge_type;
        break;

      case PodcastErrorType.apiError:
        message = '🌐 API Error\n\n'
            '${error.message}\n\n'
            'Please check your internet connection and try again.';
        icon = Icons.error;
        break;

      default:
        message = '❌ Podcast Generation Failed\n\n${error.message}';
        icon = Icons.error;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(icon, size: 48, color: Colors.red),
        title: const Text('Podcast Generation Error'),
        content: SingleChildScrollView(
          child: Text(message),
        ),
        actions: actions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassmorphicScrollableScreen(
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: const Text('Create AI Podcast'),
              elevation: 0,
              backgroundColor: Colors.black.withValues(alpha: 0.3),
              iconTheme: const IconThemeData(color: Colors.white),
              actions: [
                // 📚 My Podcasts button - Access podcast library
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
                const SizedBox(width: 8),
              ],
            ),
            body: _isGenerating
                ? _buildGeneratingView()
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildDocumentSection(),
                        const SizedBox(height: 24),
                        _buildGenerationModeSection(),
                        const SizedBox(height: 24),
                        // Show voice options only for non-Google Podcast API modes
                        if (_generationMode !=
                            PodcastGenerationMode.googlePodcast) ...[
                          _buildVoiceStyleSection(),
                          const SizedBox(height: 24),
                          _buildVoiceSelectionSection(),
                          const SizedBox(height: 24),
                          _buildLengthSection(),
                        ] else ...[
                          _buildGooglePodcastOptionsSection(),
                        ],
                        const SizedBox(height: 32),
                        _buildGenerateButton(),
                        const SizedBox(height: 100), // Space for bottom nav
                      ],
                    ),
                  ),
          ),
          // Glassmorphic Bottom Navigation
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

  Widget _buildGeneratingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          Text(
            'Generating your podcast...',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text('This may take 5-15 minutes'),
        ],
      ),
    );
  }

  Widget _buildDocumentSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.folder_open),
                const SizedBox(width: 8),
                Text(
                  'Documents (${_documents.length}/5)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_documents.isEmpty) const Text('No documents added yet'),
            ...List.generate(_documents.length, (index) {
              final doc = _documents[index];
              return ListTile(
                leading: Icon(_getFileIcon(doc.type)),
                title: Text(doc.name),
                subtitle: Text(doc.type),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => _removeDocument(index),
                ),
              );
            }),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _documents.length < 5 ? _pickDocuments : null,
              icon: const Icon(Icons.add),
              label: const Text('Add Documents'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getFileIcon(String type) {
    switch (type.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'txt':
        return Icons.text_snippet;
      case 'docx':
      case 'doc':
        return Icons.description;
      default:
        return Icons.insert_drive_file;
    }
  }

  Widget _buildVoiceStyleSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🎙️ Voice Style',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PodcastVoiceStyle.values.map((style) {
                return ChoiceChip(
                  label: Text(style.displayName),
                  selected: _voiceStyle == style,
                  onSelected: (selected) {
                    if (selected) setState(() => _voiceStyle = style);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoiceSelectionSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.record_voice_over, size: 20),
                const SizedBox(width: 8),
                Text(
                  '🎤 Select Podcast Voices',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Host 1 Voice Selector
            _buildHostVoiceSelector(
              hostNumber: 1,
              selectedVoice: _host1Voice,
              onVoiceSelected: (voice) {
                setState(() => _host1Voice = voice);
              },
            ),

            // Host 2 Voice Selector (only for dual conversation)
            if (_voiceStyle == PodcastVoiceStyle.dualConversation) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              _buildHostVoiceSelector(
                hostNumber: 2,
                selectedVoice: _host2Voice,
                onVoiceSelected: (voice) {
                  setState(() => _host2Voice = voice);
                },
              ),
            ],

            // Info text
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade900.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: Colors.blue.shade700.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      color: Colors.blue.shade300, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All voices use V3 Alpha (99% human-like quality)',
                      style: TextStyle(
                        color: Colors.blue.shade100,
                        fontSize: 12,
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

  Widget _buildHostVoiceSelector({
    required int hostNumber,
    required VoiceProfile? selectedVoice,
    required Function(VoiceProfile) onVoiceSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.purple.shade600, Colors.purple.shade800],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                hostNumber == 1 ? Icons.person : Icons.person_outline,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Host $hostNumber Voice',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        V3AlphaVoiceSelector(
          selectedVoiceId: selectedVoice?.id,
          onVoiceSelected: (voiceId) {
            final voice =
                VoiceLibrary.getAllVoices().firstWhere((v) => v.id == voiceId);
            onVoiceSelected(voice);
          },
          filterGender: null, // Allow all voices for flexibility
          showPreview: true,
          compactMode: false,
        ),
      ],
    );
  }

  Widget _buildLengthSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📏 Length',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            ...PodcastLength.values.map((length) {
              return InkWell(
                onTap: () => setState(() => _length = length),
                child: RadioListTile<PodcastLength>(
                  title: Text(length.displayName),
                  subtitle: Text(length.subtitle),
                  value: length,
                  selected: _length == length,
                  toggleable: false,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  /// Build the generation mode selector (ElevenLabs, Google Podcast API, or Google TTS)
  Widget _buildGenerationModeSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome),
                const SizedBox(width: 8),
                Text(
                  'Generation Mode',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose how your podcast will be generated',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ...PodcastGenerationMode.values.map((mode) {
              final isSelected = _generationMode == mode;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => setState(() => _generationMode = mode),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            isSelected ? Colors.purple : Colors.grey.shade700,
                        width: isSelected ? 2 : 1,
                      ),
                      color: isSelected
                          ? Colors.purple.withValues(alpha: 0.1)
                          : Colors.transparent,
                    ),
                    child: Row(
                      children: [
                        Text(
                          mode.icon,
                          style: const TextStyle(fontSize: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mode.displayName,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isSelected ? Colors.purple : Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                mode.description,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          const Icon(Icons.check_circle, color: Colors.purple),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  /// Build options specific to Google Podcast API
  Widget _buildGooglePodcastOptionsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.settings),
                const SizedBox(width: 8),
                Text(
                  'NotebookLM Options',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Podcast Length
            const Text(
              'Podcast Length',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: GooglePodcastLengthOption.values.map((length) {
                final isSelected = _googlePodcastLength == length;
                return Expanded(
                  child: Container(
                    margin: EdgeInsets.only(
                      right: length == GooglePodcastLengthOption.short ? 8 : 0,
                    ),
                    child: ChoiceChip(
                      label: Text(length.displayName),
                      selected: isSelected,
                      onSelected: (_) =>
                          setState(() => _googlePodcastLength = length),
                      selectedColor: Colors.purple,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            // Focus Prompt
            const Text(
              'Focus Prompt (Optional)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Guide the AI on what topics to emphasize',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _focusPromptController,
              decoration: InputDecoration(
                hintText:
                    'e.g., "Focus on practical tips and actionable advice"',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
              ),
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            // Info banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.blue, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Google Podcast API creates podcasts like NotebookLM - '
                      'fast, automatic, and conversational!',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue.shade200,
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

  Widget _buildGenerateButton() {
    // Dynamic button text based on generation mode
    String buttonText;
    IconData buttonIcon;

    switch (_generationMode) {
      case PodcastGenerationMode.googlePodcast:
        buttonText = 'Quick Generate';
        buttonIcon = Icons.bolt;
        break;
      case PodcastGenerationMode.googleCloudTTS:
        buttonText = 'Generate Podcast';
        buttonIcon = Icons.mic;
        break;
      case PodcastGenerationMode.elevenlabs:
        buttonText = 'Generate Premium Podcast';
        buttonIcon = Icons.star;
        break;
    }

    return ElevatedButton.icon(
      onPressed:
          _documents.isNotEmpty && !_isGenerating ? _generatePodcast : null,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        backgroundColor: _generationMode == PodcastGenerationMode.googlePodcast
            ? Colors.blue
            : Colors.purple,
        foregroundColor: Colors.white,
      ),
      icon: _isGenerating
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            )
          : Icon(buttonIcon),
      label: Text(
        _isGenerating ? 'Generating...' : buttonText,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}
