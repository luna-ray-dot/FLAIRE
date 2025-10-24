/// Podcast Recommendation Model
/// Represents a podcast recommendation for audio learning
class PodcastRecommendation {
  final String id;
  final String title;
  final String? author;
  final String description;
  final String? imageUrl;
  final List<String> subjects;
  final double rating;
  final String? audioUrl;
  final String? url; // Podcast URL/link
  final Duration? duration;
  final DateTime? publishedDate;
  final bool isFavorite;

  PodcastRecommendation({
    required this.id,
    required this.title,
    this.author,
    required this.description,
    this.imageUrl,
    required this.subjects,
    required this.rating,
    this.audioUrl,
    this.url,
    this.duration,
    this.publishedDate,
    this.isFavorite = false,
  });

  /// Create from JSON/Map
  factory PodcastRecommendation.fromMap(Map<String, dynamic> map) {
    return PodcastRecommendation(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      author: map['author'],
      description: map['description'] ?? '',
      imageUrl: map['imageUrl'],
      subjects: List<String>.from(map['subjects'] ?? []),
      rating: (map['rating'] ?? 0.0).toDouble(),
      audioUrl: map['audioUrl'],
      url: map['url'],
      duration:
          map['duration'] != null ? Duration(seconds: map['duration']) : null,
      publishedDate: map['publishedDate'] != null
          ? DateTime.parse(map['publishedDate'])
          : null,
      isFavorite: map['isFavorite'] ?? false,
    );
  }

  /// Convert to JSON/Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'description': description,
      'imageUrl': imageUrl,
      'subjects': subjects,
      'rating': rating,
      'audioUrl': audioUrl,
      'url': url,
      'duration': duration?.inSeconds,
      'publishedDate': publishedDate?.toIso8601String(),
      'isFavorite': isFavorite,
    };
  }

  /// Create a copy with modifications
  PodcastRecommendation copyWith({
    String? id,
    String? title,
    String? author,
    String? description,
    String? imageUrl,
    List<String>? subjects,
    double? rating,
    String? audioUrl,
    String? url,
    Duration? duration,
    DateTime? publishedDate,
    bool? isFavorite,
  }) {
    return PodcastRecommendation(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      subjects: subjects ?? this.subjects,
      rating: rating ?? this.rating,
      audioUrl: audioUrl ?? this.audioUrl,
      url: url ?? this.url,
      duration: duration ?? this.duration,
      publishedDate: publishedDate ?? this.publishedDate,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  @override
  String toString() {
    return 'PodcastRecommendation(id: $id, title: $title, author: $author, rating: $rating)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PodcastRecommendation && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
