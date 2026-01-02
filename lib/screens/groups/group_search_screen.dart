import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:async';
import '../../services/group_service.dart';
import '../../providers/auth_provider.dart';
import '../../navigation/app_router.dart';

/// Group Search Screen with filters, sorting, and join functionality
class GroupSearchScreen extends StatefulWidget {
  const GroupSearchScreen({super.key});

  @override
  State<GroupSearchScreen> createState() => _GroupSearchScreenState();
}

class _GroupSearchScreenState extends State<GroupSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final GroupService _groupService = GroupService();
  Timer? _debounce;

  // Search state
  List<Map<String, dynamic>> _searchResults = [];
  bool _isLoading = false;
  bool _hasSearched = false;
  String? _errorMessage;

  // Filter state
  String _selectedCategory = 'All';
  // Note: Privacy filter removed as search only returns public groups
  String _selectedSize = 'All';
  String _selectedSort = 'members'; // members, newest, active

  // Available categories
  final List<String> _categories = [
    'All',
    'Study',
    'Gaming',
    'Sports',
    'Music',
    'Art',
    'Tech',
    'Science',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    // Load initial results (trending groups)
    _performSearch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    _groupService.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _performSearch();
    });
  }

  Future<void> _performSearch() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _hasSearched = true;
    });

    try {
      final query = _searchController.text.trim();
      List<String>? tags;

      // Convert category to tags
      if (_selectedCategory != 'All') {
        tags = [_selectedCategory.toLowerCase()];
      }

      // Fetch results
      final results =
          await _groupService.searchGroups(query: query, tags: tags, limit: 50);

      // Apply filters
      var filteredResults = results;

      // Size filter
      if (_selectedSize != 'All') {
        filteredResults = filteredResults.where((group) {
          final memberCount = group['memberCount'] as int;
          switch (_selectedSize) {
            case 'Small':
              return memberCount < 50;
            case 'Medium':
              return memberCount >= 50 && memberCount < 200;
            case 'Large':
              return memberCount >= 200;
            default:
              return true;
          }
        }).toList();
      }

      // Apply sorting
      filteredResults.sort((a, b) {
        switch (_selectedSort) {
          case 'members':
            return (b['memberCount'] as int).compareTo(a['memberCount'] as int);
          case 'newest':
            return DateTime.parse(b['created'] as String)
                .compareTo(DateTime.parse(a['created'] as String));
          case 'active':
            // Sort by lastActivityAt if available, otherwise fall back to created
            final aActivity =
                a['lastActivityAt'] as String? ?? a['created'] as String;
            final bActivity =
                b['lastActivityAt'] as String? ?? b['created'] as String;
            return DateTime.parse(bActivity)
                .compareTo(DateTime.parse(aActivity));
          default:
            return 0;
        }
      });

      setState(() {
        _searchResults = filteredResults;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to search groups: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _joinGroup(String groupId, String groupName) async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;
    final userName = authProvider.user?.displayName;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to join groups')),
      );
      return;
    }

    try {
      // Fix: joinGroup expects positional parameters, not named
      await _groupService.joinGroup(groupId, userId, userName: userName);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Joined $groupName successfully!')),
        );

        // Refresh search results
        _performSearch();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to join group: $e')),
        );
      }
    }
  }

  String _formatMemberCount(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return count.toString();
  }

  String _formatTimeAgo(String createdIso) {
    final created = DateTime.parse(createdIso);
    final now = DateTime.now();
    final difference = now.difference(created);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          '🔍 Search Groups',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search by name, description, tags...',
                hintStyle: TextStyle(color: Colors.grey[600]),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white70),
                        onPressed: () {
                          _searchController.clear();
                          _performSearch();
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey[900],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                // Category Filter
                ..._categories.map((category) {
                  final isSelected = _selectedCategory == category;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(category),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedCategory = category;
                        });
                        _performSearch();
                      },
                      backgroundColor: Colors.grey[900],
                      selectedColor: theme.primaryColor.withValues(alpha: 0.3),
                      labelStyle: TextStyle(
                        color: isSelected ? theme.primaryColor : Colors.white70,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      side: BorderSide(
                        color:
                            isSelected ? theme.primaryColor : Colors.grey[800]!,
                      ),
                    ),
                  );
                }),

                // Divider
                Container(
                  width: 1,
                  height: 32,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  color: Colors.grey[800],
                ),

                // Size Filter
                _buildSizeChip('All'),
                _buildSizeChip('Small'),
                _buildSizeChip('Medium'),
                _buildSizeChip('Large'),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Sort Dropdown
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text(
                  'Sort by:',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[800]!),
                    ),
                    child: DropdownButton<String>(
                      value: _selectedSort,
                      isExpanded: true,
                      dropdownColor: Colors.grey[900],
                      underline: const SizedBox(),
                      icon: const Icon(Icons.arrow_drop_down,
                          color: Colors.white70),
                      style: const TextStyle(color: Colors.white),
                      items: const [
                        DropdownMenuItem(
                          value: 'members',
                          child: Text('Most Members'),
                        ),
                        DropdownMenuItem(
                          value: 'newest',
                          child: Text('Newest'),
                        ),
                        DropdownMenuItem(
                          value: 'active',
                          child: Text('Most Active'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedSort = value;
                          });
                          _performSearch();
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Results
          Expanded(
            child: _buildResults(),
          ),
        ],
      ),
    );
  }

  Widget _buildSizeChip(String size) {
    final theme = Theme.of(context);
    final isSelected = _selectedSize == size;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(size),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedSize = size;
          });
          _performSearch();
        },
        backgroundColor: Colors.grey[900],
        selectedColor: theme.primaryColor.withValues(alpha: 0.3),
        labelStyle: TextStyle(
          color: isSelected ? theme.primaryColor : Colors.white70,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
        side: BorderSide(
          color: isSelected ? theme.primaryColor : Colors.grey[800]!,
        ),
      ),
    );
  }

  Widget _buildResults() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 64),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _performSearch,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_searchResults.isEmpty && _hasSearched) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, color: Colors.grey[700], size: 64),
            const SizedBox(height: 16),
            Text(
              'No groups found',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try different keywords or filters',
              style: TextStyle(color: Colors.grey[700], fontSize: 14),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _performSearch,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _searchResults.length,
        itemBuilder: (context, index) {
          final group = _searchResults[index];
          return _buildGroupCard(group);
        },
      ),
    );
  }

  Widget _buildGroupCard(Map<String, dynamic> group) {
    final theme = Theme.of(context);
    final name = group['name'] as String;
    final description = group['description'] as String?;
    final memberCount = group['memberCount'] as int;
    final imageUrl = group['imageUrl'] as String?;
    final tags = List<String>.from(group['tags'] ?? []);
    final created = group['created'] as String;
    final groupId = group['id'] as String;

    return Card(
      color: Colors.grey[900],
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[800]!),
      ),
      child: InkWell(
        onTap: () {
          // Navigate to group chat
          Navigator.pushNamed(
            context,
            AppRouter.groupChatRoute,
            arguments: {'groupId': groupId, 'groupName': name},
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Group Image/Icon
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.primaryColor.withValues(alpha: 0.3),
                        width: 2,
                      ),
                    ),
                    child: imageUrl != null && imageUrl.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              placeholder: (context, url) =>
                                  const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                              errorWidget: (context, url, error) =>
                                  const Icon(Icons.group, color: Colors.white70, size: 32),
                            ),
                          )
                        : Icon(
                            _getIconForTags(tags),
                            color: Colors.white70,
                            size: 32,
                          ),
                  ),

                  const SizedBox(width: 12),

                  // Group Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.people,
                                size: 16, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              '${_formatMemberCount(memberCount)} members',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(Icons.public,
                                size: 16, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              'Public',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (description != null && description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  description,
                  style: TextStyle(color: Colors.grey[400], fontSize: 14),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              // Tags
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tags.take(3).map((tag) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: theme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        tag,
                        style: TextStyle(
                          color: theme.primaryColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 12),

              // Footer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Created ${_formatTimeAgo(created)}',
                    style: TextStyle(color: Colors.grey[700], fontSize: 12),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _joinGroup(groupId, name),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Join'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconForTags(List<String> tags) {
    if (tags.isEmpty) return Icons.group;

    final tag = tags.first.toLowerCase();
    switch (tag) {
      case 'study':
      case 'education':
        return Icons.school;
      case 'gaming':
      case 'game':
        return Icons.videogame_asset;
      case 'sports':
      case 'fitness':
        return Icons.sports_soccer;
      case 'music':
        return Icons.music_note;
      case 'art':
      case 'creative':
        return Icons.palette;
      case 'tech':
      case 'technology':
        return Icons.computer;
      case 'science':
        return Icons.science;
      default:
        return Icons.group;
    }
  }
}
