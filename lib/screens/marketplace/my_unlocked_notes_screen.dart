import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/logger.dart';
import '../../utils/haptics_service.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import 'pdf_viewer_screen.dart';
import 'refund_request_screen.dart';

/// My Unlocked Notes Screen
/// Shows all notes purchased/unlocked by the user
class MyUnlockedNotesScreen extends StatefulWidget {
  const MyUnlockedNotesScreen({Key? key}) : super(key: key);

  @override
  State<MyUnlockedNotesScreen> createState() => _MyUnlockedNotesScreenState();
}

class _MyUnlockedNotesScreenState extends State<MyUnlockedNotesScreen> {
  final HapticsService _haptics = HapticsService();
  bool _isLoading = true;
  List<MarketplaceItem> _unlockedNotes = [];
  List<MarketplaceItem> _filteredNotes = [];
  String _searchQuery = '';
  String _selectedSubject = 'All';
  String _sortBy = 'recent';
  String? _downloadingNoteId;

  final List<String> _subjects = [
    'All',
    'Computer Science',
    'Mathematics',
    'Science',
    'Engineering',
    'Business',
    'Arts & Humanities',
    'Social Sciences',
    'Language',
    'Medicine',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadUnlockedNotes();
  }

  Future<void> _loadUnlockedNotes() async {
    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        Logger.warning('User not authenticated in MyUnlockedNotesScreen');
        setState(() => _isLoading = false);
        return;
      }

      final marketplaceService =
          Provider.of<MarketplaceService>(context, listen: false);
      _unlockedNotes = await marketplaceService.getUnlockedNotes(userId);
      _applyFilters();

      setState(() => _isLoading = false);
    } catch (e) {
      Logger.error('Error loading unlocked notes: $e');
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    _filteredNotes = _unlockedNotes.where((note) {
      final matchesSearch = note.title
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          note.description.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesSubject =
          _selectedSubject == 'All' || note.subject == _selectedSubject;
      return matchesSearch && matchesSubject;
    }).toList();

    // Apply sorting
    switch (_sortBy) {
      case 'recent':
        _filteredNotes.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
        break;
      case 'subject':
        _filteredNotes.sort((a, b) => a.subject.compareTo(b.subject));
        break;
      case 'price':
        _filteredNotes.sort((a, b) => b.priceLP.compareTo(a.priceLP));
        break;
      case 'rating':
        _filteredNotes.sort((a, b) => b.avgRating.compareTo(a.avgRating));
        break;
    }
  }

  /// Open PDF in viewer
  Future<void> _viewNote(MarketplaceItem note) async {
    _haptics.lightImpact();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MarketplacePDFViewerScreen(
          pdfUrl: note.fileUrl!,
          noteTitle: note.title,
          noteId: note.id,
        ),
      ),
    );
  }

  /// Download PDF to device
  Future<void> _downloadNote(MarketplaceItem note) async {
    setState(() => _downloadingNoteId = note.id);
    _haptics.lightImpact();

    try {
      Logger.info('Downloading PDF: ${note.title}');

      // Download file
      final response = await http.get(Uri.parse(note.fileUrl!));

      if (response.statusCode == 200) {
        // Get downloads directory
        final Directory? downloadsDir = await getDownloadsDirectory();
        String dirPath = downloadsDir?.path ?? '';

        // Fallback to app documents directory if downloads not available
        if (dirPath.isEmpty) {
          final Directory appDocDir = await getApplicationDocumentsDirectory();
          dirPath = '${appDocDir.path}/Downloads';
          await Directory(dirPath).create(recursive: true);
        }

        // Clean filename
        final cleanTitle = note.title.replaceAll(RegExp(r'[^\w\s-]'), '');
        final fileName = '$cleanTitle.pdf';
        final filePath = '$dirPath/$fileName';

        // Save file
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);

        _haptics.success();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: context.onPrimaryColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Download Complete! 📥',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        Text('Saved to: Downloads/$fileName',
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              backgroundColor: AppTheme.successColor,
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'OPEN',
                textColor: context.onPrimaryColor,
                onPressed: () async {
                  try {
                    await OpenFile.open(filePath);
                  } catch (e) {
                    Logger.error('Error opening file: $e');
                  }
                },
              ),
            ),
          );
        }

        Logger.info('PDF downloaded successfully to: $filePath');
      } else {
        throw Exception('Failed to download: ${response.statusCode}');
      }
    } catch (e) {
      Logger.error('Error downloading PDF: $e');
      _haptics.error();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error, color: context.onPrimaryColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Download failed: ${e.toString()}'),
                ),
              ],
            ),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _downloadingNoteId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('My Unlocked Notes'),
        actions: [
          // 💸 Refund history button
          IconButton(
            icon: Icon(Icons.history, color: context.iconPrimary),
            tooltip: 'Refund History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RefundHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppTheme.primaryColor.withValues(alpha: 0.3),
                  Theme.of(context).scaffoldBackgroundColor
                ],
              ),
            ),
          ),
          SafeArea(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      const SizedBox(height: 20),
                      _buildSearchBar(),
                      const SizedBox(height: 12),
                      _buildFilters(),
                      const SizedBox(height: 12),
                      Expanded(
                        child: _filteredNotes.isEmpty
                            ? _buildEmptyState()
                            : RefreshIndicator(
                                onRefresh: _loadUnlockedNotes,
                                child: GridView.builder(
                                  padding: const EdgeInsets.all(16),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    childAspectRatio: 0.7,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                                  itemCount: _filteredNotes.length,
                                  itemBuilder: (context, index) =>
                                      _buildNoteCard(_filteredNotes[index]),
                                ),
                              ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.2)),
            ),
            child: TextField(
              style: TextStyle(color: context.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search unlocked notes...',
                hintStyle: TextStyle(
                    color: context.textSecondary.withValues(alpha: 0.5)),
                border: InputBorder.none,
                icon: Icon(Icons.search, color: context.iconSecondary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: context.iconSecondary),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                            _applyFilters();
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                  _applyFilters();
                });
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 50,
      child: Row(
        children: [
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: _subjects.map((subject) {
                final isSelected = _selectedSubject == subject;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedSubject = subject;
                        _applyFilters();
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryColor.withValues(alpha: 0.5)
                            : context.surfaceColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : context.dividerColor.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        subject,
                        style: TextStyle(
                          color: isSelected
                              ? context.onPrimaryColor
                              : context.textSecondary,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: PopupMenuButton<String>(
              icon: Icon(Icons.sort, color: context.iconSecondary),
              onSelected: (value) {
                setState(() {
                  _sortBy = value;
                  _applyFilters();
                });
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                    value: 'recent', child: Text('Most Recent')),
                const PopupMenuItem(value: 'subject', child: Text('Subject')),
                const PopupMenuItem(value: 'price', child: Text('Price')),
                const PopupMenuItem(value: 'rating', child: Text('Rating')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(MarketplaceItem note) {
    final isDownloading = _downloadingNoteId == note.id;

    return GestureDetector(
      onTap: () => _viewNote(note),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with download button
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.primaryColor.withValues(alpha: 0.3),
                        Colors.transparent
                      ],
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(Icons.check_circle,
                          color: AppTheme.successColor, size: 20),
                      GestureDetector(
                        onTap: () => _downloadNote(note),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: context.infoColor.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: isDownloading
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(
                                        context.infoColor),
                                  ),
                                )
                              : Icon(Icons.download,
                                  color: context.infoColor, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          note.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          note.subject,
                          style: TextStyle(
                            color: AppTheme.primaryColor.withValues(alpha: 0.8),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Icon(Icons.star,
                                color: context.warningColor, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              note.avgRating.toStringAsFixed(1),
                              style: TextStyle(
                                  color: context.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.stars,
                                color: Colors.amber, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              '${note.priceLP} LP',
                              style: const TextStyle(
                                  color: Colors.amber,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_open,
              size: 80, color: context.iconSecondary.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty && _selectedSubject == 'All'
                ? 'No unlocked notes yet'
                : 'No notes found',
            style: TextStyle(
                color: context.textSecondary.withValues(alpha: 0.6),
                fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isEmpty && _selectedSubject == 'All'
                ? 'Purchase notes from the marketplace to access them here'
                : 'Try adjusting your filters',
            style: TextStyle(
                color: context.textTertiary.withValues(alpha: 0.4),
                fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
