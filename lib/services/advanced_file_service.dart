import 'dart:async';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path/path.dart' as path;
import 'package:image/image.dart' as img;
import '../models/file_metadata.dart';
import '../utils/logger.dart';

class AdvancedFileService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // File type configurations
  static const Map<String, List<String>> _allowedFileTypes = {
    'documents': ['pdf', 'doc', 'docx', 'txt', 'md', 'rtf'],
    'images': ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'],
    'videos': ['mp4', 'avi', 'mov', 'wmv', 'flv', 'webm'],
    'audio': ['mp3', 'wav', 'aac', 'ogg', 'm4a'],
    'archives': ['zip', 'rar', '7z', 'tar', 'gz'],
  };

  static const Map<String, int> _maxFileSizes = {
    'documents': 50 * 1024 * 1024, // 50MB
    'images': 10 * 1024 * 1024,    // 10MB
    'videos': 100 * 1024 * 1024,   // 100MB
    'audio': 20 * 1024 * 1024,     // 20MB
    'archives': 100 * 1024 * 1024, // 100MB
  };

  // Upload file with progress tracking
  Future<FileUploadResult> uploadFile({
    required String userId,
    required PlatformFile platformFile,
    String? folder,
    bool compressImage = true,
    bool generateThumbnail = true,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      Logger.info('Starting file upload: ${platformFile.name}');

      // Validate file
      final validationResult = _validateFile(platformFile);
      if (!validationResult.isValid) {
        return FileUploadResult.error(validationResult.errorMessage);
      }

      // Generate file metadata
      final fileMetadata = FileMetadata(
        id: _generateFileId(),
        userId: userId,
        fileName: platformFile.name,
        fileSize: platformFile.size,
        fileType: _getFileType(platformFile.extension!),
        mimeType: platformFile.extension!,
        uploadDate: DateTime.now(),
        status: FileStatus.uploading,
        folder: folder,
        metadata: metadata ?? {},
      );

      // Save metadata to Firestore
      await _firestore
          .collection('file_metadata')
          .doc(fileMetadata.id)
          .set(fileMetadata.toFirestore());

      // Process file if needed
      Uint8List processedBytes = platformFile.bytes!;
      String processedFileName = platformFile.name;

      if (compressImage && _isImageFile(platformFile.extension!)) {
        final compressionResult = await _compressImage(platformFile.bytes!);
        if (compressionResult.isSuccess) {
          processedBytes = compressionResult.data!;
          processedFileName = _getCompressedFileName(platformFile.name);
        }
      }

      // Generate thumbnail if needed
      String? thumbnailUrl;
      if (generateThumbnail && _isImageFile(platformFile.extension!)) {
        final thumbnailResult = await _generateThumbnail(platformFile.bytes!);
        if (thumbnailResult.isSuccess) {
          thumbnailUrl = await _uploadThumbnail(thumbnailResult.data!, fileMetadata.id);
        }
      }

      // Upload to Firebase Storage
      final storagePath = _buildStoragePath(userId, fileMetadata.id, processedFileName);
      final uploadTask = _storage.ref().child(storagePath).putData(processedBytes);
      
      // Track upload progress
      final snapshot = await uploadTask.whenComplete(() {});
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // Update file metadata
      final updatedMetadata = fileMetadata.copyWith(
        status: FileStatus.uploaded,
        storagePath: storagePath,
        downloadUrl: downloadUrl,
        thumbnailUrl: thumbnailUrl,
        processedSize: processedBytes.length,
      );

      await _firestore
          .collection('file_metadata')
          .doc(fileMetadata.id)
          .update(updatedMetadata.toFirestore());

      Logger.info('File uploaded successfully: ${fileMetadata.id}');
      return FileUploadResult.success(updatedMetadata);
    } catch (e) {
      Logger.error('File upload failed: $e');
      return FileUploadResult.error('Upload failed: $e');
    }
  }

  // Upload multiple files
  Future<List<FileUploadResult>> uploadMultipleFiles({
    required String userId,
    required List<PlatformFile> platformFiles,
    String? folder,
    bool compressImages = true,
    bool generateThumbnails = true,
  }) async {
    final results = <FileUploadResult>[];
    
    for (final file in platformFiles) {
      final result = await uploadFile(
        userId: userId,
        platformFile: file,
        folder: folder,
        compressImage: compressImages,
        generateThumbnail: generateThumbnails,
      );
      results.add(result);
    }
    
    return results;
  }

  // Download file
  Future<FileDownloadResult> downloadFile(String fileId) async {
    try {
      final doc = await _firestore.collection('file_metadata').doc(fileId).get();
      if (!doc.exists) {
        return FileDownloadResult.error('File not found');
      }

      final metadata = FileMetadata.fromFirestore(doc);
      if (metadata.status != FileStatus.uploaded) {
        return FileDownloadResult.error('File not ready for download');
      }

      final ref = _storage.ref().child(metadata.storagePath!);
      final bytes = await ref.getData();
      
      if (bytes == null) {
        return FileDownloadResult.error('Failed to download file');
      }

      return FileDownloadResult.success(metadata, bytes);
    } catch (e) {
      Logger.error('File download failed: $e');
      return FileDownloadResult.error('Download failed: $e');
    }
  }

  // Get user files
  Future<List<FileMetadata>> getUserFiles({
    required String userId,
    String? folder,
    String? fileType,
    int? limit,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      Query query = _firestore
          .collection('file_metadata')
          .where('userId', isEqualTo: userId)
          .orderBy('uploadDate', descending: true);

      if (folder != null) {
        query = query.where('folder', isEqualTo: folder);
      }

      if (fileType != null) {
        query = query.where('fileType', isEqualTo: fileType);
      }

      if (limit != null) {
        query = query.limit(limit);
      }

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      return snapshot.docs.map((doc) => FileMetadata.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting user files: $e');
      return [];
    }
  }

  // Delete file
  Future<bool> deleteFile(String fileId) async {
    try {
      final doc = await _firestore.collection('file_metadata').doc(fileId).get();
      if (!doc.exists) {
        return false;
      }

      final metadata = FileMetadata.fromFirestore(doc);
      
      // Delete from Storage
      if (metadata.storagePath != null) {
        await _storage.ref().child(metadata.storagePath!).delete();
      }

      // Delete thumbnail if exists
      if (metadata.thumbnailUrl != null) {
        final thumbnailPath = _extractPathFromUrl(metadata.thumbnailUrl!);
        if (thumbnailPath.isNotEmpty) {
          await _storage.ref().child(thumbnailPath).delete();
        }
      }

      // Delete metadata
      await _firestore.collection('file_metadata').doc(fileId).delete();

      Logger.info('File deleted successfully: $fileId');
      return true;
    } catch (e) {
      Logger.error('Error deleting file: $e');
      return false;
    }
  }

  // Create folder
  Future<String> createFolder({
    required String userId,
    required String folderName,
    String? parentFolder,
  }) async {
    try {
      final folderId = _generateFileId();
      final folderMetadata = FileMetadata(
        id: folderId,
        userId: userId,
        fileName: folderName,
        fileSize: 0,
        fileType: 'folder',
        mimeType: 'folder',
        uploadDate: DateTime.now(),
        status: FileStatus.uploaded,
        folder: parentFolder,
        metadata: {'isFolder': true},
      );

      await _firestore
          .collection('file_metadata')
          .doc(folderId)
          .set(folderMetadata.toFirestore());

      return folderId;
    } catch (e) {
      Logger.error('Error creating folder: $e');
      rethrow;
    }
  }

  // Get folder contents
  Future<List<FileMetadata>> getFolderContents({
    required String userId,
    String? folderId,
  }) async {
    return getUserFiles(
      userId: userId,
      folder: folderId,
    );
  }

  // Move file to folder
  Future<bool> moveFileToFolder(String fileId, String? folderId) async {
    try {
      await _firestore.collection('file_metadata').doc(fileId).update({
        'folder': folderId,
        'updatedAt': DateTime.now(),
      });
      return true;
    } catch (e) {
      Logger.error('Error moving file: $e');
      return false;
    }
  }

  // Search files
  Future<List<FileMetadata>> searchFiles({
    required String userId,
    required String query,
    String? fileType,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query searchQuery = _firestore
          .collection('file_metadata')
          .where('userId', isEqualTo: userId)
          .where('fileName', isGreaterThanOrEqualTo: query)
          .where('fileName', isLessThan: '$query\uf8ff');

      if (fileType != null) {
        searchQuery = searchQuery.where('fileType', isEqualTo: fileType);
      }

      if (startDate != null) {
        searchQuery = searchQuery.where('uploadDate', isGreaterThanOrEqualTo: startDate);
      }

      if (endDate != null) {
        searchQuery = searchQuery.where('uploadDate', isLessThanOrEqualTo: endDate);
      }

      final snapshot = await searchQuery.get();
      return snapshot.docs.map((doc) => FileMetadata.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error searching files: $e');
      return [];
    }
  }

  // Helper methods
  FileValidationResult _validateFile(PlatformFile file) {
    if (file.bytes == null || file.bytes!.isEmpty) {
      return FileValidationResult(false, 'File is empty');
    }

    final extension = file.extension?.toLowerCase();
    if (extension == null) {
      return FileValidationResult(false, 'Unknown file type');
    }

    final fileType = _getFileType(extension);
    if (fileType == 'unknown') {
      return FileValidationResult(false, 'Unsupported file type: $extension');
    }

    final maxSize = _maxFileSizes[fileType];
    if (maxSize != null && file.size > maxSize) {
      return FileValidationResult(false, 'File too large. Max size: ${_formatFileSize(maxSize)}');
    }

    return FileValidationResult(true, '');
  }

  String _getFileType(String extension) {
    for (final entry in _allowedFileTypes.entries) {
      if (entry.value.contains(extension.toLowerCase())) {
        return entry.key;
      }
    }
    return 'unknown';
  }

  bool _isImageFile(String extension) {
    return _allowedFileTypes['images']!.contains(extension.toLowerCase());
  }

  String _buildStoragePath(String userId, String fileId, String fileName) {
    return 'users/$userId/files/$fileId/$fileName';
  }

  String _generateFileId() {
    return 'file_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}';
  }

  Future<FileProcessingResult<Uint8List>> _compressImage(Uint8List imageBytes) async {
    try {
      final decodedImage = img.decodeImage(imageBytes);
      if (decodedImage == null) {
        return FileProcessingResult.error('Invalid image');
      }

      // Resize if too large
      img.Image? resizedImage = decodedImage;
      if (decodedImage.width > 1920 || decodedImage.height > 1080) {
        resizedImage = img.copyResize(decodedImage, width: 1920, height: 1080);
      }

      // Compress
      final compressedBytes = img.encodeJpg(resizedImage, quality: 85);
      return FileProcessingResult.success(compressedBytes);
    } catch (e) {
      Logger.error('Image compression failed: $e');
      return FileProcessingResult.error('Compression failed: $e');
    }
  }

  Future<FileProcessingResult<Uint8List>> _generateThumbnail(Uint8List imageBytes) async {
    try {
      final image = img.decodeImage(imageBytes);
      if (image == null) {
        return FileProcessingResult.error('Invalid image');
      }

      // Create thumbnail (200x200)
      final thumbnail = img.copyResize(image, width: 200, height: 200);
      final thumbnailBytes = img.encodeJpg(thumbnail, quality: 80);
      
      return FileProcessingResult.success(thumbnailBytes);
    } catch (e) {
      Logger.error('Thumbnail generation failed: $e');
      return FileProcessingResult.error('Thumbnail generation failed: $e');
    }
  }

  Future<String> _uploadThumbnail(Uint8List thumbnailBytes, String fileId) async {
    final thumbnailPath = 'users/thumbnails/$fileId/thumb.jpg';
    await _storage.ref().child(thumbnailPath).putData(thumbnailBytes);
    return await _storage.ref().child(thumbnailPath).getDownloadURL();
  }

  String _getCompressedFileName(String originalName) {
    final nameWithoutExt = path.basenameWithoutExtension(originalName);
    final extension = path.extension(originalName);
    return '${nameWithoutExt}_compressed$extension';
  }

  String _extractPathFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      final pathSegments = uri.pathSegments;
      final startIndex = pathSegments.indexOf('o');
      if (startIndex != -1 && startIndex + 1 < pathSegments.length) {
        return pathSegments.sublist(startIndex + 1).join('/');
      }
      return '';
    } catch (e) {
      return '';
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

// Supporting classes
class FileUploadResult {

  FileUploadResult._({required this.isSuccess, this.metadata, this.error});

  factory FileUploadResult.success(FileMetadata metadata) {
    return FileUploadResult._(isSuccess: true, metadata: metadata);
  }

  factory FileUploadResult.error(String error) {
    return FileUploadResult._(isSuccess: false, error: error);
  }
  final bool isSuccess;
  final FileMetadata? metadata;
  final String? error;
}

class FileDownloadResult {

  FileDownloadResult._({required this.isSuccess, this.metadata, this.data, this.error});

  factory FileDownloadResult.success(FileMetadata metadata, Uint8List data) {
    return FileDownloadResult._(isSuccess: true, metadata: metadata, data: data);
  }

  factory FileDownloadResult.error(String error) {
    return FileDownloadResult._(isSuccess: false, error: error);
  }
  final bool isSuccess;
  final FileMetadata? metadata;
  final Uint8List? data;
  final String? error;
}

class FileValidationResult {

  FileValidationResult(this.isValid, this.errorMessage);
  final bool isValid;
  final String errorMessage;
}

class FileProcessingResult<T> {

  FileProcessingResult._({required this.isSuccess, this.data, this.error});

  factory FileProcessingResult.success(T data) {
    return FileProcessingResult._(isSuccess: true, data: data);
  }

  factory FileProcessingResult.error(String error) {
    return FileProcessingResult._(isSuccess: false, error: error);
  }
  final bool isSuccess;
  final T? data;
  final String? error;
}
