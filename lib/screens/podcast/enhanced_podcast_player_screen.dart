import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../models/podcast/podcast.dart';
import '../../models/podcast/podcast_enhanced.dart';
import '../../services/podcast/transcript_service.dart';
import 'package:share_plus/share_plus.dart';

/// Enhanced Podcast Player Screen with chapters, show notes, and transcript export
class EnhancedPodcastPlayerScreen extends StatefulWidget {
  final Podcast podcast;

  const EnhancedPodcastPlayerScreen({
    super.key,
    required this.podcast,
  });

  @override
  State<EnhancedPodcastPlayerScreen> createState() =>
      _EnhancedPodcastPlayerScreenState();
}

class _EnhancedPodcastPlayerScreenState
    extends State<EnhancedPodcastPlayerScreen>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final TranscriptService _transcriptService = TranscriptService();

  late TabController _tabController;
  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  PodcastChapter? _currentChapter;
  bool _showChapters = false;
  double _playbackSpeed = 1.0; // NEW: Playback speed

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    if (widget.podcast.audioUrl != null) {
      await _audioPlayer.setSourceUrl(widget.podcast.audioUrl!);

      _audioPlayer.onDurationChanged.listen((duration) {
        setState(() => _totalDuration = duration);
      });

      _audioPlayer.onPositionChanged.listen((position) {
        setState(() {
          _currentPosition = position;
          _updateCurrentChapter();
        });
      });

      _audioPlayer.onPlayerComplete.listen((_) {
        setState(() => _isPlaying = false);
      });
    }
  }

  void _updateCurrentChapter() {
    if (widget.podcast.chapters == null) return;

    final seconds = _currentPosition.inSeconds;
    for (final chapter in widget.podcast.chapters!) {
      if (seconds >= chapter.startTime && seconds <= chapter.endTime) {
        if (_currentChapter != chapter) {
          setState(() => _currentChapter = chapter);
        }
        break;
      }
    }
  }

  Future<void> _togglePlayPause() async {
    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.resume();
    }
    setState(() => _isPlaying = !_isPlaying);
  }

  Future<void> _seekTo(Duration position) async {
    await _audioPlayer.seek(position);
  }

  Future<void> _seekToChapter(PodcastChapter chapter) async {
    await _seekTo(Duration(seconds: chapter.startTime));
    setState(() => _showChapters = false);
  }

  Future<void> _exportTranscript(String format) async {
    try {
      final segments = widget.podcast.segments;
      if (segments.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No transcript available')),
        );
        return;
      }

      final file = await (() {
        switch (format) {
          case 'TXT':
            return _transcriptService.exportAsTxt(
              segments,
              widget.podcast.title,
            );
          case 'PDF':
            return _transcriptService.exportAsPDF(
              segments,
              widget.podcast.title,
              widget.podcast.showNotes?.summary,
            );
          case 'DOCX':
            return _transcriptService.exportAsDOCX(
              segments,
              widget.podcast.title,
            );
          default:
            throw Exception('Unknown format');
        }
      })();

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Podcast Transcript: ${widget.podcast.title}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Transcript exported as $format')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  /// NEW: Share podcast
  Future<void> _sharePodcast() async {
    try {
      final shareText = '''
🎙️ ${widget.podcast.title}

${widget.podcast.showNotes?.summary ?? 'Check out this podcast!'}

Duration: ${_formatDuration(_totalDuration)}
${widget.podcast.audioUrl != null ? '\n🔗 Listen: ${widget.podcast.audioUrl}' : ''}
      '''
          .trim();

      await Share.share(
        shareText,
        subject: widget.podcast.title,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Share failed: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Podcast Player'),
        actions: [
          if (widget.podcast.chapters != null &&
              widget.podcast.chapters!.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.list),
              tooltip: 'Chapters',
              onPressed: () => setState(() => _showChapters = !_showChapters),
            ),
          // NEW: Share button
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share',
            onPressed: _sharePodcast,
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Album Art / Podcast Cover
              Expanded(
                flex: 2,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.purple.shade900,
                        Colors.purple.shade700,
                        Colors.pink.shade700,
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.mic,
                        size: 120,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          widget.podcast.title,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildMetadataBadges(),
                    ],
                  ),
                ),
              ),

              // Player Controls
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    // Progress bar
                    _buildProgressBar(),

                    // Playback controls
                    _buildPlaybackControls(),

                    // Current chapter indicator
                    if (_currentChapter != null) _buildCurrentChapter(),

                    // Tabs
                    TabBar(
                      controller: _tabController,
                      tabs: const [
                        Tab(text: 'Audio', icon: Icon(Icons.audiotrack)),
                        Tab(text: 'Show Notes', icon: Icon(Icons.notes)),
                        Tab(text: 'Transcript', icon: Icon(Icons.text_snippet)),
                      ],
                    ),

                    // Tab content
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildAudioTab(),
                          _buildShowNotesTab(),
                          _buildTranscriptTab(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Chapters overlay
          if (_showChapters) _buildChaptersOverlay(),
        ],
      ),
    );
  }

  Widget _buildMetadataBadges() {
    final badges = <Widget>[];

    if (widget.podcast.tone != null) {
      badges.add(_buildBadge('🎭 ${widget.podcast.tone}'));
    }
    if (widget.podcast.voiceStyle != null) {
      badges.add(_buildBadge('🎙️ ${widget.podcast.voiceStyle}'));
    }
    if (widget.podcast.hasBackgroundMusic && widget.podcast.musicMood != null) {
      badges.add(_buildBadge('🎵 ${widget.podcast.musicMood!.displayName}'));
    }

    return Wrap(
      spacing: 8,
      children: badges,
    );
  }

  Widget _buildBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        children: [
          Slider(
            value: _currentPosition.inSeconds.toDouble(),
            max: _totalDuration.inSeconds.toDouble(),
            onChanged: (value) {
              _seekTo(Duration(seconds: value.toInt()));
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_formatDuration(_currentPosition)),
                Text(_formatDuration(_totalDuration)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaybackControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          // Main playback controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.replay_10),
                iconSize: 36,
                onPressed: () =>
                    _seekTo(_currentPosition - const Duration(seconds: 10)),
              ),
              const SizedBox(width: 24),
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.purple.shade700, Colors.pink.shade600],
                  ),
                ),
                child: IconButton(
                  icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                  iconSize: 48,
                  color: Colors.white,
                  onPressed: _togglePlayPause,
                ),
              ),
              const SizedBox(width: 24),
              IconButton(
                icon: const Icon(Icons.forward_10),
                iconSize: 36,
                onPressed: () =>
                    _seekTo(_currentPosition + const Duration(seconds: 10)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // NEW: Playback speed control
          _buildPlaybackSpeedControl(),
        ],
      ),
    );
  }

  /// NEW: Playback speed control widget
  Widget _buildPlaybackSpeedControl() {
    final speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

    return Wrap(
      spacing: 8,
      alignment: WrapAlignment.center,
      children: speeds
          .map(
            (speed) => ChoiceChip(
              label: Text('${speed}x'),
              selected: _playbackSpeed == speed,
              selectedColor: Colors.purple.shade200,
              onSelected: (selected) {
                if (selected) {
                  setState(() => _playbackSpeed = speed);
                  _audioPlayer.setPlaybackRate(speed);
                }
              },
            ),
          )
          .toList(),
    );
  }

  Widget _buildCurrentChapter() {
    if (_currentChapter == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.bookmark, color: Colors.purple),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _currentChapter!.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  _currentChapter!.summary,
                  style: const TextStyle(fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Duration: ${widget.podcast.formattedDuration}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Quality: ${widget.podcast.quality.displayName}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (widget.podcast.sources != null &&
              widget.podcast.sources!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Sources',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...widget.podcast.sources!.map((source) => ListTile(
                  leading: const Icon(Icons.description),
                  title: Text(source.name),
                  subtitle: Text(source.type),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildShowNotesTab() {
    final showNotes = widget.podcast.showNotes;
    if (showNotes == null) {
      return const Center(child: Text('No show notes available'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary
          Text(
            '📝 Summary',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(showNotes.summary),
          const SizedBox(height: 24),

          // Key Takeaways
          if (showNotes.keyTakeaways.isNotEmpty) ...[
            Text(
              '✨ Key Takeaways',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ...showNotes.keyTakeaways.map((takeaway) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• '),
                      Expanded(child: Text(takeaway)),
                    ],
                  ),
                )),
            const SizedBox(height: 24),
          ],

          // Topics
          if (showNotes.topics.isNotEmpty) ...[
            Text(
              '🎯 Topics',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ...showNotes.topics.map((topic) => ListTile(
                  title: Text(topic.topic),
                  trailing: Text(
                    _formatDuration(Duration(seconds: topic.timestamp)),
                  ),
                  onTap: () => _seekTo(Duration(seconds: topic.timestamp)),
                )),
            const SizedBox(height: 24),
          ],

          // Quotes
          if (showNotes.quotes.isNotEmpty) ...[
            Text(
              '💬 Memorable Quotes',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ...showNotes.quotes.map((quote) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '"$quote"',
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ),
                )),
            const SizedBox(height: 24),
          ],

          // Next Steps
          if (showNotes.nextSteps.isNotEmpty) ...[
            Text(
              '🚀 Next Steps',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ...showNotes.nextSteps.map((step) => CheckboxListTile(
                  title: Text(step),
                  value: false,
                  onChanged: (value) {},
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildTranscriptTab() {
    return Column(
      children: [
        // Export buttons
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _exportTranscript('TXT'),
                  icon: const Icon(Icons.text_snippet),
                  label: const Text('TXT'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _exportTranscript('PDF'),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _exportTranscript('DOCX'),
                  icon: const Icon(Icons.description),
                  label: const Text('DOCX'),
                ),
              ),
            ],
          ),
        ),

        // Transcript content
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: widget.podcast.segments.length,
            itemBuilder: (context, index) {
              final segment = widget.podcast.segments[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '[${segment.speaker.toUpperCase()}]',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.purple,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(segment.text),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildChaptersOverlay() {
    return Container(
      color: Colors.black54,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Chapters',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => setState(() => _showChapters = false),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.podcast.chapters?.length ?? 0,
                  itemBuilder: (context, index) {
                    final chapter = widget.podcast.chapters![index];
                    final isPlaying = chapter == _currentChapter;
                    return ListTile(
                      leading: Icon(
                        isPlaying ? Icons.play_circle : Icons.bookmark_border,
                        color: isPlaying ? Colors.purple : null,
                      ),
                      title: Text(
                        chapter.title,
                        style: TextStyle(
                          fontWeight:
                              isPlaying ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        chapter.summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        _formatDuration(Duration(seconds: chapter.startTime)),
                      ),
                      onTap: () => _seekToChapter(chapter),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}
