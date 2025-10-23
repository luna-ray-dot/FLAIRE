import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Chat input widget
class ChatInputWidget extends StatefulWidget {

  const ChatInputWidget({
    super.key,
    required this.controller,
    required this.onSendMessage,
    required this.onAttachFile,
    required this.isTyping,
  });
  final TextEditingController controller;
  final Function(String) onSendMessage;
  final VoidCallback onAttachFile;
  final bool isTyping;

  @override
  State<ChatInputWidget> createState() => _ChatInputWidgetState();
}

class _ChatInputWidgetState extends State<ChatInputWidget> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Input Field
          Row(
            children: [
              // Attach Button
              IconButton(
                onPressed: widget.isTyping ? null : widget.onAttachFile,
                icon: const Icon(Icons.attach_file),
                color: AppTheme.primaryColor,
              ),

              // Text Input
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    border: Border.all(
                      color: AppTheme.borderColor,
                    ),
                  ),
                  child: TextField(
                    controller: widget.controller,
                    enabled: !widget.isTyping,
                    maxLines: _isExpanded ? 4 : 1,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Ask your AI tutor anything...',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingM,
                        vertical: AppTheme.spacingM,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _isExpanded = value.length > 50;
                      });
                    },
                    onSubmitted: (value) {
                      if (value.trim().isNotEmpty && !widget.isTyping) {
                        widget.onSendMessage(value);
                        setState(() {
                          _isExpanded = false;
                        });
                      }
                    },
                  ),
                ),
              ),

              const SizedBox(width: AppTheme.spacingS),

              // Send Button
              DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.isTyping 
                      ? AppTheme.textTertiary
                      : AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusL),
                ),
                child: IconButton(
                  onPressed: widget.isTyping 
                      ? null
                      : () {
                          if (widget.controller.text.trim().isNotEmpty) {
                            widget.onSendMessage(widget.controller.text);
                            setState(() {
                              _isExpanded = false;
                            });
                          }
                        },
                  icon: widget.isTyping
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.send),
                  color: Colors.white,
                ),
              ),
            ],
          ),

          // Quick Actions
          if (!widget.isTyping) ...[
            const SizedBox(height: AppTheme.spacingM),
            _buildQuickActions(),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    final quickActions = [
      {'icon': Icons.help_outline, 'label': 'Help', 'action': 'Help me with my studies'},
      {'icon': Icons.quiz, 'label': 'Quiz', 'action': 'Create a quiz for me'},
      {'icon': Icons.help, 'label': 'Explain', 'action': 'Explain this concept'},
      {'icon': Icons.lightbulb, 'label': 'Tips', 'action': 'Give me study tips'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: quickActions.map((action) {
          return Padding(
            padding: const EdgeInsets.only(right: AppTheme.spacingS),
            child: ActionChip(
              avatar: Icon(
                action['icon'] as IconData,
                size: 16,
                color: AppTheme.primaryColor,
              ),
              label: Text(
                action['label'] as String,
                style: AppTheme.bodySmall.copyWith(
                  color: AppTheme.primaryColor,
                ),
              ),
              onPressed: () {
                widget.onSendMessage(action['action'] as String);
              },
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
              side: BorderSide(
                color: AppTheme.primaryColor.withValues(alpha: 0.3),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
