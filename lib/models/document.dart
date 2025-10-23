import 'package:cloud_firestore/cloud_firestore.dart';

class Document {

  Document({
    required this.id,
    required this.userId,
    required this.subjectId,
    required this.fileName,
    required this.fileUrl,
    required this.fileSize,
    required this.uploadedAt,
    required this.processingStatus,
    required this.totalPages,
    required this.extractedTopics,
    required this.generatedCardCount,
    this.aiAnalysis,
    this.updatedAt,
  });

  factory Document.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return Document(
      id: doc.id,
      userId: data['userId'] ?? '',
      subjectId: data['subjectId'] ?? '',
      fileName: data['fileName'] ?? '',
      fileUrl: data['fileUrl'] ?? '',
      fileSize: data['fileSize'] ?? 0,
      uploadedAt: (data['uploadedAt'] as Timestamp).toDate(),
      processingStatus: ProcessingStatus.values.firstWhere(
        (status) => status.toString().split('.').last == data['processingStatus'],
        orElse: () => ProcessingStatus.pending,
      ),
      totalPages: data['totalPages'] ?? 0,
      extractedTopics: List<String>.from(data['extractedTopics'] ?? []),
      generatedCardCount: data['generatedCardCount'] ?? 0,
      aiAnalysis: data['aiAnalysis'] != null ? Map<String, dynamic>.from(data['aiAnalysis']) : null,
      updatedAt: data['updatedAt'] != null ? (data['updatedAt'] as Timestamp).toDate() : null,
    );
  }

  /// Create from Map
  factory Document.fromMap(Map<String, dynamic> data) {
    return Document(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      subjectId: data['subjectId'] ?? '',
      fileName: data['fileName'] ?? '',
      fileUrl: data['fileUrl'] ?? '',
      fileSize: data['fileSize'] ?? 0,
      uploadedAt: data['uploadedAt'] is Timestamp 
          ? (data['uploadedAt'] as Timestamp).toDate()
          : data['uploadedAt'] is String
              ? DateTime.parse(data['uploadedAt'])
              : DateTime.now(),
      processingStatus: ProcessingStatus.values.firstWhere(
        (status) => status.toString().split('.').last == data['processingStatus'],
        orElse: () => ProcessingStatus.pending,
      ),
      totalPages: data['totalPages'] ?? 0,
      extractedTopics: List<String>.from(data['extractedTopics'] ?? []),
      generatedCardCount: data['generatedCardCount'] ?? 0,
      aiAnalysis: data['aiAnalysis'] != null ? Map<String, dynamic>.from(data['aiAnalysis']) : null,
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : data['updatedAt'] is String
              ? DateTime.parse(data['updatedAt'])
              : null,
    );
  }
  final String id;
  final String userId;
  final String subjectId;
  final String fileName;
  final String fileUrl;
  final int fileSize;
  final DateTime uploadedAt;
  final ProcessingStatus processingStatus;
  final int totalPages;
  final List<String> extractedTopics;
  final int generatedCardCount;
  final Map<String, dynamic>? aiAnalysis;
  final DateTime? updatedAt;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'subjectId': subjectId,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileSize': fileSize,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'processingStatus': processingStatus.toString().split('.').last,
      'totalPages': totalPages,
      'extractedTopics': extractedTopics,
      'generatedCardCount': generatedCardCount,
      'aiAnalysis': aiAnalysis,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  Document copyWith({
    String? id,
    String? userId,
    String? subjectId,
    String? fileName,
    String? fileUrl,
    int? fileSize,
    DateTime? uploadedAt,
    ProcessingStatus? processingStatus,
    int? totalPages,
    List<String>? extractedTopics,
    int? generatedCardCount,
    Map<String, dynamic>? aiAnalysis,
    DateTime? updatedAt,
  }) {
    return Document(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subjectId: subjectId ?? this.subjectId,
      fileName: fileName ?? this.fileName,
      fileUrl: fileUrl ?? this.fileUrl,
      fileSize: fileSize ?? this.fileSize,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      processingStatus: processingStatus ?? this.processingStatus,
      totalPages: totalPages ?? this.totalPages,
      extractedTopics: extractedTopics ?? this.extractedTopics,
      generatedCardCount: generatedCardCount ?? this.generatedCardCount,
      aiAnalysis: aiAnalysis ?? this.aiAnalysis,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

enum ProcessingStatus {
  pending,
  processing,
  completed,
  failed,
}

