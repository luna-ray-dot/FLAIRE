import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/browse_backend_service.dart';

/// Parsed representation of a web-search answer message produced by
/// `UnifiedAIChatScreen._performWebSearch`.
class WebAnswerMessageData {
  WebAnswerMessageData({
    required this.raw,
    required this.searchQuery,
    required this.answerText,
    required this.sources,
  });

  final String raw;
  final String? searchQuery;
  final String answerText;
  final List<WebAnswerSource> sources;

  bool get hasSources => sources.isNotEmpty;
}

class WebAnswerSource {
  WebAnswerSource({
    required this.id,
    required this.title,
    required this.url,
    this.excerpt,
  });

  final int id;
  final String title;
  final String url;
  final String? excerpt;

  String get domain {
    final uri = Uri.tryParse(url);
    if (uri == null) return '';
    final host = uri.host;
    return host.startsWith('www.') ? host.substring(4) : host;
  }
}

class WebAnswerMessageParser {
  static final RegExp _citationRe = RegExp(r'\[(\d{1,3})\]');

  static WebAnswerMessageData? tryParse(String raw) {
    final trimmed = raw.trimLeft();
    if (!trimmed.startsWith('🌐')) return null;
    if (!raw.contains('Web Answer')) return null;

    final lines = raw.split('\n');

    String? searchQuery;
    final answerLines = <String>[];
    final sources = <WebAnswerSource>[];

    bool inSources = false;

    for (final line in lines) {
      final t = line.trim();

      if (t.startsWith('_Search:')) {
        final q = t
            .replaceFirst('_Search:', '')
            .trim()
            .replaceAll(RegExp(r'^_+|_+$'), '')
            .trim();
        if (q.isNotEmpty) searchQuery = q;
        continue;
      }

      if (t.contains('📚') && t.toLowerCase().contains('sources')) {
        inSources = true;
        continue;
      }

      if (!inSources) {
        if (t.contains('Web Answer')) continue;
        if (t.contains('Real-time web browsing')) continue;
        answerLines.add(line);
        continue;
      }

      final m = RegExp(r'^\[(\d{1,3})\.\s*(.+?)\]\((.+?)\)\s*$').firstMatch(t);
      if (m != null) {
        final id = int.tryParse(m.group(1) ?? '') ?? 0;
        final title = (m.group(2) ?? '').trim();
        final url = (m.group(3) ?? '').trim();
        if (id > 0 && url.isNotEmpty) {
          sources.add(WebAnswerSource(id: id, title: title, url: url));
        }
        continue;
      }

      // tolerant: [n. Title] (url)
      final m2 =
          RegExp(r'^\[(\d{1,3})\.\s*(.+?)\]\s*\((.+?)\)\s*$').firstMatch(t);
      if (m2 != null) {
        final id = int.tryParse(m2.group(1) ?? '') ?? 0;
        final title = (m2.group(2) ?? '').trim();
        final url = (m2.group(3) ?? '').trim();
        if (id > 0 && url.isNotEmpty) {
          sources.add(WebAnswerSource(id: id, title: title, url: url));
        }
        continue;
      }
    }

    final answerText = answerLines.join('\n').trim();
    if (answerText.isEmpty && sources.isEmpty) return null;

    return WebAnswerMessageData(
      raw: raw,
      searchQuery: searchQuery,
      answerText: answerText,
      sources: sources,
    );
  }

  static Iterable<int> extractCitationIds(String text) sync* {
    for (final m in _citationRe.allMatches(text)) {
      final id = int.tryParse(m.group(1) ?? '');
      if (id != null && id > 0) yield id;
    }
  }
}

class WebAnswerMessageWidget extends StatefulWidget {
  const WebAnswerMessageWidget({
    super.key,
    required this.data,
    required this.onOpenSource,
    this.onOpenSourceInApp,
  });

  final WebAnswerMessageData data;
  final Future<void> Function(WebAnswerSource source) onOpenSource;
  final Future<void> Function(WebAnswerSource source)? onOpenSourceInApp;

  @override
  State<WebAnswerMessageWidget> createState() => _WebAnswerMessageWidgetState();
}

class _WebAnswerMessageWidgetState extends State<WebAnswerMessageWidget> {
  bool _sourcesExpanded = false;
  int? _highlightSourceId;

  final ScrollController _sourcesScroll = ScrollController();
  final Map<int, String?> _excerptOverrides = <int, String?>{};
  final Set<int> _excerptLoading = <int>{};
  final Map<int, GlobalKey> _sourceCardKeys = <int, GlobalKey>{};

  @override
  void dispose() {
    _sourcesScroll.dispose();
    super.dispose();
  }

  Future<void> _openById(int id) async {
    final source = widget.data.sources
        .cast<WebAnswerSource?>()
        .firstWhere((s) => s?.id == id, orElse: () => null);
    if (source == null) return;

    setState(() {
      _sourcesExpanded = true;
      _highlightSourceId = id;
    });

    // Let the sources list build with the right keys before we attempt to scroll.
    await Future<void>.delayed(const Duration(milliseconds: 16));

    await _ensureExcerptLoaded(id);
    await _scrollToSource(id);

    // Give the UI a beat before opening.
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await widget.onOpenSource(source);
  }

  Future<void> _scrollToSource(int id) async {
    if (!_sourcesExpanded) return;
    final key = _sourceCardKeys[id];
    final ctx = key?.currentContext;
    if (ctx == null) {
      // Fallback: approximate scroll if we can't locate the render object yet.
      if (!_sourcesScroll.hasClients) return;
      final index = widget.data.sources.indexWhere((s) => s.id == id);
      if (index < 0) return;
      final target = (index * 120).toDouble();
      await _sourcesScroll.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
      return;
    }

    await Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      alignment: 0.1,
    );
  }

  Future<void> _ensureExcerptLoaded(int id) async {
    if (_excerptOverrides.containsKey(id)) return;
    if (_excerptLoading.contains(id)) return;

    final source = widget.data.sources
        .cast<WebAnswerSource?>()
        .firstWhere((s) => s?.id == id, orElse: () => null);
    if (source == null) return;
    if ((source.excerpt ?? '').trim().isNotEmpty) return;

    _excerptLoading.add(id);
    try {
      final svc = BrowseBackendService();
      final fetched = await svc.fetch(url: source.url, maxChars: 6000);
      final excerpt = (fetched.excerpt ?? fetched.text).trim();
      _excerptOverrides[id] = excerpt.isEmpty ? null : excerpt;
    } catch (_) {
      _excerptOverrides[id] = null;
    } finally {
      _excerptLoading.remove(id);
      if (mounted) setState(() {});
    }
  }

  TextSpan _buildAnswerSpan(String text) {
    const baseStyle = TextStyle(
      color: Colors.white,
      fontSize: 14,
      height: 1.4,
    );

    final spans = <InlineSpan>[];
    int index = 0;

    for (final m in RegExp(r'\[(\d{1,3})\]').allMatches(text)) {
      if (m.start > index) {
        spans.add(
            TextSpan(text: text.substring(index, m.start), style: baseStyle));
      }

      final id = int.tryParse(m.group(1) ?? '');
      if (id == null) {
        spans.add(
            TextSpan(text: text.substring(m.start, m.end), style: baseStyle));
      } else {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _ActionChip(
              text: '[$id]',
              onTap: () => _openById(id),
            ),
          ),
        );
      }

      index = m.end;
    }

    if (index < text.length) {
      spans.add(TextSpan(text: text.substring(index), style: baseStyle));
    }

    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if ((widget.data.searchQuery ?? '').trim().isNotEmpty) ...[
          Text(
            'Search: ${widget.data.searchQuery}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white70,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
        ],
        SelectableText.rich(_buildAnswerSpan(widget.data.answerText)),
        if (widget.data.hasSources) ...[
          const SizedBox(height: 12),
          _buildSourcesHeader(theme),
          if (_sourcesExpanded) ...[
            const SizedBox(height: 8),
            _buildSourcesList(theme),
          ],
        ],
      ],
    );
  }

  Widget _buildSourcesHeader(ThemeData theme) {
    return InkWell(
      onTap: () {
        setState(() {
          _sourcesExpanded = !_sourcesExpanded;
          if (!_sourcesExpanded) _highlightSourceId = null;
        });
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _sourcesExpanded ? Icons.expand_less : Icons.expand_more,
            size: 18,
            color: Colors.white70,
          ),
          const SizedBox(width: 6),
          Text(
            'Sources (${widget.data.sources.length})',
            style: theme.textTheme.titleSmall?.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildSourcesList(ThemeData theme) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 260),
      child: ListView.separated(
        controller: _sourcesScroll,
        shrinkWrap: true,
        itemCount: widget.data.sources.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final s = widget.data.sources[index];
          final key = _sourceCardKeys.putIfAbsent(s.id, GlobalKey.new);
          final highlight = s.id == _highlightSourceId;

          final excerpt = (s.excerpt ?? _excerptOverrides[s.id])?.trim();
          final isLoading = _excerptLoading.contains(s.id);

          final bg = highlight
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.08);

          return AnimatedContainer(
            key: key,
            duration: const Duration(milliseconds: 220),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: highlight
                  ? Border.all(color: Colors.white.withValues(alpha: 0.35))
                  : null,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                setState(() => _highlightSourceId = s.id);
                await _ensureExcerptLoaded(s.id);
                await widget.onOpenSource(s);
              },
              onLongPress: () async {
                final messenger = ScaffoldMessenger.maybeOf(context);
                await Clipboard.setData(ClipboardData(text: s.url));
                messenger?.showSnackBar(
                  const SnackBar(content: Text('Copied source link')),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${s.id}',
                            style: theme.textTheme.labelSmall
                                ?.copyWith(color: Colors.white70),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.title.isEmpty ? s.domain : s.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(color: Colors.white),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.domain,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: Colors.white60),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          children: [
                            if (widget.onOpenSourceInApp != null)
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.chrome_reader_mode,
                                  color: Colors.white70,
                                  size: 18,
                                ),
                                tooltip: 'Open in app',
                                onPressed: () async {
                                  setState(() => _highlightSourceId = s.id);
                                  await _ensureExcerptLoaded(s.id);
                                  await widget.onOpenSourceInApp!(s);
                                },
                              ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.open_in_new,
                                color: Colors.white70,
                                size: 18,
                              ),
                              tooltip: 'Open',
                              onPressed: () async {
                                setState(() => _highlightSourceId = s.id);
                                await _ensureExcerptLoaded(s.id);
                                await widget.onOpenSource(s);
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (isLoading) ...[
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(minHeight: 2),
                    ] else if ((excerpt ?? '').isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        excerpt!,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: Colors.white70, height: 1.3),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            height: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
