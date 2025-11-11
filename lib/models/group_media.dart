import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents the type of media content
enum MediaType {
  image,
  video,
  file,
}

/// Represents a media item shared in a group
class GroupMedia {
  final String id;
  final String messageId;
  final String groupId;
  final String senderId;
  final String senderName;
  final String url;
  final MediaType type;
  final String? mimeType;
  final String? fileName;
  final int? fileSize;
  final DateTime timestamp;
  final String? thumbnailUrl;

  const GroupMedia({
    required this.id,
    required this.messageId,
    required this.groupId,
    required this.senderId,
    required this.senderName,
    required this.url,
    required this.type,
    this.mimeType,
    this.fileName,
    this.fileSize,
    required this.timestamp,
    this.thumbnailUrl,
  });

  /// Get file extension from URL or filename
  String? get fileExtension {
    final name = fileName ?? url;
    final lastDot = name.lastIndexOf('.');
    if (lastDot != -1 && lastDot < name.length - 1) {
      return name.substring(lastDot + 1).toUpperCase();
    }
    return null;
  }

  /// Get human-readable file size
  String get formattedFileSize {
    if (fileSize == null) return 'Unknown size';

    final kb = fileSize! / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(1)} KB';
    }

    final mb = kb / 1024;
    if (mb < 1024) {
      return '${mb.toStringAsFixed(1)} MB';
    }

    final gb = mb / 1024;
    return '${gb.toStringAsFixed(1)} GB';
  }

  /// Check if this is an image
  bool get isImage => type == MediaType.image;

  /// Check if this is a video
  bool get isVideo => type == MediaType.video;

  /// Check if this is a file
  bool get isFile => type == MediaType.file;

  /// Get display name for the media
  String get displayName {
    if (fileName != null && fileName!.isNotEmpty) {
      return fileName!;
    }

    // Generate a name based on type and timestamp
    final dateStr = timestamp.toString().split('.')[0].replaceAll(':', '-');
    switch (type) {
      case MediaType.image:
        return 'Image_$dateStr';
      case MediaType.video:
        return 'Video_$dateStr';
      case MediaType.file:
        return 'File_$dateStr';
    }
  }

  /// Determine media type from MIME type or file extension
  static MediaType getMediaType(String? mimeType, String? fileName) {
    // Check MIME type first
    if (mimeType != null) {
      if (mimeType.startsWith('image/')) {
        return MediaType.image;
      } else if (mimeType.startsWith('video/')) {
        return MediaType.video;
      }
    }

    // Check file extension
    if (fileName != null) {
      final extension = fileName.split('.').last.toLowerCase();

      // Image extensions
      if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg']
          .contains(extension)) {
        return MediaType.image;
      }

      // Video extensions
      if (['mp4', 'mov', 'avi', 'mkv', 'webm', 'flv', 'wmv']
          .contains(extension)) {
        return MediaType.video;
      }
    }

    // Default to file
    return MediaType.file;
  }

  /// Create a GroupMedia from a message document
  factory GroupMedia.fromMessage(
    DocumentSnapshot messageDoc,
    String groupId,
  ) {
    final data = messageDoc.data() as Map<String, dynamic>;

    // Extract media information from message
    final attachments = data['attachments'] as List<dynamic>?;
    if (attachments == null || attachments.isEmpty) {
      throw Exception('Message has no attachments');
    }

    final attachment = attachments[0] as Map<String, dynamic>;
    final url = attachment['url'] as String;
    final mimeType = attachment['mimeType'] as String?;
    final fileName = attachment['fileName'] as String?;
    final fileSize = attachment['fileSize'] as int?;
    final thumbnailUrl = attachment['thumbnailUrl'] as String?;

    final type = getMediaType(mimeType, fileName);

    return GroupMedia(
      id: messageDoc.id,
      messageId: messageDoc.id,
      groupId: groupId,
      senderId: data['senderId'] as String,
      senderName: data['senderName'] as String,
      url: url,
      type: type,
      mimeType: mimeType,
      fileName: fileName,
      fileSize: fileSize,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      thumbnailUrl: thumbnailUrl,
    );
  }

  /// Convert media type to string for filtering
  static String mediaTypeToString(MediaType type) {
    switch (type) {
      case MediaType.image:
        return 'image';
      case MediaType.video:
        return 'video';
      case MediaType.file:
        return 'file';
    }
  }

  /// Convert string to media type
  static MediaType? mediaTypeFromString(String? type) {
    if (type == null) return null;
    switch (type.toLowerCase()) {
      case 'image':
        return MediaType.image;
      case 'video':
        return MediaType.video;
      case 'file':
        return MediaType.file;
      default:
        return null;
    }
  }

  /// Create a copy with updated fields
  GroupMedia copyWith({
    String? id,
    String? messageId,
    String? groupId,
    String? senderId,
    String? senderName,
    String? url,
    MediaType? type,
    String? mimeType,
    String? fileName,
    int? fileSize,
    DateTime? timestamp,
    String? thumbnailUrl,
  }) {
    return GroupMedia(
      id: id ?? this.id,
      messageId: messageId ?? this.messageId,
      groupId: groupId ?? this.groupId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      url: url ?? this.url,
      type: type ?? this.type,
      mimeType: mimeType ?? this.mimeType,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      timestamp: timestamp ?? this.timestamp,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    );
  }

  @override
  String toString() {
    return 'GroupMedia(id: $id, type: $type, fileName: $fileName, '
        'sender: $senderName, timestamp: $timestamp)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is GroupMedia &&
        other.id == id &&
        other.messageId == messageId &&
        other.groupId == groupId &&
        other.senderId == senderId &&
        other.url == url;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        messageId.hashCode ^
        groupId.hashCode ^
        senderId.hashCode ^
        url.hashCode;
  }
}
