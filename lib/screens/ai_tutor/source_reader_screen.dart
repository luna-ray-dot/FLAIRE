import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class SourceReaderScreen extends StatefulWidget {
  const SourceReaderScreen({super.key, required this.url, this.title});

  final String url;
  final String? title;

  @override
  State<SourceReaderScreen> createState() => _SourceReaderScreenState();
}

class _SourceReaderScreenState extends State<SourceReaderScreen> {
  late final WebViewController _controller;
  int _progress = 0;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _progress = progress);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    final title =
        (widget.title ?? '').trim().isEmpty ? 'Source' : widget.title!.trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Reload',
            onPressed: () => _controller.reload(),
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: _progress >= 100
              ? const SizedBox(height: 2)
              : LinearProgressIndicator(value: _progress / 100.0),
        ),
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
