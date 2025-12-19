import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/group_resource_folder.dart';
import '../../services/group_resource_organization_service.dart';
import '../../providers/auth_provider.dart';
import '../../utils/logger.dart';

/// Screen for managing group resource folders and organization
class GroupResourceOrganizationScreen extends StatefulWidget {
  final String groupId;
  final String? initialFolderId; // For navigating to specific folder

  const GroupResourceOrganizationScreen({
    super.key,
    required this.groupId,
    this.initialFolderId,
  });

  @override
  State<GroupResourceOrganizationScreen> createState() =>
      _GroupResourceOrganizationScreenState();
}

class _GroupResourceOrganizationScreenState
    extends State<GroupResourceOrganizationScreen> {
  final _orgService = GroupResourceOrganizationService();
  final _searchController = TextEditingController();
  String? _currentFolderId;
  List<GroupResourceFolder> _breadcrumbs = [];
  bool _isSearching = false;
  List<GroupResourceFolder> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _currentFolderId = widget.initialFolderId;
    if (_currentFolderId != null) {
      _loadBreadcrumbs();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBreadcrumbs() async {
    if (_currentFolderId == null) {
      setState(() => _breadcrumbs = []);
      return;
    }

    final path =
        await _orgService.getFolderPath(widget.groupId, _currentFolderId!);
    setState(() => _breadcrumbs = path);
  }

  Future<void> _navigateToFolder(String? folderId) async {
    setState(() {
      _currentFolderId = folderId;
    });

    await _loadBreadcrumbs();
    setState(() {}); // Rebuild with new folder
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        _searchResults = [];
      }
    });
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
      });
      return;
    }

    try {
      final allFolders = await _orgService.getFoldersInGroup(widget.groupId);
      final results = allFolders.where((folder) {
        final searchLower = query.toLowerCase();
        return folder.name.toLowerCase().contains(searchLower) ||
            (folder.description?.toLowerCase().contains(searchLower) ?? false);
      }).toList();

      setState(() {
        _searchResults = results;
      });
    } catch (e) {
      Logger.error('Error searching folders: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error searching: $e')),
        );
      }
    }
  }

  void _showCreateFolderDialog({String? parentFolderId}) {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    String selectedIcon = '📁';
    String selectedColor = '#6366F1';

    final icons = ['📁', '📚', '📝', '🎥', '📄', '✏️', '🎯', '💼', '🔬', '🎨'];
    final colors = [
      '#6366F1', // Indigo
      '#3B82F6', // Blue
      '#10B981', // Green
      '#F59E0B', // Amber
      '#EF4444', // Red
      '#8B5CF6', // Purple
      '#EC4899', // Pink
      '#14B8A6', // Teal
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create Folder'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Folder Name',
                    border: OutlineInputBorder(),
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Icon',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: icons.map((icon) {
                    final isSelected = icon == selectedIcon;
                    return InkWell(
                      onTap: () {
                        setDialogState(() => selectedIcon = icon);
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isSelected
                                ? Theme.of(context).primaryColor
                                : Colors.grey.shade300,
                            width: isSelected ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            icon,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Color',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: colors.map((color) {
                    final isSelected = color == selectedColor;
                    return InkWell(
                      onTap: () {
                        setDialogState(() => selectedColor = color);
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Color(
                              int.parse('FF${color.substring(1)}', radix: 16)),
                          border: Border.all(
                            color:
                                isSelected ? Colors.black : Colors.transparent,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a folder name')),
                  );
                  return;
                }

                Navigator.pop(context);

                try {
                  final userId =
                      Provider.of<AuthProvider>(context, listen: false)
                          .user!
                          .id;

                  await _orgService.createFolder(
                    groupId: widget.groupId,
                    name: nameController.text.trim(),
                    userId: userId,
                    description: descController.text.trim().isEmpty
                        ? null
                        : descController.text.trim(),
                    parentFolderId: parentFolderId,
                    icon: selectedIcon,
                  );

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Folder created successfully')),
                    );
                  }
                } catch (e) {
                  Logger.error('Error creating folder: $e');
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditFolderDialog(GroupResourceFolder folder) {
    final nameController = TextEditingController(text: folder.name);
    final descController =
        TextEditingController(text: folder.description ?? '');
    String selectedIcon = folder.icon;
    String selectedColor = folder.color;

    final icons = ['📁', '📚', '📝', '🎥', '📄', '✏️', '🎯', '💼', '🔬', '🎨'];
    final colors = [
      '#6366F1',
      '#3B82F6',
      '#10B981',
      '#F59E0B',
      '#EF4444',
      '#8B5CF6',
      '#EC4899',
      '#14B8A6',
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Folder'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Folder Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Icon',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: icons.map((icon) {
                    final isSelected = icon == selectedIcon;
                    return InkWell(
                      onTap: () {
                        setDialogState(() => selectedIcon = icon);
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isSelected
                                ? Theme.of(context).primaryColor
                                : Colors.grey.shade300,
                            width: isSelected ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            icon,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Color',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: colors.map((color) {
                    final isSelected = color == selectedColor;
                    return InkWell(
                      onTap: () {
                        setDialogState(() => selectedColor = color);
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Color(
                              int.parse('FF${color.substring(1)}', radix: 16)),
                          border: Border.all(
                            color:
                                isSelected ? Colors.black : Colors.transparent,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a folder name')),
                  );
                  return;
                }

                Navigator.pop(context);

                try {
                  final userId =
                      Provider.of<AuthProvider>(context, listen: false)
                          .user!
                          .id;

                  await _orgService.updateFolder(
                    groupId: widget.groupId,
                    userId: userId,
                    folderId: folder.id,
                    name: nameController.text.trim(),
                    description: descController.text.trim().isEmpty
                        ? null
                        : descController.text.trim(),
                    icon: selectedIcon,
                  );

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Folder updated successfully')),
                    );
                  }
                } catch (e) {
                  Logger.error('Error updating folder: $e');
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showMoveFolderDialog(GroupResourceFolder folder) {
    showDialog(
      context: context,
      builder: (context) => FutureBuilder<List<GroupResourceFolder>>(
        future: _orgService.getFoldersInGroup(widget.groupId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AlertDialog(
              title: Text('Move Folder'),
              content: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return AlertDialog(
              title: const Text('Move Folder'),
              content: Text('Error loading folders: ${snapshot.error}'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            );
          }

          // Get all folders except the one being moved and its descendants
          final allFolders = snapshot.data ?? [];
          final validTargets = allFolders.where((f) {
            // Can't move folder into itself
            if (f.id == folder.id) return false;
            // Can't move folder into its own descendants
            // (simplified check - in production, check full hierarchy)
            if (f.parentFolderId == folder.id) return false;
            return true;
          }).toList();

          return AlertDialog(
            title: Text('Move "${folder.name}"'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Select destination folder:'),
                  const SizedBox(height: 16),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          // Option to move to root
                          ListTile(
                            leading: const Icon(Icons.home),
                            title: const Text('Root (No Parent)'),
                            subtitle: folder.parentFolderId != null
                                ? const Text('Move to top level')
                                : const Text('Already at root'),
                            enabled: folder.parentFolderId != null,
                            onTap: folder.parentFolderId != null
                                ? () async {
                                    Navigator.pop(context);
                                    await _moveFolder(folder, null);
                                  }
                                : null,
                          ),
                          const Divider(),
                          // List of available folders
                          if (validTargets.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Text(
                                'No other folders available',
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 14),
                              ),
                            )
                          else
                            ...validTargets.map((targetFolder) {
                              final isCurrentParent =
                                  folder.parentFolderId == targetFolder.id;
                              return ListTile(
                                leading: Text(
                                  targetFolder.icon,
                                  style: const TextStyle(fontSize: 24),
                                ),
                                title: Text(targetFolder.name),
                                subtitle: isCurrentParent
                                    ? const Text('Current location')
                                    : (targetFolder.parentFolderId != null
                                        ? const Text('Subfolder')
                                        : const Text('Root folder')),
                                trailing: isCurrentParent
                                    ? const Icon(Icons.check_circle,
                                        color: Colors.green)
                                    : const Icon(Icons.arrow_forward),
                                enabled: !isCurrentParent,
                                onTap: !isCurrentParent
                                    ? () async {
                                        Navigator.pop(context);
                                        await _moveFolder(
                                            folder, targetFolder.id);
                                      }
                                    : null,
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _moveFolder(
      GroupResourceFolder folder, String? newParentId) async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to move folders')),
      );
      return;
    }

    try {
      await _orgService.moveFolder(
        groupId: widget.groupId,
        userId: userId,
        folderId: folder.id,
        newParentId: newParentId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newParentId == null
                  ? 'Moved "${folder.name}" to root'
                  : 'Moved "${folder.name}" successfully',
            ),
          ),
        );
        setState(() {}); // Refresh the view
      }
    } catch (e) {
      Logger.error('Error moving folder: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error moving folder: $e')),
        );
      }
    }
  }

  void _showDeleteFolderDialog(GroupResourceFolder folder) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Folder'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to delete "${folder.name}"?'),
            if (folder.hasResources || folder.hasSubfolders) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.warning, color: Colors.orange, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'This folder is not empty',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (folder.hasResources)
                      Text('• ${folder.resourceCount} resources'),
                    if (folder.hasSubfolders)
                      Text('• ${folder.subfolderCount} subfolders'),
                    const SizedBox(height: 8),
                    const Text(
                      'All contents will be moved to "Uncategorized"',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);

              try {
                final userId =
                    Provider.of<AuthProvider>(context, listen: false).user!.id;

                await _orgService.deleteFolder(
                  groupId: widget.groupId,
                  userId: userId,
                  folderId: folder.id,
                );

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Folder deleted successfully')),
                  );

                  // Navigate back if we're in the deleted folder
                  if (_currentFolderId == folder.id) {
                    _navigateToFolder(folder.parentFolderId);
                  }
                }
              } catch (e) {
                Logger.error('Error deleting folder: $e');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showFolderOptions(GroupResourceFolder folder) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit Folder'),
              onTap: () {
                Navigator.pop(context);
                _showEditFolderDialog(folder);
              },
            ),
            ListTile(
              leading: const Icon(Icons.create_new_folder),
              title: const Text('Create Subfolder'),
              onTap: () {
                Navigator.pop(context);
                _showCreateFolderDialog(parentFolderId: folder.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.drive_file_move),
              title: const Text('Move Folder'),
              onTap: () {
                Navigator.pop(context);
                _showMoveFolderDialog(folder);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text(
                'Delete Folder',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _showDeleteFolderDialog(folder);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Search folders...',
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                ),
                onChanged: _performSearch,
              )
            : const Text('Resource Organization'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search results indicator
          if (_isSearching && _searchController.text.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.blue.shade50,
              child: Row(
                children: [
                  const Icon(Icons.search, size: 20, color: Colors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_searchResults.length} folders found',
                      style: const TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      _searchController.clear();
                      _performSearch('');
                    },
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ),

          // Breadcrumb navigation (hidden during search)
          if (!_isSearching && _breadcrumbs.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.grey.shade100,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => _navigateToFolder(null),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          'Root',
                          style: TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    for (int i = 0; i < _breadcrumbs.length; i++) ...[
                      const Icon(Icons.chevron_right, size: 20),
                      InkWell(
                        onTap: () => _navigateToFolder(_breadcrumbs[i].id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            _breadcrumbs[i].name,
                            style: TextStyle(
                              color: i == _breadcrumbs.length - 1
                                  ? Colors.black87
                                  : Colors.blue,
                              fontWeight: i == _breadcrumbs.length - 1
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

          // Folder list (or search results)
          Expanded(
            child: _isSearching && _searchController.text.isNotEmpty
                ? _buildSearchResults()
                : FutureBuilder<List<GroupResourceFolder>>(
                    future: _currentFolderId == null
                        ? _orgService.getRootFolders(widget.groupId)
                        : _orgService.getSubfolders(
                            widget.groupId, _currentFolderId!),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text('Error: ${snapshot.error}'),
                        );
                      }

                      final folders = snapshot.data ?? [];

                      if (folders.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.folder_open,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No folders yet',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Create your first folder to organize resources',
                                style: TextStyle(color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        itemCount: folders.length,
                        padding: const EdgeInsets.all(16),
                        itemBuilder: (context, index) {
                          final folder = folders[index];
                          final color = Color(int.parse(
                              'FF${folder.color.substring(1)}',
                              radix: 16));

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    folder.icon,
                                    style: const TextStyle(fontSize: 24),
                                  ),
                                ),
                              ),
                              title: Text(
                                folder.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (folder.description != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      folder.description!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      if (folder.hasSubfolders)
                                        Text(
                                          '${folder.subfolderCount} folders',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      if (folder.hasSubfolders &&
                                          folder.hasResources)
                                        Text(
                                          ' • ',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      if (folder.hasResources)
                                        Text(
                                          '${folder.resourceCount} resources',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      if (folder.isEmpty)
                                        Text(
                                          'Empty',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade400,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.more_vert),
                                onPressed: () => _showFolderOptions(folder),
                              ),
                              onTap: () => _navigateToFolder(folder.id),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: _isSearching
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showCreateFolderDialog(
                parentFolderId: _currentFolderId,
              ),
              icon: const Icon(Icons.create_new_folder),
              label: const Text('New Folder'),
            ),
    );
  }

  Widget _buildSearchResults() {
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No folders found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try different search terms',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final folder = _searchResults[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Color(
                  int.parse(folder.color.replaceFirst('#', '0xFF')),
                ).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Color(
                    int.parse(folder.color.replaceFirst('#', '0xFF')),
                  ).withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: Center(
                child: Text(
                  folder.icon,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),
            title: Text(
              folder.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (folder.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    folder.description!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (folder.hasSubfolders)
                      Text(
                        '${folder.subfolderCount} subfolders',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    if (folder.hasSubfolders && folder.hasResources)
                      Text(
                        ' • ',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    if (folder.hasResources)
                      Text(
                        '${folder.resourceCount} resources',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    if (folder.isEmpty)
                      Text(
                        'Empty',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade400,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Location: ${folder.parentFolderId != null ? "In subfolder" : "Root"}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.blue.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () => _showFolderOptions(folder),
            ),
            onTap: () {
              // Navigate to folder and exit search
              setState(() {
                _isSearching = false;
                _searchController.clear();
                _searchResults = [];
              });
              _navigateToFolder(folder.id);
            },
          ),
        );
      },
    );
  }
}
