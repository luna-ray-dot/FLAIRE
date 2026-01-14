import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'logger.dart';

/// Represents a pending upload that failed due to network issues
class PendingUpload {
  final String id;
  final String filePath;
  final String fileName;
  final String userId;
  final String? subjectId;
  final String? examDate;
  final DateTime failedAt;
  final int attemptCount;
  final String? lastError;

  PendingUpload({
    required this.id,
    required this.filePath,
    required this.fileName,
    required this.userId,
    this.subjectId,
    this.examDate,
    required this.failedAt,
    this.attemptCount = 0,
    this.lastError,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'filePath': filePath,
        'fileName': fileName,
        'userId': userId,
        'subjectId': subjectId,
        'examDate': examDate,
        'failedAt': failedAt.toIso8601String(),
        'attemptCount': attemptCount,
        'lastError': lastError,
      };

  factory PendingUpload.fromJson(Map<String, dynamic> json) {
    return PendingUpload(
      id: json['id'] as String,
      filePath: json['filePath'] as String,
      fileName: json['fileName'] as String,
      userId: json['userId'] as String,
      subjectId: json['subjectId'] as String?,
      examDate: json['examDate'] as String?,
      failedAt: DateTime.parse(json['failedAt'] as String),
      attemptCount: json['attemptCount'] as int? ?? 0,
      lastError: json['lastError'] as String?,
    );
  }

  /// Create a copy with updated fields
  PendingUpload copyWith({
    int? attemptCount,
    String? lastError,
  }) {
    return PendingUpload(
      id: id,
      filePath: filePath,
      fileName: fileName,
      userId: userId,
      subjectId: subjectId,
      examDate: examDate,
      failedAt: failedAt,
      attemptCount: attemptCount ?? this.attemptCount,
      lastError: lastError ?? this.lastError,
    );
  }
}

/// Manager for handling pending uploads that failed due to network issues
class PendingUploadManager {
  static final PendingUploadManager _instance =
      PendingUploadManager._internal();
  factory PendingUploadManager() => _instance;
  PendingUploadManager._internal();

  static const String _cacheFileName = 'pending_uploads.json';
  static const String _uploadsDirName = 'pending_uploads';

  File? _cacheFile;
  Directory? _uploadsDir;

  /// Initialize the manager
  Future<void> initialize() async {
    final appDir = await getApplicationDocumentsDirectory();
    _cacheFile = File(path.join(appDir.path, _cacheFileName));
    _uploadsDir = Directory(path.join(appDir.path, _uploadsDirName));

    // Create uploads directory if it doesn't exist
    if (!await _uploadsDir!.exists()) {
      await _uploadsDir!.create(recursive: true);
    }

    Logger.info('✅ PendingUploadManager initialized');
    Logger.info('   Cache: ${_cacheFile!.path}');
    Logger.info('   Uploads: ${_uploadsDir!.path}');
  }

  /// Save a failed upload for later retry
  Future<PendingUpload> saveFailedUpload({
    required File originalFile,
    required String userId,
    String? subjectId,
    String? examDate,
    String? errorMessage,
  }) async {
    if (_cacheFile == null || _uploadsDir == null) {
      await initialize();
    }

    // Generate unique ID
    final id = DateTime.now().millisecondsSinceEpoch.toString();

    // Copy file to pending uploads directory
    final fileName = path.basename(originalFile.path);
    final savedFilePath = path.join(_uploadsDir!.path, '${id}_$fileName');
    final savedFile = await originalFile.copy(savedFilePath);

    // Create pending upload record
    final pendingUpload = PendingUpload(
      id: id,
      filePath: savedFile.path,
      fileName: fileName,
      userId: userId,
      subjectId: subjectId,
      examDate: examDate,
      failedAt: DateTime.now(),
      attemptCount: 0,
      lastError: errorMessage,
    );

    // Load existing pending uploads
    final pendingUploads = await getPendingUploads();

    // Add new upload
    pendingUploads.add(pendingUpload);

    // Save to cache
    await _savePendingUploads(pendingUploads);

    Logger.info('💾 Saved failed upload for later retry: $fileName (ID: $id)');

    return pendingUpload;
  }

  /// Get all pending uploads
  Future<List<PendingUpload>> getPendingUploads() async {
    if (_cacheFile == null) {
      await initialize();
    }

    if (!await _cacheFile!.exists()) {
      return [];
    }

    try {
      final jsonString = await _cacheFile!.readAsString();
      final List<dynamic> jsonList = json.decode(jsonString);

      return jsonList
          .map((json) => PendingUpload.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error('❌ Error reading pending uploads: $e');
      return [];
    }
  }

  /// Get pending uploads for a specific user
  Future<List<PendingUpload>> getPendingUploadsForUser(String userId) async {
    final allUploads = await getPendingUploads();
    return allUploads.where((upload) => upload.userId == userId).toList();
  }

  /// Update a pending upload (e.g., increment attempt count)
  Future<void> updatePendingUpload(PendingUpload upload) async {
    final pendingUploads = await getPendingUploads();
    final index = pendingUploads.indexWhere((u) => u.id == upload.id);

    if (index != -1) {
      pendingUploads[index] = upload;
      await _savePendingUploads(pendingUploads);
    }
  }

  /// Remove a pending upload (after successful upload)
  Future<void> removePendingUpload(String uploadId) async {
    final pendingUploads = await getPendingUploads();
    pendingUploads.removeWhere((upload) => upload.id == uploadId);

    await _savePendingUploads(pendingUploads);

    // Delete the cached file
    final upload = pendingUploads.firstWhere(
      (u) => u.id == uploadId,
      orElse: () => throw Exception('Upload not found'),
    );

    try {
      final file = File(upload.filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      Logger.warning('⚠️ Could not delete cached upload file: $e');
    }

    Logger.info('🗑️ Removed pending upload: $uploadId');
  }

  /// Get count of pending uploads
  Future<int> getPendingCount() async {
    final uploads = await getPendingUploads();
    return uploads.length;
  }

  /// Clear all pending uploads
  Future<void> clearAll() async {
    if (_cacheFile == null || _uploadsDir == null) {
      await initialize();
    }

    // Delete cache file
    if (await _cacheFile!.exists()) {
      await _cacheFile!.delete();
    }

    // Delete all cached upload files
    if (await _uploadsDir!.exists()) {
      await _uploadsDir!.delete(recursive: true);
      await _uploadsDir!.create(recursive: true);
    }

    Logger.info('🗑️ Cleared all pending uploads');
  }

  /// Save pending uploads to cache file
  Future<void> _savePendingUploads(List<PendingUpload> uploads) async {
    if (_cacheFile == null) {
      await initialize();
    }

    final jsonList = uploads.map((upload) => upload.toJson()).toList();
    final jsonString = json.encode(jsonList);

    await _cacheFile!.writeAsString(jsonString);
  }
}
