import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:share_plus/share_plus.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import '../../utils/haptics_service.dart';
import '../../utils/logger.dart';

/// PDF Viewer Screen for Marketplace Notes
/// Professional PDF viewing with download and share support
class MarketplacePDFViewerScreen extends StatefulWidget {
  final String pdfUrl;
  final String noteTitle;
  final String noteId;

  const MarketplacePDFViewerScreen({
    Key? key,
    required this.pdfUrl,
    required this.noteTitle,
    required this.noteId,
  }) : super(key: key);

  @override
  State<MarketplacePDFViewerScreen> createState() =>
      _MarketplacePDFViewerScreenState();
}

class _MarketplacePDFViewerScreenState
    extends State<MarketplacePDFViewerScreen> {
  final HapticsService _haptics = HapticsService();

  bool _isLoading = true;
  bool _isDownloading = false;
  int _currentPage = 0;
  int _totalPages = 0;
  String? _localPdfPath;
  PDFViewController? _pdfViewController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _downloadPDFForViewing();
  }

  /// Download PDF to temp directory for viewing
  Future<void> _downloadPDFForViewing() async {
    try {
      Logger.info('Downloading PDF for viewing: ${widget.noteTitle}');

      final response = await http.get(Uri.parse(widget.pdfUrl));

      if (response.statusCode == 200) {
        final Directory tempDir = await getTemporaryDirectory();
        final String filePath = '${tempDir.path}/${widget.noteId}.pdf';

        final File file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);

        setState(() {
          _localPdfPath = filePath;
          _isLoading = false;
        });

        Logger.info('PDF downloaded for viewing: $filePath');
      } else {
        throw Exception('Failed to download PDF: ${response.statusCode}');
      }
    } catch (e) {
      Logger.error('Error downloading PDF: $e');
      setState(() {
        _error = 'Failed to load PDF: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _downloadPDF() async {
    setState(() => _isDownloading = true);
    _haptics.lightImpact();

    try {
      Logger.info('Downloading PDF: ${widget.noteTitle}');

      // Download file
      final response = await http.get(Uri.parse(widget.pdfUrl));

      if (response.statusCode == 200) {
        // Get downloads directory
        final Directory? downloadsDir = await getDownloadsDirectory();
        String dirPath = downloadsDir?.path ?? '';

        // Fallback to app documents directory if downloads not available
        if (dirPath.isEmpty) {
          final Directory appDocDir = await getApplicationDocumentsDirectory();
          dirPath = '${appDocDir.path}/Downloads';
          await Directory(dirPath).create(recursive: true);
        }

        // Clean filename
        final cleanTitle = widget.noteTitle.replaceAll(RegExp(r'[^\w\s-]'), '');
        final fileName = '$cleanTitle.pdf';
        final filePath = '$dirPath/$fileName';

        // Save file
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);

        _haptics.success();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Download Complete! 📥',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        Text('Saved to: Downloads/$fileName',
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'OPEN',
                textColor: Colors.white,
                onPressed: () async {
                  try {
                    await OpenFile.open(filePath);
                  } catch (e) {
                    Logger.error('Error opening file: $e');
                  }
                },
              ),
            ),
          );
        }

        Logger.info('PDF downloaded successfully to: $filePath');
      } else {
        throw Exception('Failed to download: ${response.statusCode}');
      }
    } catch (e) {
      Logger.error('Error downloading PDF: $e');
      _haptics.error();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Download failed: ${e.toString()}'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  Future<void> _sharePDF() async {
    _haptics.lightImpact();

    try {
      if (_localPdfPath != null) {
        await Share.shareXFiles(
          [XFile(_localPdfPath!)],
          subject: widget.noteTitle,
          text: 'Check out this note from FLAIRE: ${widget.noteTitle}',
        );
        Logger.info('PDF shared successfully');
      }
    } catch (e) {
      Logger.error('Error sharing PDF: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _goToPage() {
    _haptics.lightImpact();

    showDialog(
      context: context,
      builder: (context) {
        int? selectedPage;
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title:
              const Text('Go to Page', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Current: $_currentPage / $_totalPages',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              ),
              const SizedBox(height: 16),
              TextField(
                autofocus: true,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Enter page number',
                  hintStyle:
                      TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) {
                  selectedPage = int.tryParse(value);
                },
                onSubmitted: (value) {
                  final page = int.tryParse(value);
                  if (page != null && page >= 1 && page <= _totalPages) {
                    Navigator.of(context).pop(page);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.6))),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedPage != null &&
                    selectedPage! >= 1 &&
                    selectedPage! <= _totalPages) {
                  Navigator.of(context).pop(selectedPage);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Go'),
            ),
          ],
        );
      },
    ).then((page) {
      if (page != null && _pdfViewController != null) {
        _pdfViewController!.setPage(page - 1); // 0-indexed
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1128),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.1),
                    Colors.white.withValues(alpha: 0.05),
                  ],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.noteTitle,
              style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
            if (_totalPages > 0)
              Text(
                'Page $_currentPage of $_totalPages',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
          ],
        ),
        actions: [
          // Go to Page
          if (_totalPages > 0)
            IconButton(
              icon: const Icon(Icons.format_list_numbered, color: Colors.white),
              onPressed: _goToPage,
              tooltip: 'Go to Page',
            ),

          // Share
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: _localPdfPath != null ? _sharePDF : null,
            tooltip: 'Share',
          ),

          // Download
          _isDownloading
              ? Container(
                  padding: const EdgeInsets.all(12),
                  child: const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.download, color: Colors.white),
                  onPressed: _downloadPDF,
                  tooltip: 'Download',
                ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF0A1128),
              const Color(0xFF1A2137).withValues(alpha: 0.8),
              const Color(0xFF0A1128),
            ],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.all(40),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.1),
                              Colors.white.withValues(alpha: 0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1.5,
                          ),
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                              color: Colors.blue,
                              strokeWidth: 3,
                            ),
                            SizedBox(height: 24),
                            Text(
                              'Loading PDF...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.1),
                                    Colors.white.withValues(alpha: 0.05),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.error_outline,
                                      size: 48,
                                      color: Colors.red,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                    _error!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 32),
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _error = null;
                                        _isLoading = true;
                                      });
                                      _downloadPDFForViewing();
                                    },
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Retry'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 32,
                                        vertical: 16,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : _localPdfPath != null
                      ? Stack(
                          children: [
                            // PDF Viewer
                            PDFView(
                              filePath: _localPdfPath!,
                              enableSwipe: true,
                              swipeHorizontal: false,
                              autoSpacing: true,
                              pageFling: true,
                              pageSnap: true,
                              defaultPage: 0,
                              fitPolicy: FitPolicy.BOTH,
                              preventLinkNavigation: false,
                              onRender: (pages) {
                                setState(() {
                                  _totalPages = pages ?? 0;
                                  _currentPage = 1;
                                });
                              },
                              onViewCreated: (controller) {
                                _pdfViewController = controller;
                              },
                              onPageChanged: (page, total) {
                                setState(() {
                                  _currentPage = (page ?? 0) + 1;
                                  _totalPages = total ?? 0;
                                });
                              },
                              onError: (error) {
                                Logger.error('PDF Error: $error');
                                setState(() {
                                  _error = 'Failed to display PDF: $error';
                                });
                              },
                              onPageError: (page, error) {
                                Logger.error('PDF Page $page Error: $error');
                              },
                            ),

                            // Glassmorphic Page Navigation Controls
                            if (_totalPages > 0 && _pdfViewController != null)
                              Positioned(
                                bottom: 24,
                                right: 24,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                        sigmaX: 10, sigmaY: 10),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            Colors.white
                                                .withValues(alpha: 0.15),
                                            Colors.white
                                                .withValues(alpha: 0.05),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.2),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // Previous Page
                                          if (_currentPage > 1)
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.chevron_left),
                                              color: Colors.white,
                                              onPressed: () {
                                                _haptics.selectionClick();
                                                _pdfViewController!
                                                    .setPage(_currentPage - 2);
                                              },
                                            ),

                                          // Page Counter
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12),
                                            child: Text(
                                              '$_currentPage / $_totalPages',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),

                                          // Next Page
                                          if (_currentPage < _totalPages)
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.chevron_right),
                                              color: Colors.white,
                                              onPressed: () {
                                                _haptics.selectionClick();
                                                _pdfViewController!
                                                    .setPage(_currentPage);
                                              },
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        )
                      : Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Container(
                                padding: const EdgeInsets.all(32),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.1),
                                      Colors.white.withValues(alpha: 0.05),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    width: 1.5,
                                  ),
                                ),
                                child: const Text(
                                  'PDF not available',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
        ),
      ),
    );
  }
}
