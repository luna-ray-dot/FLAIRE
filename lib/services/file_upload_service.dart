import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path/path.dart' as path;
import 'package:mime/mime.dart';
import '../core/result/result.dart';
import '../core/error/error_handler.dart';
import '../config/environment_config.dart';
import '../models/file_metadata.dart';

/// Service for handling file uploads to Firebase Storage
class FileUploadService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();

  /// Upload a file to Firebase Storage
  Future<Result<FileMetadata>> uploadFile({
    required File file,
    required String userId,
    required String subjectId,
    String? folder,
  }) async {
    try {
      // Validate file
      final validationResult = _validateFile(file);
      if (validationResult.isError) {
        return Result.error(validationResult.errorMessage ?? 'Invalid file');
      }

      // Generate unique file name
      final fileName = _generateFileName(file.path);
      final filePath = _buildFilePath(userId, subjectId, fileName, folder);

      // Get file metadata
      final fileSize = await file.length();
      final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';

      // Upload to Firebase Storage
      final uploadTask = _storage.ref(filePath).putFile(
            file,
            SettableMetadata(
              contentType: mimeType,
              customMetadata: {
                'userId': userId,
                'subjectId': subjectId,
                'originalName': path.basename(file.path),
                'uploadedAt': DateTime.now().toIso8601String(),
              },
            ),
          );

      // Monitor upload progress
      uploadTask.snapshotEvents.listen((snapshot) {
        final progress = snapshot.bytesTransferred / snapshot.totalBytes;
        _errorHandler.logInfo(
            'Upload progress: ${(progress * 100).toStringAsFixed(1)}%');
      });

      // Wait for upload to complete
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // Create file metadata (align with FileMetadata model)
      final extension =
          path.extension(file.path).toLowerCase().replaceFirst('.', '');
      final fileMetadata = FileMetadata(
        id: snapshot.ref.name,
        userId: userId,
        fileName: path.basename(file.path),
        fileSize: fileSize,
        fileType: _determineFileType(extension),
        mimeType: mimeType,
        uploadDate: DateTime.now(),
        updatedAt: DateTime.now(),
        status: FileStatus.uploaded,
        storagePath: filePath,
        downloadUrl: downloadUrl,
        folder: folder,
        metadata: {
          'subjectId': subjectId,
          'originalName': path.basename(file.path),
        },
        tags: const [],
      );

      // Save metadata to Firestore
      await _firestore
          .collection('files')
          .doc(fileMetadata.id)
          .set(fileMetadata.toFirestore());

      _errorHandler
          .logInfo('File uploaded successfully: ${fileMetadata.fileName}');
      return Result.success(fileMetadata);
    } catch (e) {
      _errorHandler.handleFileError(
        e,
        fileName: file.path,
        operation: 'upload',
        fileSize: await file.length(),
      );
      return Result.error('Failed to upload file: $e', e);
    }
  }

  /// Upload file from bytes (for web or memory)
  Future<Result<FileMetadata>> uploadFileFromBytes({
    required Uint8List bytes,
    required String fileName,
    required String userId,
    required String subjectId,
    String? folder,
  }) async {
    try {
      // Validate file size
      if (bytes.length > EnvironmentConfig.maxFileSizeMB * 1024 * 1024) {
        return Result.error(
            'File size exceeds maximum allowed size of ${EnvironmentConfig.maxFileSizeMB}MB');
      }

      // Validate file type
      final mimeType = lookupMimeType(fileName) ?? 'application/octet-stream';
      final extension = path.extension(fileName).toLowerCase().substring(1);
      if (!EnvironmentConfig.allowedFileTypes.contains(extension)) {
        return Result.error(
            'File type not allowed. Allowed types: ${EnvironmentConfig.allowedFileTypes.join(', ')}');
      }

      // Generate unique file name
      final uniqueFileName = _generateFileName(fileName);
      final filePath =
          _buildFilePath(userId, subjectId, uniqueFileName, folder);

      // Upload to Firebase Storage
      final uploadTask = _storage.ref(filePath).putData(
            bytes,
            SettableMetadata(
              contentType: mimeType,
              customMetadata: {
                'userId': userId,
                'subjectId': subjectId,
                'originalName': fileName,
                'uploadedAt': DateTime.now().toIso8601String(),
              },
            ),
          );

      // Wait for upload to complete
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // Create file metadata (align with FileMetadata model)
      // Reuse previously computed `extension` from validation step
      final fileMetadata = FileMetadata(
        id: snapshot.ref.name,
        userId: userId,
        fileName: uniqueFileName,
        fileSize: bytes.length,
        fileType: _determineFileType(extension),
        mimeType: mimeType,
        uploadDate: DateTime.now(),
        updatedAt: DateTime.now(),
        status: FileStatus.uploaded,
        storagePath: filePath,
        downloadUrl: downloadUrl,
        folder: folder,
        metadata: {
          'subjectId': subjectId,
          'originalName': fileName,
        },
        tags: const [],
      );

      // Save metadata to Firestore
      await _firestore
          .collection('files')
          .doc(fileMetadata.id)
          .set(fileMetadata.toFirestore());

      _errorHandler
          .logInfo('File uploaded successfully: ${fileMetadata.fileName}');
      return Result.success(fileMetadata);
    } catch (e) {
      _errorHandler.handleFileError(
        e,
        fileName: fileName,
        operation: 'upload',
        fileSize: bytes.length,
      );
      return Result.error('Failed to upload file: $e', e);
    }
  }

  /// Delete a file from Firebase Storage and Firestore
  Future<Result<void>> deleteFile(String fileId) async {
    try {
      // Get file metadata
      final doc = await _firestore.collection('files').doc(fileId).get();
      if (!doc.exists) {
        return Result.error('File not found');
      }

      final fileMetadata = FileMetadata.fromFirestore(doc);

      // Delete from Firebase Storage
      if (fileMetadata.storagePath != null) {
        await _storage.ref(fileMetadata.storagePath!).delete();
      }

      // Delete from Firestore
      await _firestore.collection('files').doc(fileId).delete();

      _errorHandler
          .logInfo('File deleted successfully: ${fileMetadata.fileName}');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleFileError(e, fileName: fileId, operation: 'delete');
      return Result.error('Failed to delete file: $e', e);
    }
  }

  /// Get file metadata by ID
  Future<Result<FileMetadata>> getFileMetadata(String fileId) async {
    try {
      final doc = await _firestore.collection('files').doc(fileId).get();
      if (!doc.exists) {
        return Result.error('File not found');
      }

      final fileMetadata = FileMetadata.fromFirestore(doc);
      return Result.success(fileMetadata);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get file metadata');
      return Result.error('Failed to get file metadata: $e', e);
    }
  }

  /// Get files for a user and subject
  Future<Result<List<FileMetadata>>> getUserFiles({
    required String userId,
    String? subjectId,
    String? folder,
  }) async {
    try {
      Query query =
          _firestore.collection('files').where('userId', isEqualTo: userId);

      if (subjectId != null) {
        // subjectId is stored inside the metadata map
        query = query.where('metadata.subjectId', isEqualTo: subjectId);
      }

      if (folder != null) {
        query = query.where('folder', isEqualTo: folder);
      }

      final snapshot =
          await query.orderBy('uploadDate', descending: true).get();
      final files =
          snapshot.docs.map((doc) => FileMetadata.fromFirestore(doc)).toList();

      return Result.success(files);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get user files');
      return Result.error('Failed to get user files: $e', e);
    }
  }

  /// Update file metadata
  Future<Result<void>> updateFileMetadata({
    required String fileId,
    required Map<String, dynamic> updates,
  }) async {
    try {
      updates['updatedAt'] = DateTime.now();
      await _firestore.collection('files').doc(fileId).update(updates);
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Update file metadata');
      return Result.error('Failed to update file metadata: $e', e);
    }
  }

  /// Validate file before upload
  Result<void> _validateFile(File file) {
    // Check if file exists
    if (!file.existsSync()) {
      return Result.error('File does not exist');
    }

    // Check file size
    final fileSize = file.lengthSync();
    if (fileSize > EnvironmentConfig.maxFileSizeMB * 1024 * 1024) {
      return Result.error(
          'File size exceeds maximum allowed size of ${EnvironmentConfig.maxFileSizeMB}MB');
    }

    // Check file type
    final extension = path.extension(file.path).toLowerCase().substring(1);
    if (!EnvironmentConfig.allowedFileTypes.contains(extension)) {
      return Result.error(
          'File type not allowed. Allowed types: ${EnvironmentConfig.allowedFileTypes.join(', ')}');
    }

    return Result.success(null);
  }

  /// Generate unique file name
  String _generateFileName(String originalPath) {
    final extension = path.extension(originalPath);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (timestamp % 10000).toString().padLeft(4, '0');
    return '${timestamp}_$random$extension';
  }

  /// Build file path for Firebase Storage
  String _buildFilePath(
      String userId, String subjectId, String fileName, String? folder) {
    final basePath = 'users/$userId/subjects/$subjectId';
    if (folder != null) {
      return '$basePath/$folder/$fileName';
    }
    return '$basePath/$fileName';
  }

  /// Get upload progress for a file
  Stream<double> getUploadProgress(String fileId) async* {
    // This would track upload progress for a specific file
    // Implementation depends on how you want to track progress
    yield 0.0;
  }

  /// Retry failed upload
  Future<Result<FileMetadata>> retryUpload(String fileId) async {
    try {
      // Get file metadata
      final metadataResult = await getFileMetadata(fileId);
      if (metadataResult.isError) {
        return Result.error(metadataResult.errorMessage!);
      }

      final fileMetadata = metadataResult.data!;

      // Update processing status
      await updateFileMetadata(
        fileId: fileId,
        updates: {'processingStatus': 'retrying'},
      );

      // Here you would implement the retry logic
      // For now, just return success
      return Result.success(fileMetadata);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Retry upload');
      return Result.error('Failed to retry upload: $e', e);
    }
  }
}

/// Determine file type from extension to match FileMetadata expectations
String _determineFileType(String extension) {
  final images = {'jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp', 'heic', 'svg'};
  final videos = {'mp4', 'mov', 'avi', 'mkv', 'webm', 'flv', 'wmv'};
  final audio = {'mp3', 'wav', 'aac', 'ogg', 'm4a', 'flac'};
  final documents = {
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'txt',
    'rtf',
    'csv',
    'md'
  };
  final archives = {'zip', 'rar', '7z', 'tar', 'gz'};

  if (images.contains(extension)) return 'images';
  if (videos.contains(extension)) return 'videos';
  if (audio.contains(extension)) return 'audio';
  if (documents.contains(extension)) return 'documents';
  if (archives.contains(extension)) return 'archives';
  return 'files';
}
