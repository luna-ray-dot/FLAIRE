/// Model for uploaded files
class UploadedFile {
  final String id;
  final String name;
  final String path;
  final String? downloadUrl;
  final int size;
  final FileType fileType;
  final String? mimeType;
  final DateTime uploadedAt;
  final String userId;
  final String? conversationId;
  final Map<String, dynamic>? metadata;

  UploadedFile({
    required this.id,
    required this.name,
    required this.path,
    this.downloadUrl,
    required this.size,
    required this.fileType,
    this.mimeType,
    required this.uploadedAt,
    required this.userId,
    this.conversationId,
    this.metadata,
  });

  /// Get file extension
  String get extension {
    return name.split('.').last.toLowerCase();
  }

  /// Get formatted file size
  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(2)} KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// Check if file is an image
  bool get isImage => fileType == FileType.image;

  /// Check if file is a document
  bool get isDocument =>
      fileType == FileType.pdf ||
      fileType == FileType.word ||
      fileType == FileType.excel ||
      fileType == FileType.powerpoint;

  /// Check if file is text-based
  bool get isText => fileType == FileType.text || fileType == FileType.csv;

  /// Create from JSON
  factory UploadedFile.fromJson(Map<String, dynamic> json) {
    return UploadedFile(
      id: json['id'] as String,
      name: json['name'] as String,
      path: json['path'] as String,
      downloadUrl: json['downloadUrl'] as String?,
      size: json['size'] as int,
      fileType: FileType.fromString(json['fileType'] as String),
      mimeType: json['mimeType'] as String?,
      uploadedAt: DateTime.parse(json['uploadedAt'] as String),
      userId: json['userId'] as String,
      conversationId: json['conversationId'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'path': path,
      'downloadUrl': downloadUrl,
      'size': size,
      'fileType': fileType.value,
      'mimeType': mimeType,
      'uploadedAt': uploadedAt.toIso8601String(),
      'userId': userId,
      'conversationId': conversationId,
      'metadata': metadata,
    };
  }

  /// Create a copy with updated fields
  UploadedFile copyWith({
    String? id,
    String? name,
    String? path,
    String? downloadUrl,
    int? size,
    FileType? fileType,
    String? mimeType,
    DateTime? uploadedAt,
    String? userId,
    String? conversationId,
    Map<String, dynamic>? metadata,
  }) {
    return UploadedFile(
      id: id ?? this.id,
      name: name ?? this.name,
      path: path ?? this.path,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      size: size ?? this.size,
      fileType: fileType ?? this.fileType,
      mimeType: mimeType ?? this.mimeType,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      userId: userId ?? this.userId,
      conversationId: conversationId ?? this.conversationId,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  String toString() {
    return 'UploadedFile(id: $id, name: $name, size: $formattedSize, '
        'type: ${fileType.value})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UploadedFile && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Enum for file types
enum FileType {
  image('image'),
  pdf('pdf'),
  word('word'),
  excel('excel'),
  powerpoint('powerpoint'),
  text('text'),
  csv('csv'),
  video('video'),
  audio('audio'),
  archive('archive'),
  other('other');

  final String value;
  const FileType(this.value);

  /// Get FileType from string
  static FileType fromString(String value) {
    return FileType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => FileType.other,
    );
  }

  /// Get FileType from MIME type
  static FileType fromMimeType(String? mimeType) {
    if (mimeType == null) return FileType.other;

    if (mimeType.startsWith('image/')) return FileType.image;
    if (mimeType.startsWith('video/')) return FileType.video;
    if (mimeType.startsWith('audio/')) return FileType.audio;
    if (mimeType.startsWith('text/')) return FileType.text;

    if (mimeType == 'application/pdf') return FileType.pdf;

    if (mimeType.contains('word') ||
        mimeType.contains('msword') ||
        mimeType ==
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document') {
      return FileType.word;
    }

    if (mimeType.contains('excel') ||
        mimeType.contains('spreadsheet') ||
        mimeType ==
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet') {
      return FileType.excel;
    }

    if (mimeType.contains('powerpoint') ||
        mimeType.contains('presentation') ||
        mimeType ==
            'application/vnd.openxmlformats-officedocument.presentationml.presentation') {
      return FileType.powerpoint;
    }

    if (mimeType == 'text/csv') return FileType.csv;

    if (mimeType.contains('zip') ||
        mimeType.contains('rar') ||
        mimeType.contains('archive') ||
        mimeType.contains('compressed')) {
      return FileType.archive;
    }

    return FileType.other;
  }

  /// Get FileType from file extension
  static FileType fromExtension(String extension) {
    final ext = extension.toLowerCase().replaceAll('.', '');

    switch (ext) {
      // Images
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'bmp':
      case 'webp':
      case 'svg':
        return FileType.image;

      // Documents
      case 'pdf':
        return FileType.pdf;
      case 'doc':
      case 'docx':
        return FileType.word;
      case 'xls':
      case 'xlsx':
        return FileType.excel;
      case 'ppt':
      case 'pptx':
        return FileType.powerpoint;

      // Text
      case 'txt':
      case 'md':
      case 'log':
        return FileType.text;
      case 'csv':
        return FileType.csv;

      // Media
      case 'mp4':
      case 'mov':
      case 'avi':
      case 'mkv':
      case 'webm':
        return FileType.video;
      case 'mp3':
      case 'wav':
      case 'ogg':
      case 'm4a':
      case 'flac':
        return FileType.audio;

      // Archives
      case 'zip':
      case 'rar':
      case '7z':
      case 'tar':
      case 'gz':
        return FileType.archive;

      default:
        return FileType.other;
    }
  }

  /// Get icon name for file type
  String get iconName {
    switch (this) {
      case FileType.image:
        return 'image';
      case FileType.pdf:
        return 'picture_as_pdf';
      case FileType.word:
        return 'description';
      case FileType.excel:
        return 'table_chart';
      case FileType.powerpoint:
        return 'slideshow';
      case FileType.text:
        return 'text_snippet';
      case FileType.csv:
        return 'grid_on';
      case FileType.video:
        return 'video_file';
      case FileType.audio:
        return 'audio_file';
      case FileType.archive:
        return 'folder_zip';
      case FileType.other:
        return 'insert_drive_file';
    }
  }
}
