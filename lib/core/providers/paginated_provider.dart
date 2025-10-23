import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Base class for providers that need pagination support
///
/// This eliminates the performance issue of loading all documents at once
/// and implements infinite scroll with proper memory management.
///
/// Usage:
/// ```dart
/// class StudyProvider extends PaginatedProvider<Flashcard> {
///   @override
///   Query<Map<String, dynamic>> getBaseQuery(String userId) {
///     return FirebaseFirestore.instance
///       .collection('flashcards')
///       .where('userId', isEqualTo: userId)
///       .orderBy('createdAt', descending: true);
///   }
///
///   @override
///   Flashcard fromFirestore(DocumentSnapshot doc) {
///     return Flashcard.fromFirestore(doc);
///   }
/// }
/// ```
abstract class PaginatedProvider<T> extends ChangeNotifier {
  static const int pageSize = 20;

  final List<T> _items = [];
  DocumentSnapshot? _lastDocument;
  bool _hasMore = true;
  bool _isLoading = false;
  String? _error;

  // Getters
  List<T> get items => List.unmodifiable(_items);
  bool get hasMore => _hasMore;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isEmpty => _items.isEmpty && !_isLoading;

  /// Override this to provide the base Firestore query
  Query<Map<String, dynamic>> getBaseQuery(String userId);

  /// Override this to convert DocumentSnapshot to your model
  T fromFirestore(DocumentSnapshot doc);

  /// Load initial page or refresh
  Future<void> loadInitial(String userId) async {
    _items.clear();
    _lastDocument = null;
    _hasMore = true;
    _error = null;
    await loadMore(userId);
  }

  /// Load next page (infinite scroll)
  Future<void> loadMore(String userId) async {
    if (_isLoading || !_hasMore) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      Query<Map<String, dynamic>> query = getBaseQuery(userId).limit(pageSize);

      // Start after last document for pagination
      if (_lastDocument != null) {
        query = query.startAfterDocument(_lastDocument!);
      }

      final snapshot = await query.get();

      // Check if there are more pages
      _hasMore = snapshot.docs.length == pageSize;

      if (snapshot.docs.isNotEmpty) {
        _lastDocument = snapshot.docs.last;

        // Convert and add items
        final newItems =
            snapshot.docs.map((doc) => fromFirestore(doc)).toList();
        _items.addAll(newItems);

        debugPrint(
            '✅ Loaded ${newItems.length} items (Total: ${_items.length})');
      } else {
        debugPrint('✅ No more items to load');
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('❌ Error loading items: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refresh data (pull-to-refresh)
  Future<void> refresh(String userId) async {
    await loadInitial(userId);
  }

  /// Add new item (e.g., after creation)
  void addItem(T item) {
    _items.insert(0, item);
    notifyListeners();
  }

  /// Update existing item
  void updateItem(T oldItem, T newItem) {
    final index = _items.indexOf(oldItem);
    if (index != -1) {
      _items[index] = newItem;
      notifyListeners();
    }
  }

  /// Remove item
  void removeItem(T item) {
    _items.remove(item);
    notifyListeners();
  }

  /// Clear all items
  void clear() {
    _items.clear();
    _lastDocument = null;
    _hasMore = true;
    _error = null;
    notifyListeners();
  }
}
