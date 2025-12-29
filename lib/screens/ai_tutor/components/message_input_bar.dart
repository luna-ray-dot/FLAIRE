import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_theme.dart';
import '../../../providers/ai_tutor_provider.dart';

/// 🏗️ MessageInputBar Component
///
/// ChatGPT-style input area with:
/// - Voice input button
/// - Multi-line text input
/// - Attachment button
/// - Send/Stop button with state indicators
/// - Responsive to keyboard
/// - Focus state animations
///
/// Extracted from unified_ai_chat_screen.dart to improve maintainability
class MessageInputBar extends StatelessWidget {
  final TextEditingController messageController;
  final FocusNode messageFocusNode;
  final Animation<double> voiceAnimation;
  final bool isListening;
  final String currentStreamingMessageId;
  final bool isGeneratingMedia;

  // Callbacks
  final VoidCallback onSendVoiceMessage;
  final VoidCallback onShowAttachmentMenu;
  final VoidCallback onSendMessage;
  final VoidCallback onStopStreaming;

  const MessageInputBar({
    super.key,
    required this.messageController,
    required this.messageFocusNode,
    required this.voiceAnimation,
    required this.isListening,
    required this.currentStreamingMessageId,
    required this.isGeneratingMedia,
    required this.onSendVoiceMessage,
    required this.onShowAttachmentMenu,
    required this.onSendMessage,
    required this.onStopStreaming,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: max(16, MediaQuery.of(context).viewInsets.bottom + 8),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.0),
            Colors.black.withValues(alpha: 0.05),
          ],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 🎨 ChatGPT-Style Text Input Field
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              constraints: const BoxConstraints(
                minHeight: 52,
                maxHeight: 320,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF2F2F2F), // ChatGPT dark gray
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: messageFocusNode.hasFocus
                      ? Colors.white.withValues(alpha: 0.25)
                      : Colors.white.withValues(alpha: 0.1),
                  width: 1.5,
                ),
                boxShadow: messageFocusNode.hasFocus
                    ? [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // 🎤 Voice Input Button - Left Side
                  _buildVoiceButton(),

                  // 📝 Text Input Field
                  Expanded(
                    child: _buildTextField(context),
                  ),

                  // 🔗 Attachment Button - Right Side
                  _buildAttachmentButton(),

                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),

          const SizedBox(width: 12),

          // ⬆️ Send/Stop Button
          _buildSendButton(),
        ],
      ),
    );
  }

  /// Voice input button with animation
  Widget _buildVoiceButton() {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onSendVoiceMessage,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedBuilder(
            animation: voiceAnimation,
            builder: (context, child) {
              return Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isListening
                      ? AppTheme.primaryColor.withValues(alpha: 0.15)
                      : Colors.transparent,
                ),
                child: Icon(
                  isListening ? Icons.mic : Icons.mic_none,
                  color: isListening
                      ? AppTheme.primaryColor
                      : Colors.white.withValues(alpha: 0.6),
                  size: 20,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Multi-line text input field
  Widget _buildTextField(BuildContext context) {
    return Scrollbar(
      thumbVisibility: false,
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: 52,
            maxHeight: 320,
          ),
          child: TextField(
            controller: messageController,
            focusNode: messageFocusNode,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15.5,
              fontWeight: FontWeight.w400,
              height: 1.6,
              letterSpacing: 0.1,
            ),
            decoration: InputDecoration(
              hintText: 'Message AI Tutor...',
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.35),
                fontSize: 15.5,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.1,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 16,
              ),
              isDense: false,
            ),
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            scrollPhysics: const NeverScrollableScrollPhysics(),
            onSubmitted: (_) => onSendMessage(),
            onChanged: (_) {
              // Trigger rebuild for send button state
              // This is handled by the parent widget's setState
            },
          ),
        ),
      ),
    );
  }

  /// Attachment menu button
  Widget _buildAttachmentButton() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onShowAttachmentMenu,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.transparent,
            ),
            child: Icon(
              Icons.attach_file_rounded,
              color: Colors.white.withValues(alpha: 0.6),
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  /// Send/Stop button with state-based styling
  Widget _buildSendButton() {
    return Consumer<AITutorProvider>(
      builder: (context, provider, child) {
        final isStreaming = currentStreamingMessageId.isNotEmpty;
        final isLoading = provider.isLoading || isGeneratingMedia;

        // ✅ FIX: Listen to text controller changes for real-time updates
        return ListenableBuilder(
          listenable: messageController,
          builder: (context, child) {
            final hasText = messageController.text.trim().isNotEmpty;

            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: (isStreaming || isLoading)
                      ? const LinearGradient(
                          colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                        )
                      : hasText
                          ? AppTheme.primaryGradient
                          : LinearGradient(
                              colors: [
                                Colors.grey.shade700,
                                Colors.grey.shade800,
                              ],
                            ),
                  shape: BoxShape.circle,
                  boxShadow: (hasText || isStreaming || isLoading)
                      ? [
                          BoxShadow(
                            color: (isStreaming || isLoading)
                                ? const Color(0xFFEF4444).withValues(alpha: 0.4)
                                : AppTheme.primaryColor.withValues(alpha: 0.4),
                            blurRadius: 12,
                            spreadRadius: 0,
                          ),
                        ]
                      : [],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: (isStreaming || isLoading)
                        ? onStopStreaming
                        : hasText
                            ? onSendMessage
                            : null,
                    borderRadius: BorderRadius.circular(22),
                    child: Center(
                      child: Icon(
                        (isStreaming || isLoading)
                            ? Icons.stop_rounded
                            : Icons.arrow_upward_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
