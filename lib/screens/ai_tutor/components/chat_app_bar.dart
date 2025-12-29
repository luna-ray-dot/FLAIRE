import 'package:flutter/material.dart';
import '../../settings/custom_instructions_screen.dart';

/// 📱 Chat AppBar Component
///
/// Displays the top bar with action buttons and mode tabs (Chat/Solve/Practice).
///
/// **Features:**
/// - History sidebar toggle
/// - New conversation button
/// - Export chat button
/// - Custom instructions button
/// - YouTube search button
/// - Mode tabs (Chat, Solve, Practice)
///
/// **Design:**
/// - Glass-morphism dark theme
/// - Horizontally scrollable action buttons
/// - Responsive tab bar
///
/// **Usage:**
/// ```dart
/// ChatAppBar(
///   sidebarOpen: _sidebarOpen,
///   modeTabController: _modeTabController,
///   onToggleSidebar: _toggleSidebar,
///   onNewConversation: _onNewConversation,
///   onExport: _showExportDialog,
///   onYouTubeSearch: _showYouTubeSearchDialog,
/// )
/// ```
class ChatAppBar extends StatelessWidget {
  final bool sidebarOpen;
  final TabController modeTabController;
  final VoidCallback onToggleSidebar;
  final VoidCallback onNewConversation;
  final VoidCallback onExport;
  final VoidCallback onBrowseVideos;
  final String conversationTitle; // ✅ NEW: Show and edit conversation title
  final VoidCallback? onTitleTap; // ✅ NEW: Handle title edit

  const ChatAppBar({
    super.key,
    required this.sidebarOpen,
    required this.modeTabController,
    required this.onToggleSidebar,
    required this.onNewConversation,
    required this.onExport,
    required this.onBrowseVideos,
    this.conversationTitle = 'New Chat', // ✅ NEW
    this.onTitleTap, // ✅ NEW
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.15),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Actions row: make horizontally scrollable to avoid 1px overflow on narrow widths
          Flexible(
            flex: 0,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // History toggle button
                  IconButton(
                    icon: Icon(
                      sidebarOpen ? Icons.menu_open : Icons.history,
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 22,
                    ),
                    onPressed: onToggleSidebar,
                    tooltip: sidebarOpen ? 'Close History' : 'Chat History',
                  ),
                  // New Chat button
                  IconButton(
                    icon: Icon(
                      Icons.add_comment_outlined,
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 22,
                    ),
                    onPressed: () {
                      onNewConversation();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('New conversation started'),
                          duration: Duration(seconds: 1),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    tooltip: 'New Chat',
                  ),
                  // ✅ CHATGPT: Export Chat button
                  IconButton(
                    icon: Icon(
                      Icons.download_outlined,
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 22,
                    ),
                    onPressed: onExport,
                    tooltip: 'Export Chat',
                  ),
                  // ✅ CHATGPT: Custom Instructions button
                  IconButton(
                    icon: Icon(
                      Icons.tune,
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 22,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const CustomInstructionsScreen(),
                        ),
                      );
                    },
                    tooltip: 'Custom Instructions',
                  ),
                  // Browse Videos button
                  IconButton(
                    icon: Icon(
                      Icons.video_collection_outlined,
                      color: const Color(0xFF6366F1).withValues(alpha: 0.9),
                      size: 22,
                    ),
                    onPressed: onBrowseVideos,
                    tooltip: 'Browse Educational Videos',
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
          // ✅ NEW: Editable conversation title
          if (onTitleTap != null)
            InkWell(
              onTap: onTitleTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                constraints: const BoxConstraints(maxWidth: 200),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        conversationTitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.edit,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ],
                ),
              ),
            ),
          // Tab bar - scrollable already
          Expanded(
            child: TabBar(
              controller: modeTabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: Colors.white,
              indicatorWeight: 2,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white.withValues(alpha: 0.5),
              labelStyle:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              unselectedLabelStyle: const TextStyle(fontSize: 11),
              labelPadding: const EdgeInsets.symmetric(horizontal: 10),
              tabs: const [
                Tab(
                    icon: Icon(Icons.chat_bubble_outline, size: 18),
                    text: 'Chat'),
                Tab(
                    icon: Icon(Icons.quiz_outlined, size: 18),
                    text: 'Practice'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
