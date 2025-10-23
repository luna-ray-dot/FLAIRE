import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';
import '../services/voice_service.dart';
import '../models/ai_chat_message.dart';
import '../utils/logger.dart';

class MessageActions extends StatefulWidget {
  final AIChatMessage message;
  final VoidCallback? onCopy;
  final VoidCallback? onShare;
  final VoidCallback? onSpeak;

  const MessageActions({
    super.key,
    required this.message,
    this.onCopy,
    this.onShare,
    this.onSpeak,
  });

  @override
  State<MessageActions> createState() => _MessageActionsState();
}

class _MessageActionsState extends State<MessageActions> {
  final VoiceService _voiceService = VoiceService();
  bool _isSpeaking = false;

  Future<void> _copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: widget.message.content));
    widget.onCopy?.call();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('Copied to clipboard'),
            ],
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _shareMessage() async {
    try {
      String shareText = widget.message.content;

      // Add timestamp
      final time = widget.message.timestamp;
      final formattedTime =
          '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
      shareText =
          '[$formattedTime] ${widget.message.isUser ? 'Me' : 'FLAIRE AI'}:\n$shareText';

      // Add media info if present
      if (widget.message.mediaPath != null) {
        shareText +=
            '\n\n[${widget.message.type.toString().split('.').last.toUpperCase()} attached]';
      }

      await Share.share(
        shareText,
        subject: 'FLAIRE AI Conversation',
      );

      widget.onShare?.call();
    } catch (e) {
      Logger.error('Error sharing message: $e');
    }
  }

  Future<void> _toggleSpeak() async {
    if (_isSpeaking) {
      await _voiceService.stop();
      setState(() => _isSpeaking = false);
    } else {
      await _voiceService.initializeTTS();
      await _voiceService.speak(widget.message.content);
      setState(() => _isSpeaking = true);

      widget.onSpeak?.call();

      // Auto-update state when speech completes
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted && !_voiceService.isSpeaking) {
          setState(() => _isSpeaking = false);
        }
      });
    }
  }

  String _formatTimestamp(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${time.day}/${time.month}/${time.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Don't show actions for user messages (they're on the right)
    if (widget.message.isUser) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          _formatTimestamp(widget.message.timestamp),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 11,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Copy button
          _ActionButton(
            icon: Icons.content_copy,
            label: 'Copy',
            onTap: _copyToClipboard,
          ),

          const SizedBox(width: 8),

          // Speak button
          _ActionButton(
            icon: _isSpeaking
                ? Icons.stop_circle_outlined
                : Icons.play_circle_outline,
            label: _isSpeaking ? 'Stop' : 'Speak',
            onTap: _toggleSpeak,
            color: _isSpeaking ? const Color(0xFFEF4444) : null,
          ),

          const SizedBox(width: 8),

          // Share button
          _ActionButton(
            icon: Icons.share,
            label: 'Share',
            onTap: _shareMessage,
          ),

          const SizedBox(width: 12),

          // Timestamp
          Text(
            _formatTimestamp(widget.message.timestamp),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Colors.white.withValues(alpha: 0.6);

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        padding: EdgeInsets.symmetric(
          horizontal: _isPressed ? 6 : 8,
          vertical: _isPressed ? 3 : 4,
        ),
        decoration: BoxDecoration(
          color: _isPressed
              ? color.withValues(alpha: 0.3)
              : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.icon,
              size: 14,
              color: color,
            ),
            const SizedBox(width: 4),
            Text(
              widget.label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ).animate(target: _isPressed ? 1 : 0).scale(
            begin: const Offset(1, 1),
            end: const Offset(0.95, 0.95),
            duration: 100.ms,
          ),
    );
  }
}
