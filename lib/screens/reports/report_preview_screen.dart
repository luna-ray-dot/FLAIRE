import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/analytics/performance_report.dart';
import '../../utils/logger.dart';

/// Screen for previewing a PDF performance report
class ReportPreviewScreen extends StatelessWidget {
  final PerformanceReport report;

  const ReportPreviewScreen({
    super.key,
    required this.report,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Report Preview'),
        actions: [
          IconButton(
            icon: Icon(Icons.share),
            onPressed: () => _shareReport(context),
            tooltip: 'Share',
          ),
        ],
      ),
      body: report.localPath != null
          ? PDFView(
              filePath: report.localPath!,
              enableSwipe: true,
              swipeHorizontal: false,
              autoSpacing: true,
              pageFling: true,
              pageSnap: true,
              onError: (error) {
                Logger.error('PDF view error: ${error.toString()}');
              },
              onPageError: (page, error) {
                Logger.error('PDF page $page error: ${error.toString()}');
              },
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Report file not found'),
                ],
              ),
            ),
    );
  }

  Future<void> _shareReport(BuildContext context) async {
    if (report.localPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report file not found')),
      );
      return;
    }

    try {
      final file = XFile(report.localPath!);
      await Share.shareXFiles(
        [file],
        subject: report.title,
        text: 'My ${report.reportTypeDisplay} - ${report.periodDescription}',
      );
      Logger.info('Report shared from preview: ${report.id}');
    } catch (e) {
      Logger.error('Error sharing report: ${e.toString()}');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share report')),
      );
    }
  }
}
