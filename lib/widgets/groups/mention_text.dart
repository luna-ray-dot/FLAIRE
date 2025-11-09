import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../models/mention.dart';
import '../../config/responsive_typography.dart';

/// Widget to display text with highlighted mentions
///
/// Features:
/// - Highlights @mentions in different color
/// - Makes mentions tappable
/// - Preserves text styling
class MentionText extends StatelessWidget {
  final String text;
  final List<Mention> mentions;
  final TextStyle? style;
  final Function(String userId, String userName)? onMentionTap;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  const MentionText({
    super.key,
    required this.text,
    this.mentions = const [],
    this.style,
    this.onMentionTap,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    if (mentions.isEmpty) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      );
    }

    final textSpans = _buildTextSpans(context);

    return RichText(
      text: TextSpan(
        style: style ?? ResponsiveTypography.body1(context),
        children: textSpans,
      ),
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
      textAlign: textAlign ?? TextAlign.start,
    );
  }

  List<TextSpan> _buildTextSpans(BuildContext context) {
    final spans = <TextSpan>[];

    // Sort mentions by startIndex
    final sortedMentions = List<Mention>.from(mentions)
      ..sort((a, b) => a.startIndex.compareTo(b.startIndex));

    var currentIndex = 0;

    for (final mention in sortedMentions) {
      // Add text before mention
      if (mention.startIndex > currentIndex) {
        spans.add(
          TextSpan(
            text: text.substring(currentIndex, mention.startIndex),
          ),
        );
      }

      // Add mention span with highlighting
      final mentionText = text.substring(
        mention.startIndex,
        mention.startIndex + mention.length,
      );

      spans.add(
        TextSpan(
          text: mentionText,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
            backgroundColor:
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          ),
          recognizer: onMentionTap != null
              ? (TapGestureRecognizer()
                ..onTap = () => onMentionTap!(mention.userId, mention.userName))
              : null,
        ),
      );

      currentIndex = mention.startIndex + mention.length;
    }

    // Add remaining text after last mention
    if (currentIndex < text.length) {
      spans.add(
        TextSpan(
          text: text.substring(currentIndex),
        ),
      );
    }

    return spans;
  }
}

/// Simple mention chip widget
class MentionChip extends StatelessWidget {
  final String userName;
  final VoidCallback? onTap;
  final bool isCurrentUser;

  const MentionChip({
    super.key,
    required this.userName,
    this.onTap,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isCurrentUser
              ? Theme.of(context).colorScheme.secondary.withValues(alpha: 0.2)
              : Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isCurrentUser
                ? Theme.of(context).colorScheme.secondary
                : Theme.of(context).colorScheme.primary,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.alternate_email,
              size: 14,
              color: isCurrentUser
                  ? Theme.of(context).colorScheme.secondary
                  : Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Text(
              userName,
              style: ResponsiveTypography.label2(context).copyWith(
                color: isCurrentUser
                    ? Theme.of(context).colorScheme.secondary
                    : Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Badge showing unread mention count
class MentionBadge extends StatelessWidget {
  final int count;
  final VoidCallback? onTap;

  const MentionBadge({
    super.key,
    required this.count,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.alternate_email,
              size: 12,
              color: Theme.of(context).colorScheme.onError,
            ),
            const SizedBox(width: 4),
            Text(
              count > 99 ? '99+' : count.toString(),
              style: ResponsiveTypography.caption1(context).copyWith(
                color: Theme.of(context).colorScheme.onError,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
