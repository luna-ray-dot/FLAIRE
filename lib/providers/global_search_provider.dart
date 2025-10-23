import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

class GlobalSearchProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  bool _isLoading = false;
  String? _error;
  List<Map<String, dynamic>> _allResults = [];
  List<Map<String, dynamic>> _studyResults = [];
  List<Map<String, dynamic>> _documentResults = [];
  List<Map<String, dynamic>> _peopleResults = [];
  List<Map<String, dynamic>> _chatResults = [];
  List<Map<String, dynamic>> _examResults = [];
  String _currentQuery = '';

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get allResults => _allResults;
  List<Map<String, dynamic>> get studyResults => _studyResults;
  List<Map<String, dynamic>> get documentResults => _documentResults;
  List<Map<String, dynamic>> get peopleResults => _peopleResults;
  List<Map<String, dynamic>> get chatResults => _chatResults;
  List<Map<String, dynamic>> get examResults => _examResults;
  String get currentQuery => _currentQuery;

  // Perform global search
  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      clearResults();
      return;
    }

    try {
      _setLoading(true);
      _clearError();
      _currentQuery = query.trim();

      // Perform search across all content types
      await Future.wait([
        _searchStudyContent(query),
        _searchDocuments(query),
        _searchPeople(query),
        _searchChats(query),
        _searchExams(query),
      ]);

      // Combine all results
      _allResults = [
        ..._studyResults,
        ..._documentResults,
        ..._peopleResults,
        ..._chatResults,
        ..._examResults,
      ];

      // Sort by relevance score
      _allResults.sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));

      Logger.info('Search completed for query: $query');
    } catch (e) {
      Logger.error('Error performing search: $e');
      _setError('Search failed');
    } finally {
      _setLoading(false);
    }
  }

  // Search study content
  Future<void> _searchStudyContent(String query) async {
    try {
      final results = <Map<String, dynamic>>[];

      // Search flashcards
      final flashcardSnapshot = await _firestore
          .collection('flashcards')
          .where('question', isGreaterThanOrEqualTo: query)
          .where('question', isLessThanOrEqualTo: '$query\uf8ff')
          .limit(10)
          .get();

      for (final doc in flashcardSnapshot.docs) {
        final data = doc.data();
        results.add({
          'id': doc.id,
          'title': data['question'] ?? 'Untitled Flashcard',
          'description': data['answer'] ?? '',
          'type': 'study',
          'subject': data['subject'] ?? 'Unknown',
          'score': _calculateRelevanceScore(query, data['question'] ?? ''),
          'date': _formatDate(data['createdAt']),
        });
      }

      // Search study sessions
      final sessionSnapshot = await _firestore
          .collection('study_sessions')
          .where('subject', isGreaterThanOrEqualTo: query)
          .where('subject', isLessThanOrEqualTo: '$query\uf8ff')
          .limit(10)
          .get();

      for (final doc in sessionSnapshot.docs) {
        final data = doc.data();
        results.add({
          'id': doc.id,
          'title': 'Study Session: ${data['subject'] ?? 'Unknown'}',
          'description': 'Duration: ${data['duration'] ?? 0} minutes',
          'type': 'study',
          'subject': data['subject'] ?? 'Unknown',
          'score': _calculateRelevanceScore(query, data['subject'] ?? ''),
          'date': _formatDate(data['createdAt']),
        });
      }

      _studyResults = results;
    } catch (e) {
      Logger.error('Error searching study content: $e');
      _studyResults = [];
    }
  }

  // Search documents
  Future<void> _searchDocuments(String query) async {
    try {
      final results = <Map<String, dynamic>>[];

      final documentSnapshot = await _firestore
          .collection('documents')
          .where('title', isGreaterThanOrEqualTo: query)
          .where('title', isLessThanOrEqualTo: '$query\uf8ff')
          .limit(10)
          .get();

      for (final doc in documentSnapshot.docs) {
        final data = doc.data();
        results.add({
          'id': doc.id,
          'title': data['title'] ?? 'Untitled Document',
          'description': data['description'] ?? '',
          'type': 'document',
          'subject': data['subject'] ?? 'Unknown',
          'score': _calculateRelevanceScore(query, data['title'] ?? ''),
          'date': _formatDate(data['createdAt']),
        });
      }

      _documentResults = results;
    } catch (e) {
      Logger.error('Error searching documents: $e');
      _documentResults = [];
    }
  }

  // Search people
  Future<void> _searchPeople(String query) async {
    try {
      final results = <Map<String, dynamic>>[];

      final userSnapshot = await _firestore
          .collection('users')
          .where('displayName', isGreaterThanOrEqualTo: query)
          .where('displayName', isLessThanOrEqualTo: '$query\uf8ff')
          .limit(10)
          .get();

      for (final doc in userSnapshot.docs) {
        final data = doc.data();
        results.add({
          'id': doc.id,
          'title': data['displayName'] ?? 'Unknown User',
          'description': data['email'] ?? '',
          'type': 'person',
          'subject': 'User',
          'score': _calculateRelevanceScore(query, data['displayName'] ?? ''),
          'date': _formatDate(data['createdAt']),
        });
      }

      _peopleResults = results;
    } catch (e) {
      Logger.error('Error searching people: $e');
      _peopleResults = [];
    }
  }

  // Search chats
  Future<void> _searchChats(String query) async {
    try {
      final results = <Map<String, dynamic>>[];

      final chatSnapshot = await _firestore
          .collection('group_messages')
          .where('content', isGreaterThanOrEqualTo: query)
          .where('content', isLessThanOrEqualTo: '$query\uf8ff')
          .limit(10)
          .get();

      for (final doc in chatSnapshot.docs) {
        final data = doc.data();
        results.add({
          'id': doc.id,
          'title': 'Chat Message',
          'description': data['content'] ?? '',
          'type': 'chat',
          'subject': 'Group Chat',
          'score': _calculateRelevanceScore(query, data['content'] ?? ''),
          'date': _formatDate(data['timestamp']),
        });
      }

      _chatResults = results;
    } catch (e) {
      Logger.error('Error searching chats: $e');
      _chatResults = [];
    }
  }

  // Search exams
  Future<void> _searchExams(String query) async {
    try {
      final results = <Map<String, dynamic>>[];

      final examSnapshot = await _firestore
          .collection('exams')
          .where('title', isGreaterThanOrEqualTo: query)
          .where('title', isLessThanOrEqualTo: '$query\uf8ff')
          .limit(10)
          .get();

      for (final doc in examSnapshot.docs) {
        final data = doc.data();
        results.add({
          'id': doc.id,
          'title': data['title'] ?? 'Untitled Exam',
          'description': data['description'] ?? '',
          'type': 'exam',
          'subject': data['subject'] ?? 'Unknown',
          'score': _calculateRelevanceScore(query, data['title'] ?? ''),
          'date': _formatDate(data['createdAt']),
        });
      }

      _examResults = results;
    } catch (e) {
      Logger.error('Error searching exams: $e');
      _examResults = [];
    }
  }

  // Calculate relevance score
  double _calculateRelevanceScore(String query, String text) {
    if (text.isEmpty) return 0.0;
    
    final queryLower = query.toLowerCase();
    final textLower = text.toLowerCase();
    
    // Exact match gets highest score
    if (textLower == queryLower) return 1.0;
    
    // Starts with query gets high score
    if (textLower.startsWith(queryLower)) return 0.9;
    
    // Contains query gets medium score
    if (textLower.contains(queryLower)) return 0.7;
    
    // Word boundary match gets lower score
    final words = textLower.split(' ');
    for (final word in words) {
      if (word.startsWith(queryLower)) return 0.5;
      if (word.contains(queryLower)) return 0.3;
    }
    
    return 0.1;
  }

  // Format date
  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Unknown date';
    
    DateTime date;
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (timestamp is DateTime) {
      date = timestamp;
    } else {
      return 'Unknown date';
    }
    
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }

  // Clear search results
  void clearResults() {
    _allResults.clear();
    _studyResults.clear();
    _documentResults.clear();
    _peopleResults.clear();
    _chatResults.clear();
    _examResults.clear();
    _currentQuery = '';
    notifyListeners();
  }

  // Get search suggestions
  List<String> getSearchSuggestions() {
    return [
      'Mathematics',
      'Physics',
      'Chemistry',
      'Biology',
      'Study Groups',
      'Flashcards',
      'Exams',
      'Notes',
      'Calculus',
      'Algebra',
      'Trigonometry',
      'Statistics',
      'Organic Chemistry',
      'Cell Biology',
      'Quantum Physics',
    ];
  }

  // Get recent searches
  List<String> getRecentSearches() {
    return [
      'Calculus integration',
      'Physics kinematics',
      'Chemistry formulas',
      'Biology cell structure',
      'Mathematics derivatives',
    ];
  }

  // Get popular searches
  List<String> getPopularSearches() {
    return [
      'Mathematics',
      'Physics',
      'Chemistry',
      'Biology',
      'Study Groups',
      'Flashcards',
      'Exams',
      'Notes',
    ];
  }

  // Get search tips
  List<Map<String, dynamic>> getSearchTips() {
    return [
      {
        'tip': 'Use quotes for exact phrases',
        'icon': Icons.format_quote,
      },
      {
        'tip': 'Add + to require terms',
        'icon': Icons.add,
      },
      {
        'tip': 'Use - to exclude terms',
        'icon': Icons.remove,
      },
      {
        'tip': 'Search by content type',
        'icon': Icons.category,
      },
    ];
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}
