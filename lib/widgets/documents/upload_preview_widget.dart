import 'package:flutter/material.dart';
import 'dart:io';
import '../../theme/app_theme.dart';

/// Upload preview widget
class UploadPreviewWidget extends StatelessWidget {

  const UploadPreviewWidget({
    super.key,
    required this.fileName,
    required this.fileType,
    required this.file,
    required this.onRemove,
    required this.onUpload,
    required this.isUploading,
  });
  final String fileName;
  final String fileType;
  final File file;
  final VoidCallback onRemove;
  final VoidCallback onUpload;
  final bool isUploading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // File Header
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _getFileTypeColor(fileType).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: Icon(
                  _getFileTypeIcon(fileType),
                  color: _getFileTypeColor(fileType),
                  size: 24,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fileName,
                      style: AppTheme.headline6,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppTheme.spacingXS),
                    Text(
                      '${fileType.toUpperCase()} • ${_formatFileSize(file.lengthSync())}',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.close),
                color: AppTheme.textSecondary,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // File Preview
          Container(
            width: double.infinity,
            height: 200,
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(
                color: AppTheme.borderColor,
              ),
            ),
            child: _buildFilePreview(),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Upload Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isUploading ? null : onUpload,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusL),
                ),
              ),
              child: isUploading
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        SizedBox(width: AppTheme.spacingM),
                        Text('Uploading...'),
                      ],
                    )
                  : const Text('Upload Document'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilePreview() {
    if (fileType.toLowerCase() == 'pdf') {
      return _buildPDFPreview();
    } else if (fileType.toLowerCase() == 'jpg' || fileType.toLowerCase() == 'jpeg' || fileType.toLowerCase() == 'png') {
      return _buildImagePreview();
    } else {
      return _buildGenericPreview();
    }
  }

  Widget _buildPDFPreview() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.picture_as_pdf,
          size: 48,
          color: AppTheme.errorColor,
        ),
        const SizedBox(height: AppTheme.spacingM),
        Text(
          'PDF Document',
          style: AppTheme.bodyLarge.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Text(
          'Preview not available',
          style: AppTheme.bodyMedium.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildImagePreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusM),
      child: Image.file(
        file,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return _buildGenericPreview();
        },
      ),
    );
  }

  Widget _buildGenericPreview() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          _getFileTypeIcon(fileType),
          size: 48,
          color: _getFileTypeColor(fileType),
        ),
        const SizedBox(height: AppTheme.spacingM),
        Text(
          fileType.toUpperCase(),
          style: AppTheme.bodyLarge.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Text(
          'Preview not available',
          style: AppTheme.bodyMedium.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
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
      case 'jpg':
      case 'jpeg':
      case 'png':
        return AppTheme.successColor;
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
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
