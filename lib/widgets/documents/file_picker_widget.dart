import 'package:flutter/material.dart';
import 'dart:io';
import '../../theme/app_theme.dart';

/// File picker widget
class FilePickerWidget extends StatelessWidget {

  const FilePickerWidget({
    super.key,
    required this.onFileSelected,
  });
  final Function(File file, String fileName, String fileType) onFileSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        children: [
          // Upload Icon
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusL),
            ),
            child: const Icon(
              Icons.cloud_upload,
              color: AppTheme.primaryColor,
              size: 40,
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Upload Text
          const Text(
            'Choose a file to upload',
            style: AppTheme.headline6,
          ),
          
          const SizedBox(height: AppTheme.spacingS),
          
          Text(
            'Select a document from your device',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Upload Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _pickFile(context),
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Browse Files'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _takePhoto(context),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Take Photo'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    side: const BorderSide(color: AppTheme.primaryColor),
                    padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _pickFile(BuildContext context) {
    // In a real app, you would use file_picker package
    // For now, we'll simulate file selection
    _simulateFileSelection();
  }

  void _takePhoto(BuildContext context) {
    // In a real app, you would use camera package
    // For now, we'll simulate photo capture
    _simulatePhotoCapture();
  }

  void _simulateFileSelection() {
    // Simulate file selection with a mock file
    final mockFile = File('/path/to/mock/document.pdf');
    onFileSelected(mockFile, 'Sample Document.pdf', 'pdf');
  }

  void _simulatePhotoCapture() {
    // Simulate photo capture with a mock file
    final mockFile = File('/path/to/mock/photo.jpg');
    onFileSelected(mockFile, 'Captured Photo.jpg', 'jpg');
  }
}
