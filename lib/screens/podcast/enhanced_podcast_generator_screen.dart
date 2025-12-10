import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import 'dart:io';
import '../../models/podcast/podcast.dart';
import '../../models/podcast/podcast_enhanced.dart';
import '../../services/podcast/podcast_generation_service.dart';
import '../../services/podcast/podcast_notification_service.dart';
import '../../services/podcast/voice_library.dart';
import '../../services/pdf_processing_service.dart';
import '../../services/podcast/chapter_generation_service.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';
import '../../widgets/common/glassmorphic_background.dart';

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
  bool _showAdvancedOptions = false;

  // Basic options
  PodcastLength _length = PodcastLength.average;
  PodcastQuality _quality = PodcastQuality.standard;

  // Advanced options
  PodcastVoiceStyle _voiceStyle = PodcastVoiceStyle.dualConversation;
  PodcastTone _tone = PodcastTone.professional;
  PodcastPacing _pacing = PodcastPacing.moderate;
  ContentDepth _depth = ContentDepth.standard;
  MusicMood _musicMood = MusicMood.professional;
  VoiceProfile? _host1Voice;
  VoiceProfile? _host2Voice;
  final List<String> _focusTopics = [];
  final List<String> _excludeTopics = [];
  bool _includeChapters = true;
  bool _includeShowNotes = true;
  bool _includeTranscript = true;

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
      );

      // Generate podcast ID
      final podcastId = _uuid.v4();

      // Get document URLs and names
      final documentUrls = _documents.map((d) => d.url).toList();
      final documentNames = _documents.map((d) => d.name).toList();

      debugPrint('🎙️ Starting podcast generation...');
      debugPrint('📄 Documents: $documentNames');
      debugPrint('📍 Paths: $documentUrls');

      await _service.generateEnhancedPodcast(
        podcastId: podcastId,
        documentUrls: documentUrls,
        documentNames: documentNames,
        length: _length.name,
        quality: _quality.name,
        preferences: preferences,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Podcast generated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Podcast generation error: $e');
      debugPrint('Stack trace: $stackTrace');

      // Show more helpful error message
      String errorMessage = e.toString();
      if (errorMessage.contains('API key') || errorMessage.contains('GEMINI')) {
        errorMessage = 'API configuration error. Please check your settings.';
      } else if (errorMessage.contains('File not found')) {
        errorMessage = 'Could not read document file. Please try again.';
      } else if (errorMessage.contains('network') ||
          errorMessage.contains('connection')) {
        errorMessage = 'Network error. Please check your internet connection.';
      } else if (errorMessage.length > 100) {
        errorMessage =
            'Generation failed. Please try with a different document.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $errorMessage'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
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
              title: const Text('Create AI Podcast'),
              elevation: 0,
              backgroundColor: Colors.black.withValues(alpha: 0.3),
              iconTheme: const IconThemeData(color: Colors.white),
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
                        _buildVoiceStyleSection(),
                        const SizedBox(height: 24),
                        _buildLengthSection(),
                        const SizedBox(height: 24),
                        _buildAdvancedOptionsToggle(),
                        if (_showAdvancedOptions) ...[
                          const SizedBox(height: 16),
                          _buildAdvancedOptions(),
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

  Widget _buildAdvancedOptionsToggle() {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.tune),
        title: const Text('Advanced Options'),
        trailing: Icon(
          _showAdvancedOptions ? Icons.expand_less : Icons.expand_more,
        ),
        onTap: () {
          setState(() => _showAdvancedOptions = !_showAdvancedOptions);
        },
      ),
    );
  }

  Widget _buildAdvancedOptions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tone
            Text(
              'Tone',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<PodcastTone>(
              initialValue: _tone,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: PodcastTone.values.map((tone) {
                return DropdownMenuItem(
                  value: tone,
                  child: Text(tone.displayName),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) setState(() => _tone = value);
              },
            ),
            const SizedBox(height: 16),

            // Pacing
            Text(
              'Pacing',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            SegmentedButton<PodcastPacing>(
              segments: PodcastPacing.values.map((pacing) {
                return ButtonSegment(
                  value: pacing,
                  label: Text(pacing.displayName),
                );
              }).toList(),
              selected: {_pacing},
              onSelectionChanged: (Set<PodcastPacing> selected) {
                setState(() => _pacing = selected.first);
              },
            ),
            const SizedBox(height: 16),

            // Content Depth
            Text(
              'Content Depth',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<ContentDepth>(
              initialValue: _depth,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: ContentDepth.values.map((depth) {
                return DropdownMenuItem(
                  value: depth,
                  child: Text(depth.displayName),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) setState(() => _depth = value);
              },
            ),
            const SizedBox(height: 16),

            // Music Mood
            Text(
              '🎵 Background Music',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MusicMood.values.map((mood) {
                return ChoiceChip(
                  label: Text(mood.displayName),
                  selected: _musicMood == mood,
                  onSelected: (selected) {
                    if (selected) setState(() => _musicMood = mood);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Voice Selection
            if (_voiceStyle == PodcastVoiceStyle.dualConversation) ...[
              Text(
                '🗣️ Voice Selection',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<VoiceProfile>(
                      initialValue: _host1Voice,
                      decoration: const InputDecoration(
                        labelText: 'Host 1',
                        border: OutlineInputBorder(),
                      ),
                      items: VoiceLibrary.getAllVoices().map((voice) {
                        return DropdownMenuItem(
                          value: voice,
                          child: Text(voice.name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _host1Voice = value);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<VoiceProfile>(
                      initialValue: _host2Voice,
                      decoration: const InputDecoration(
                        labelText: 'Host 2',
                        border: OutlineInputBorder(),
                      ),
                      items: VoiceLibrary.getAllVoices().map((voice) {
                        return DropdownMenuItem(
                          value: voice,
                          child: Text(voice.name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _host2Voice = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // Features checkboxes
            CheckboxListTile(
              title: const Text('Include Chapters'),
              value: _includeChapters,
              onChanged: (value) {
                if (value != null) setState(() => _includeChapters = value);
              },
            ),
            CheckboxListTile(
              title: const Text('Include Show Notes'),
              value: _includeShowNotes,
              onChanged: (value) {
                if (value != null) setState(() => _includeShowNotes = value);
              },
            ),
            CheckboxListTile(
              title: const Text('Include Transcript'),
              value: _includeTranscript,
              onChanged: (value) {
                if (value != null) setState(() => _includeTranscript = value);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenerateButton() {
    return ElevatedButton(
      onPressed:
          _documents.isNotEmpty && !_isGenerating ? _generatePodcast : null,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      child: _isGenerating
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Text(
              'Generate Podcast',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
    );
  }
}
