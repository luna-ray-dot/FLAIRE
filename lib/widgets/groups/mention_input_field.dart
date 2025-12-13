import 'package:flutter/material.dart';
import '../../config/responsive_typography.dart';
import '../../services/mention_service.dart';

/// Input field with mention autocomplete functionality
///
/// Features:
/// - Detects @ symbol
/// - Shows member suggestions
/// - Inserts mentions
/// - Highlights mentions
class MentionInputField extends StatefulWidget {
  final TextEditingController controller;
  final String groupId;
  final String hintText;
  final VoidCallback? onSend;
  final bool enabled;
  final int? maxLines;

  const MentionInputField({
    super.key,
    required this.controller,
    required this.groupId,
    this.hintText = 'Type a message...',
    this.onSend,
    this.enabled = true,
    this.maxLines,
  });

  @override
  State<MentionInputField> createState() => _MentionInputFieldState();
}

class _MentionInputFieldState extends State<MentionInputField> {
  final MentionService _mentionService = MentionService();
  final FocusNode _focusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();

  OverlayEntry? _overlayEntry;
  List<MapEntry<String, String>> _suggestions = [];
  String _currentMentionQuery = '';
  int _mentionStartIndex = -1;
  bool _isShowingSuggestions = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _focusNode.dispose();
    _removeOverlay();
    super.dispose();
  }

  void _onTextChanged() {
    final text = widget.controller.text;
    final cursorPosition = widget.controller.selection.baseOffset;

    if (cursorPosition < 0) return;

    // Check if user is typing a mention
    final textBeforeCursor = text.substring(0, cursorPosition);
    final lastAtSymbol = textBeforeCursor.lastIndexOf('@');

    if (lastAtSymbol >= 0) {
      // Check if there's a space after the @ symbol
      final textAfterAt = textBeforeCursor.substring(lastAtSymbol + 1);

      if (!textAfterAt.contains(' ') && !textAfterAt.contains('\n')) {
        // User is typing a mention
        _mentionStartIndex = lastAtSymbol;
        _currentMentionQuery = textAfterAt;
        _showSuggestions();
      } else {
        // Space found, hide suggestions
        _hideSuggestions();
      }
    } else {
      // No @ symbol found
      _hideSuggestions();
    }
  }

  Future<void> _showSuggestions() async {
    if (_isShowingSuggestions && _overlayEntry != null) {
      // Update existing overlay
      _updateSuggestions();
      return;
    }

    await _updateSuggestions();

    if (_suggestions.isEmpty) {
      _hideSuggestions();
      return;
    }

    _isShowingSuggestions = true;
    _overlayEntry = _createOverlayEntry();
    if (!mounted) return;
    Overlay.of(context).insert(_overlayEntry!);
  }

  Future<void> _updateSuggestions() async {
    final suggestions = await _mentionService.searchMembersForMention(
      groupId: widget.groupId,
      query: _currentMentionQuery,
      limit: 5,
    );

    if (mounted) {
      setState(() {
        _suggestions = suggestions;
      });

      // Rebuild overlay if it exists
      if (_overlayEntry != null) {
        _overlayEntry!.markNeedsBuild();
      }
    }
  }

  void _hideSuggestions() {
    if (_isShowingSuggestions) {
      _removeOverlay();
      _isShowingSuggestions = false;
      _mentionStartIndex = -1;
      _currentMentionQuery = '';
      setState(() {
        _suggestions = [];
      });
    }
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _insertMention(String userId, String userName) {
    final text = widget.controller.text;
    final cursorPosition = widget.controller.selection.baseOffset;

    // Replace the @query with @username
    final before = text.substring(0, _mentionStartIndex);
    final after = text.substring(cursorPosition);
    final mentionText = '@$userName ';

    final newText = '$before$mentionText$after';
    final newCursorPosition = _mentionStartIndex + mentionText.length;

    widget.controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newCursorPosition),
    );

    _hideSuggestions();
    _focusNode.requestFocus();
  }

  OverlayEntry _createOverlayEntry() {
    return OverlayEntry(
      builder: (context) {
        return Positioned(
          width: MediaQuery.of(context).size.width - 32,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: const Offset(0, -8),
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 200),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context)
                        .colorScheme
                        .outline
                        .withValues(alpha: 0.2),
                  ),
                ),
                child: _suggestions.isEmpty
                    ? const SizedBox.shrink()
                    : ListView.builder(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _suggestions.length,
                        itemBuilder: (context, index) {
                          final member = _suggestions[index];
                          return ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                              child: Text(
                                member.value.isNotEmpty
                                    ? member.value[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              member.value,
                              style: ResponsiveTypography.body2(context),
                            ),
                            subtitle: Text(
                              '@${member.value}',
                              style: ResponsiveTypography.caption1(context)
                                  .copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            onTap: () =>
                                _insertMention(member.key, member.value),
                          );
                        },
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        enabled: widget.enabled,
        maxLines: widget.maxLines,
        decoration: InputDecoration(
          hintText: widget.hintText,
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(24)),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          suffixIcon: widget.onSend != null
              ? IconButton(
                  icon: const Icon(Icons.alternate_email),
                  onPressed: () {
                    // Insert @ symbol
                    final text = widget.controller.text;
                    final cursorPosition =
                        widget.controller.selection.baseOffset;

                    if (cursorPosition < 0) return;

                    final before = text.substring(0, cursorPosition);
                    final after = text.substring(cursorPosition);
                    final newText = '$before@$after';

                    widget.controller.value = TextEditingValue(
                      text: newText,
                      selection: TextSelection.collapsed(
                        offset: cursorPosition + 1,
                      ),
                    );

                    _focusNode.requestFocus();
                  },
                  tooltip: 'Mention someone',
                )
              : null,
        ),
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (_) => widget.onSend?.call(),
      ),
    );
  }
}
