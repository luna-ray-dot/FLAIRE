import 'package:flutter/material.dart';

/// Reusable infinite scroll list widget with pagination support
///
/// This widget automatically loads more items when user scrolls to bottom
/// and shows loading indicators.
///
/// Usage:
/// ```dart
/// InfiniteScrollList<Flashcard>(
///   items: provider.items,
///   isLoading: provider.isLoading,
///   hasMore: provider.hasMore,
///   onLoadMore: () => provider.loadMore(userId),
///   onRefresh: () => provider.refresh(userId),
///   itemBuilder: (context, flashcard) => FlashcardTile(flashcard),
///   emptyWidget: EmptyFlashcardsWidget(),
/// )
/// ```
class InfiniteScrollList<T> extends StatefulWidget {
  final List<T> items;
  final bool isLoading;
  final bool hasMore;
  final VoidCallback onLoadMore;
  final Future<void> Function()? onRefresh;
  final Widget Function(BuildContext, T) itemBuilder;
  final Widget? emptyWidget;
  final Widget? errorWidget;
  final EdgeInsets? padding;
  final ScrollPhysics? physics;

  const InfiniteScrollList({
    super.key,
    required this.items,
    required this.isLoading,
    required this.hasMore,
    required this.onLoadMore,
    required this.itemBuilder,
    this.onRefresh,
    this.emptyWidget,
    this.errorWidget,
    this.padding,
    this.physics,
  });

  @override
  State<InfiniteScrollList<T>> createState() => _InfiniteScrollListState<T>();
}

class _InfiniteScrollListState<T> extends State<InfiniteScrollList<T>> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Load more when user scrolls to 80% of the list
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      if (widget.hasMore && !widget.isLoading) {
        widget.onLoadMore();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show empty widget if no items and not loading
    if (widget.items.isEmpty && !widget.isLoading) {
      return widget.emptyWidget ?? _buildDefaultEmpty();
    }

    Widget listView = ListView.builder(
      controller: _scrollController,
      padding: widget.padding ?? const EdgeInsets.all(16),
      physics: widget.physics ?? const AlwaysScrollableScrollPhysics(),
      itemCount: widget.items.length + (widget.hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        // Show loading indicator at the end
        if (index == widget.items.length) {
          return _buildLoadingIndicator();
        }

        return widget.itemBuilder(context, widget.items[index]);
      },
    );

    // Add pull-to-refresh if callback provided
    if (widget.onRefresh != null) {
      listView = RefreshIndicator(
        onRefresh: widget.onRefresh!,
        child: listView,
      );
    }

    return listView;
  }

  Widget _buildLoadingIndicator() {
    return Container(
      padding: const EdgeInsets.all(16),
      alignment: Alignment.center,
      child: const CircularProgressIndicator(),
    );
  }

  Widget _buildDefaultEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No items found',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
