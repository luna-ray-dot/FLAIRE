import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Recent uploads list widget
class RecentUploadsList extends StatelessWidget {

  const RecentUploadsList({
    super.key,
    required this.uploads,
  });
  final List<dynamic> uploads;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: uploads.length,
      itemBuilder: (context, index) {
        final upload = uploads[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
          child: _buildUploadItem(upload),
        );
      },
    );
  }

  Widget _buildUploadItem(dynamic upload) {
    final fileName = upload['fileName'] as String? ?? 'Unknown File';
    final fileType = upload['fileType'] as String? ?? 'unknown';
    final uploadDate = upload['uploadDate'] as String? ?? 'Unknown Date';
    final status = upload['status'] as String? ?? 'completed';
    final courseTitle = upload['courseTitle'] as String? ?? 'Untitled Course';
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: AppTheme.cardDecoration,
      child: Row(
        children: [
          // File Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _getFileTypeColor(fileType).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
            ),
            child: Icon(
              _getFileTypeIcon(fileType),
              color: _getFileTypeColor(fileType),
              size: 20,
            ),
          ),
          
          const SizedBox(width: AppTheme.spacingM),
          
          // File Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: AppTheme.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppTheme.spacingXS),
                Text(
                  courseTitle,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppTheme.spacingXS),
                Text(
                  _formatUploadDate(uploadDate),
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          
          // Status Badge
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingS,
              vertical: AppTheme.spacingXS,
            ),
            decoration: BoxDecoration(
              color: _getStatusColor(status).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusS),
            ),
            child: Text(
              _getStatusText(status),
              style: AppTheme.labelSmall.copyWith(
                color: _getStatusColor(status),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getFileTypeColor(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return AppTheme.errorColor;
      case 'docx':
      case 'doc':
        return AppTheme.primaryColor;
      case 'txt':
        return AppTheme.textSecondary;
      case 'md':
        return AppTheme.secondaryColor;
      default:
        return AppTheme.textTertiary;
    }
  }

  IconData _getFileTypeIcon(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'docx':
      case 'doc':
        return Icons.description;
      case 'txt':
        return Icons.text_snippet;
      case 'md':
        return Icons.code;
      default:
        return Icons.insert_drive_file;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppTheme.successColor;
      case 'processing':
        return AppTheme.warningColor;
      case 'failed':
        return AppTheme.errorColor;
      default:
        return AppTheme.textSecondary;
    }
  }

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return 'DONE';
      case 'processing':
        return 'PROCESSING';
      case 'failed':
        return 'FAILED';
      default:
        return 'UNKNOWN';
    }
  }

  String _formatUploadDate(String uploadDate) {
    if (uploadDate == 'Unknown Date') return 'Unknown Date';
    
    try {
      final date = DateTime.parse(uploadDate);
      final now = DateTime.now();
      final difference = now.difference(date);
      
      if (difference.inDays > 0) {
        return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
      } else {
        return 'Just now';
      }
    } catch (e) {
      return 'Unknown Date';
    }
  }
}
