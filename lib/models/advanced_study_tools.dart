import 'package:cloud_firestore/cloud_firestore.dart';

/// Citation model
class Citation {
  Citation({
    required this.id,
    required this.title,
    required this.author,
    required this.source,
    required this.url,
    required this.citationStyle,
    this.notes,
    this.tags,
    required this.createdAt,
    required this.lastUpdated,
  });

  factory Citation.fromJson(Map<String, dynamic> json) {
    return Citation(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      author: json['author'] ?? '',
      source: json['source'] ?? '',
      url: json['url'] ?? '',
      citationStyle: json['citationStyle'] ?? 'APA',
      notes: json['notes'],
      tags: json['tags'],
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      lastUpdated: json['lastUpdated'] != null
          ? (json['lastUpdated'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  final String id;
  final String title;
  final String author;
  final String source;
  final String url;
  final String citationStyle;
  final String? notes;
  final String? tags;
  final DateTime createdAt;
  final DateTime lastUpdated;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'source': source,
      'url': url,
      'citationStyle': citationStyle,
      'notes': notes,
      'tags': tags,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Research source model
class ResearchSource {
  ResearchSource({
    required this.id,
    required this.title,
    required this.url,
    required this.sourceType,
    this.author,
    this.description,
    this.notes,
    this.tags,
    required this.isVerified,
    required this.reliabilityScore,
    required this.createdAt,
    required this.lastUpdated,
  });

  factory ResearchSource.fromJson(Map<String, dynamic> json) {
    return ResearchSource(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      url: json['url'] ?? '',
      sourceType: json['sourceType'] ?? json['type'] ?? 'academic',
      author: json['author'],
      description: json['description'],
      notes: json['notes'],
      tags: json['tags'],
      isVerified: json['isVerified'] ?? false,
      reliabilityScore: (json['reliabilityScore'] ?? 0.0).toDouble(),
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      lastUpdated: json['lastUpdated'] != null
          ? (json['lastUpdated'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  final String id;
  final String title;
  final String url;
  final String sourceType; // 'academic', 'news', 'blog', 'expert', 'government'
  final String? author;
  final String? description;
  final String? notes;
  final String? tags;
  final bool isVerified;
  final double reliabilityScore; // 0.0 to 1.0
  final DateTime createdAt;
  final DateTime lastUpdated;

  /// Alias for sourceType to match UI expectations
  String get type => sourceType;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'url': url,
      'sourceType': sourceType,
      'type': sourceType, // Include both for compatibility
      'author': author,
      'description': description,
      'notes': notes,
      'tags': tags,
      'isVerified': isVerified,
      'reliabilityScore': reliabilityScore,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Bibliography entry model
class BibliographyEntry {
  BibliographyEntry({
    required this.id,
    required this.sourceId,
    required this.citationStyle,
    required this.formattedCitation,
    this.title = '',
    this.author = '',
    this.source,
    this.year,
    this.url,
    required this.createdAt,
  });

  factory BibliographyEntry.fromJson(Map<String, dynamic> json) {
    return BibliographyEntry(
      id: json['id'] ?? '',
      sourceId: json['sourceId'] ?? '',
      citationStyle: json['citationStyle'] ?? 'APA',
      formattedCitation: json['formattedCitation'] ?? '',
      title: json['title'] ?? '',
      author: json['author'] ?? '',
      source: json['source'],
      year: json['year'],
      url: json['url'],
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  final String id;
  final String sourceId;
  final String citationStyle;
  final String formattedCitation;
  final String title;
  final String author;
  final String? source;
  final int? year;
  final String? url;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sourceId': sourceId,
      'citationStyle': citationStyle,
      'formattedCitation': formattedCitation,
      'title': title,
      'author': author,
      'source': source,
      'year': year,
      'url': url,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Copy with modified fields
  BibliographyEntry copyWith({
    String? id,
    String? sourceId,
    String? citationStyle,
    String? formattedCitation,
    String? title,
    String? author,
    String? source,
    int? year,
    String? url,
    DateTime? createdAt,
  }) {
    return BibliographyEntry(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      citationStyle: citationStyle ?? this.citationStyle,
      formattedCitation: formattedCitation ?? this.formattedCitation,
      title: title ?? this.title,
      author: author ?? this.author,
      source: source ?? this.source,
      year: year ?? this.year,
      url: url ?? this.url,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Research suggestion model
class ResearchSuggestion {
  ResearchSuggestion({
    required this.id,
    required this.title,
    required this.description,
    required this.url,
    required this.sourceType,
    required this.relevanceScore,
    required this.createdAt,
  });

  factory ResearchSuggestion.fromJson(Map<String, dynamic> json) {
    return ResearchSuggestion(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      url: json['url'] ?? '',
      sourceType: json['sourceType'] ?? 'academic',
      relevanceScore: (json['relevanceScore'] ?? 0.0).toDouble(),
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  final String id;
  final String title;
  final String description;
  final String url;
  final String sourceType;
  final double relevanceScore; // 0.0 to 1.0
  final DateTime createdAt;

  /// Alias for sourceType to match UI expectations
  String get type => sourceType;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'url': url,
      'sourceType': sourceType,
      'relevanceScore': relevanceScore,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

/// Plagiarism check result model
class PlagiarismCheckResult {
  PlagiarismCheckResult({
    required this.id,
    required this.text,
    required this.plagiarismPercentage,
    required this.isPlagiarized,
    required this.matches,
    required this.suggestions,
    required this.checkedAt,
  });

  factory PlagiarismCheckResult.empty() {
    return PlagiarismCheckResult(
      id: '',
      text: '',
      plagiarismPercentage: 0.0,
      isPlagiarized: false,
      matches: [],
      suggestions: [],
      checkedAt: DateTime.now(),
    );
  }

  factory PlagiarismCheckResult.fromJson(Map<String, dynamic> json) {
    return PlagiarismCheckResult(
      id: json['id'] ?? '',
      text: json['text'] ?? '',
      plagiarismPercentage: (json['plagiarismPercentage'] ?? 0.0).toDouble(),
      isPlagiarized: json['isPlagiarized'] ?? false,
      matches: (json['matches'] as List<dynamic>?)
              ?.map((match) => PlagiarismMatch.fromJson(match))
              .toList() ??
          [],
      suggestions: List<String>.from(json['suggestions'] ?? []),
      checkedAt: json['checkedAt'] != null
          ? (json['checkedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  final String id;
  final String text;
  final double plagiarismPercentage;
  final bool isPlagiarized;
  final List<PlagiarismMatch> matches;
  final List<String> suggestions;
  final DateTime checkedAt;

  /// Originality score (100 - plagiarismPercentage)
  int get originalityScore => (100 - plagiarismPercentage).round();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'plagiarismPercentage': plagiarismPercentage,
      'isPlagiarized': isPlagiarized,
      'matches': matches.map((m) => m.toJson()).toList(),
      'suggestions': suggestions,
      'checkedAt': Timestamp.fromDate(checkedAt),
    };
  }
}

/// Plagiarism match model
class PlagiarismMatch {
  PlagiarismMatch({
    required this.source,
    required this.url,
    required this.similarity,
    required this.startIndex,
    required this.endIndex,
    required this.matchedText,
  });

  factory PlagiarismMatch.fromJson(Map<String, dynamic> json) {
    return PlagiarismMatch(
      source: json['source'] ?? '',
      url: json['url'] ?? '',
      similarity: (json['similarity'] ?? 0.0).toDouble(),
      startIndex: json['startIndex'] ?? 0,
      endIndex: json['endIndex'] ?? 0,
      matchedText: json['matchedText'] ?? '',
    );
  }
  final String source;
  final String url;
  final double similarity;
  final int startIndex;
  final int endIndex;
  final String matchedText;

  /// Alias for source to match UI expectations
  String get sourceTitle => source;

  Map<String, dynamic> toJson() {
    return {
      'source': source,
      'url': url,
      'similarity': similarity,
      'startIndex': startIndex,
      'endIndex': endIndex,
      'matchedText': matchedText,
    };
  }
}

/// Research settings model
class ResearchSettings {
  ResearchSettings({
    required this.citationStyle,
    required this.autoSave,
    required this.enableSourceVerification,
    required this.enablePlagiarismCheck,
    required this.enableAutoCitation,
    required this.enableResearchSuggestions,
    required this.enableSourceTracking,
    required this.enableNoteTaking,
    required this.enableHighlighting,
    required this.enableBookmarking,
    required this.lastUpdated,
  });

  factory ResearchSettings.defaultSettings() {
    return ResearchSettings(
      citationStyle: 'APA',
      autoSave: true,
      enableSourceVerification: true,
      enablePlagiarismCheck: false,
      enableAutoCitation: true,
      enableResearchSuggestions: true,
      enableSourceTracking: true,
      enableNoteTaking: true,
      enableHighlighting: true,
      enableBookmarking: true,
      lastUpdated: DateTime.now(),
    );
  }

  factory ResearchSettings.fromJson(Map<String, dynamic> json) {
    return ResearchSettings(
      citationStyle: json['citationStyle'] ?? 'APA',
      autoSave: json['autoSave'] ?? true,
      enableSourceVerification: json['enableSourceVerification'] ?? true,
      enablePlagiarismCheck: json['enablePlagiarismCheck'] ?? false,
      enableAutoCitation: json['enableAutoCitation'] ?? true,
      enableResearchSuggestions: json['enableResearchSuggestions'] ?? true,
      enableSourceTracking: json['enableSourceTracking'] ?? true,
      enableNoteTaking: json['enableNoteTaking'] ?? true,
      enableHighlighting: json['enableHighlighting'] ?? true,
      enableBookmarking: json['enableBookmarking'] ?? true,
      lastUpdated: json['lastUpdated'] != null
          ? (json['lastUpdated'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  final String citationStyle; // 'APA', 'MLA', 'Chicago', 'Harvard'
  final bool autoSave;
  final bool enableSourceVerification;
  final bool enablePlagiarismCheck;
  final bool enableAutoCitation;
  final bool enableResearchSuggestions;
  final bool enableSourceTracking;
  final bool enableNoteTaking;
  final bool enableHighlighting;
  final bool enableBookmarking;
  final DateTime lastUpdated;

  Map<String, dynamic> toJson() {
    return {
      'citationStyle': citationStyle,
      'autoSave': autoSave,
      'enableSourceVerification': enableSourceVerification,
      'enablePlagiarismCheck': enablePlagiarismCheck,
      'enableAutoCitation': enableAutoCitation,
      'enableResearchSuggestions': enableResearchSuggestions,
      'enableSourceTracking': enableSourceTracking,
      'enableNoteTaking': enableNoteTaking,
      'enableHighlighting': enableHighlighting,
      'enableBookmarking': enableBookmarking,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Research statistics model
class ResearchStatistics {
  ResearchStatistics({
    required this.totalCitations,
    required this.totalSources,
    required this.verifiedSources,
    required this.bibliographyEntries,
    required this.averageReliabilityScore,
    required this.lastUpdated,
  });

  factory ResearchStatistics.fromJson(Map<String, dynamic> json) {
    return ResearchStatistics(
      totalCitations: json['totalCitations'] ?? 0,
      totalSources: json['totalSources'] ?? 0,
      verifiedSources: json['verifiedSources'] ?? 0,
      bibliographyEntries: json['bibliographyEntries'] ?? 0,
      averageReliabilityScore:
          (json['averageReliabilityScore'] ?? 0.0).toDouble(),
      lastUpdated: json['lastUpdated'] != null
          ? (json['lastUpdated'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  final int totalCitations;
  final int totalSources;
  final int verifiedSources;
  final int bibliographyEntries;
  final double averageReliabilityScore;
  final DateTime lastUpdated;

  Map<String, dynamic> toJson() {
    return {
      'totalCitations': totalCitations,
      'totalSources': totalSources,
      'verifiedSources': verifiedSources,
      'bibliographyEntries': bibliographyEntries,
      'averageReliabilityScore': averageReliabilityScore,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Research note model
class ResearchNote {
  ResearchNote({
    required this.id,
    required this.sourceId,
    required this.content,
    this.highlight,
    this.tags,
    required this.createdAt,
    required this.lastUpdated,
  });

  factory ResearchNote.fromJson(Map<String, dynamic> json) {
    return ResearchNote(
      id: json['id'] ?? '',
      sourceId: json['sourceId'] ?? '',
      content: json['content'] ?? '',
      highlight: json['highlight'],
      tags: json['tags'],
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      lastUpdated: json['lastUpdated'] != null
          ? (json['lastUpdated'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  final String id;
  final String sourceId;
  final String content;
  final String? highlight;
  final String? tags;
  final DateTime createdAt;
  final DateTime lastUpdated;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sourceId': sourceId,
      'content': content,
      'highlight': highlight,
      'tags': tags,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Research bookmark model
class ResearchBookmark {
  ResearchBookmark({
    required this.id,
    required this.sourceId,
    required this.title,
    this.description,
    this.tags,
    required this.createdAt,
  });

  factory ResearchBookmark.fromJson(Map<String, dynamic> json) {
    return ResearchBookmark(
      id: json['id'] ?? '',
      sourceId: json['sourceId'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      tags: json['tags'],
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  final String id;
  final String sourceId;
  final String title;
  final String? description;
  final String? tags;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sourceId': sourceId,
      'title': title,
      'description': description,
      'tags': tags,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
