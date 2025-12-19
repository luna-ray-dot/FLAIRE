import 'package:flutter/material.dart';
import '../../services/spectator_whitelist_service.dart';
import '../../utils/logger.dart';

/// Spectator Whitelist Manager Dialog
/// Allows battle creators to manage who can spectate their private battles
class SpectatorWhitelistDialog extends StatefulWidget {
  final String battleId;

  const SpectatorWhitelistDialog({
    super.key,
    required this.battleId,
  });

  @override
  State<SpectatorWhitelistDialog> createState() =>
      _SpectatorWhitelistDialogState();
}

class _SpectatorWhitelistDialogState extends State<SpectatorWhitelistDialog> {
  final SpectatorWhitelistService _whitelistService =
      SpectatorWhitelistService();
  final TextEditingController _searchController = TextEditingController();

  List<WhitelistedUser> _currentWhitelist = [];
  List<WhitelistedUser> _searchResults = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadWhitelist();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadWhitelist() async {
    setState(() => _isLoading = true);
    try {
      final whitelist = await _whitelistService.getWhitelist(widget.battleId);
      setState(() {
        _currentWhitelist = whitelist;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading whitelist: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchUsers(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
      });
      return;
    }

    try {
      final results =
          await _whitelistService.searchUsersToAdd(widget.battleId, query);
      setState(() {
        _searchResults = results;
      });
    } catch (e) {
      Logger.error('Error searching users: $e');
    }
  }

  Future<void> _addUser(WhitelistedUser user) async {
    final error =
        await _whitelistService.addToWhitelist(widget.battleId, user.userId);

    if (!mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Added ${user.displayName} to allowed spectators'),
          backgroundColor: Colors.green,
        ),
      );
      _searchController.clear();
      _loadWhitelist();
      setState(() => _searchResults = []);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _removeUser(WhitelistedUser user) async {
    final error = await _whitelistService.removeFromWhitelist(
        widget.battleId, user.userId);

    if (!mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Removed ${user.displayName} from allowed spectators'),
          backgroundColor: Colors.orange,
        ),
      );
      _loadWhitelist();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _clearWhitelist() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Whitelist'),
        content: const Text(
          'Are you sure you want to remove all allowed spectators? '
          'This will prevent everyone from spectating this private battle.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final error = await _whitelistService.clearWhitelist(widget.battleId);

    if (!mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cleared all allowed spectators'),
          backgroundColor: Colors.orange,
        ),
      );
      _loadWhitelist();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.lock_person, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Manage Spectators',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Allow specific people to spectate your private battle',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),

            // Search bar
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search friends to add...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _searchUsers('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: _searchUsers,
            ),
            const SizedBox(height: 16),

            // Search results
            if (_searchResults.isNotEmpty) ...[
              const Text(
                'Search Results:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              ...(_searchResults.map((user) => _buildUserTile(
                    user: user,
                    trailing: IconButton(
                      icon: const Icon(Icons.add_circle, color: Colors.green),
                      onPressed: () => _addUser(user),
                    ),
                  ))),
              const Divider(height: 32),
            ],

            // Current whitelist
            Row(
              children: [
                Text(
                  'Allowed Spectators (${_currentWhitelist.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                if (_currentWhitelist.isNotEmpty)
                  TextButton(
                    onPressed: _clearWhitelist,
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Clear All'),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // Whitelist
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _currentWhitelist.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.person_off,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No allowed spectators yet',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Search and add friends above',
                                style: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _currentWhitelist.length,
                          itemBuilder: (context, index) {
                            final user = _currentWhitelist[index];
                            return _buildUserTile(
                              user: user,
                              trailing: IconButton(
                                icon: const Icon(Icons.remove_circle,
                                    color: Colors.red),
                                onPressed: () => _removeUser(user),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserTile({
    required WhitelistedUser user,
    required Widget trailing,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundImage:
            user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
        child: user.avatarUrl == null
            ? Text(user.displayName[0].toUpperCase())
            : null,
      ),
      title: Text(
        user.displayName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text('@${user.username}'),
      trailing: trailing,
    );
  }
}
