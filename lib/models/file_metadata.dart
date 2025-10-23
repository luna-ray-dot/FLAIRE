import 'package:cloud_firestore/cloud_firestore.dart';

enum FileStatus {
  uploading,
  uploaded,
  processing,
  processed,
  failed,
  deleted,
}

class FileMetadata {

  FileMetadata({
    required this.id,
    required this.userId,
    required this.fileName,
    required this.fileSize,
    required this.fileType,
    required this.mimeType,
    required this.uploadDate,
    this.updatedAt,
    required this.status,
    this.storagePath,
    this.downloadUrl,
    this.thumbnailUrl,
    this.folder,
    this.processedSize,
    required this.metadata,
    this.tags = const [],
    this.isPublic = false,
    this.downloadCount = 0,
    this.lastAccessedAt,
  });

  factory FileMetadata.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return FileMetadata(
      id: doc.id,
      userId: data['userId'] ?? '',
      fileName: data['fileName'] ?? '',
      fileSize: data['fileSize'] ?? 0,
      fileType: data['fileType'] ?? 'unknown',
      mimeType: data['mimeType'] ?? '',
      uploadDate: (data['uploadDate'] as Timestamp).toDate(),
      updatedAt: data['updatedAt'] != null ? (data['updatedAt'] as Timestamp).toDate() : null,
      status: FileStatus.values.firstWhere(
        (status) => status.toString().split('.').last == data['status'],
        orElse: () => FileStatus.uploading,
      ),
      storagePath: data['storagePath'],
      downloadUrl: data['downloadUrl'],
      thumbnailUrl: data['thumbnailUrl'],
      folder: data['folder'],
      processedSize: data['processedSize'],
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
      tags: List<String>.from(data['tags'] ?? []),
      isPublic: data['isPublic'] ?? false,
      downloadCount: data['downloadCount'] ?? 0,
      lastAccessedAt: data['lastAccessedAt'] != null ? (data['lastAccessedAt'] as Timestamp).toDate() : null,
    );
  }

  /// Create from Map
  factory FileMetadata.fromMap(Map<String, dynamic> data) {
    return FileMetadata(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      fileName: data['fileName'] ?? '',
      fileSize: data['fileSize'] ?? 0,
      fileType: data['fileType'] ?? 'unknown',
      mimeType: data['mimeType'] ?? '',
      uploadDate: data['uploadDate'] is Timestamp 
          ? (data['uploadDate'] as Timestamp).toDate()
          : data['uploadDate'] is String
              ? DateTime.parse(data['uploadDate'])
              : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : data['updatedAt'] is String
              ? DateTime.parse(data['updatedAt'])
              : null,
      status: FileStatus.values.firstWhere(
        (status) => status.toString().split('.').last == data['status'],
        orElse: () => FileStatus.uploading,
      ),
      storagePath: data['storagePath'],
      downloadUrl: data['downloadUrl'],
      thumbnailUrl: data['thumbnailUrl'],
      folder: data['folder'],
      processedSize: data['processedSize'],
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
      tags: List<String>.from(data['tags'] ?? []),
      isPublic: data['isPublic'] ?? false,
      downloadCount: data['downloadCount'] ?? 0,
      lastAccessedAt: data['lastAccessedAt'] is Timestamp
          ? (data['lastAccessedAt'] as Timestamp).toDate()
          : data['lastAccessedAt'] is String
              ? DateTime.parse(data['lastAccessedAt'])
              : null,
    );
  }
  final String id;
  final String userId;
  final String fileName;
  final int fileSize;
  final String fileType;
  final String mimeType;
  final DateTime uploadDate;
  final DateTime? updatedAt;
  final FileStatus status;
  final String? storagePath;
  final String? downloadUrl;
  final String? thumbnailUrl;
  final String? folder;
  final int? processedSize;
  final Map<String, dynamic> metadata;
  final List<String> tags;
  final bool isPublic;
  final int downloadCount;
  final DateTime? lastAccessedAt;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'fileName': fileName,
      'fileSize': fileSize,
      'fileType': fileType,
      'mimeType': mimeType,
      'uploadDate': Timestamp.fromDate(uploadDate),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'status': status.toString().split('.').last,
      'storagePath': storagePath,
      'downloadUrl': downloadUrl,
      'thumbnailUrl': thumbnailUrl,
      'folder': folder,
      'processedSize': processedSize,
      'metadata': metadata,
      'tags': tags,
      'isPublic': isPublic,
      'downloadCount': downloadCount,
      'lastAccessedAt': lastAccessedAt != null ? Timestamp.fromDate(lastAccessedAt!) : null,
    };
  }

  FileMetadata copyWith({
    String? id,
    String? userId,
    String? fileName,
    int? fileSize,
    String? fileType,
    String? mimeType,
    DateTime? uploadDate,
    DateTime? updatedAt,
    FileStatus? status,
    String? storagePath,
    String? downloadUrl,
    String? thumbnailUrl,
    String? folder,
    int? processedSize,
    Map<String, dynamic>? metadata,
    List<String>? tags,
    bool? isPublic,
    int? downloadCount,
    DateTime? lastAccessedAt,
  }) {
    return FileMetadata(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      fileType: fileType ?? this.fileType,
      mimeType: mimeType ?? this.mimeType,
      uploadDate: uploadDate ?? this.uploadDate,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
      storagePath: storagePath ?? this.storagePath,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      folder: folder ?? this.folder,
      processedSize: processedSize ?? this.processedSize,
      metadata: metadata ?? this.metadata,
      tags: tags ?? this.tags,
      isPublic: isPublic ?? this.isPublic,
      downloadCount: downloadCount ?? this.downloadCount,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
    );
  }

  // Helper methods
  bool get isImage => fileType == 'images';
  bool get isVideo => fileType == 'videos';
  bool get isAudio => fileType == 'audio';
  bool get isDocument => fileType == 'documents';
  bool get isArchive => fileType == 'archives';
  bool get isFolder => fileType == 'folder';

  String get fileSizeFormatted {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    if (fileSize < 1024 * 1024 * 1024) return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  String get processedSizeFormatted {
    if (processedSize == null) return '';
    if (processedSize! < 1024) return '${processedSize!} B';
    if (processedSize! < 1024 * 1024) return '${(processedSize! / 1024).toStringAsFixed(1)} KB';
    if (processedSize! < 1024 * 1024 * 1024) return '${(processedSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(processedSize! / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  double get compressionRatio {
    if (processedSize == null || fileSize == 0) return 1.0;
    return processedSize! / fileSize;
  }

  bool get isCompressed => processedSize != null && processedSize! < fileSize;
}

