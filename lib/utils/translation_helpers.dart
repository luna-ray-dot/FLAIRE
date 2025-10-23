import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../services/ai_translation_service.dart';
import '../core/services/service_registry.dart';

/// Extension to add translation capabilities to any widget
extension TranslatableWidget on Widget {
  /// Wrap widget with translation support
  Widget withTranslation(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return child ?? this;
      },
      child: this,
    );
  }
}

/// Mixin for widgets that need translation support
mixin TranslationMixin<T extends StatefulWidget> on State<T> {
  late AITranslationService _translationService;
  late LanguageProvider _languageProvider;

  @override
  void initState() {
    super.initState();
    _translationService = ServiceRegistry().get<AITranslationService>();
    _languageProvider = context.read<LanguageProvider>();
  }

  /// Translate text to current language
  Future<String> translateText(
    String text, {
    ContentType type = ContentType.general,
    String? context,
  }) async {
    final targetLanguage = _languageProvider.currentLanguageCode;

    if (context != null) {
      return await _translationService.translateWithContext(
        content: text,
        targetLanguage: targetLanguage,
        context: context,
      );
    }

    return await _translationService.translateContent(
      content: text,
      targetLanguage: targetLanguage,
      contentType: type,
    );
  }

  /// Translate multiple texts
  Future<List<String>> translateTexts(
    List<String> texts, {
    ContentType type = ContentType.general,
  }) async {
    return await _translationService.translateBatch(
      contents: texts,
      targetLanguage: _languageProvider.currentLanguageCode,
      contentType: type,
    );
  }

  /// Get current language code
  String get currentLanguage => _languageProvider.currentLanguageCode;

  /// Check if current language is RTL
  bool get isRTL => _languageProvider.isRTL;
}

/// Widget that automatically translates its text content
class TranslatedText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final ContentType contentType;
  final String? translationContext;

  const TranslatedText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.contentType = ContentType.general,
    this.translationContext,
  });

  @override
  State<TranslatedText> createState() => _TranslatedTextState();
}

class _TranslatedTextState extends State<TranslatedText> {
  String? _translatedText;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _translateText();
  }

  @override
  void didUpdateWidget(TranslatedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _translateText();
    }
  }

  Future<void> _translateText() async {
    setState(() => _isLoading = true);

    final languageProvider = context.read<LanguageProvider>();
    final translationService = ServiceRegistry().get<AITranslationService>();

    final translated = widget.translationContext != null
        ? await translationService.translateWithContext(
            content: widget.text,
            targetLanguage: languageProvider.currentLanguageCode,
            context: widget.translationContext!,
          )
        : await translationService.translateContent(
            content: widget.text,
            targetLanguage: languageProvider.currentLanguageCode,
            contentType: widget.contentType,
          );

    if (mounted) {
      setState(() {
        _translatedText = translated;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Text(
        widget.text,
        style: widget.style?.copyWith(color: Colors.grey),
        textAlign: widget.textAlign,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
      );
    }

    return Text(
      _translatedText ?? widget.text,
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    );
  }
}

/// Widget that shows both original and translated text
class DualLanguageText extends StatelessWidget {
  final String text;
  final TextStyle? primaryStyle;
  final TextStyle? secondaryStyle;
  final bool showOriginal;

  const DualLanguageText(
    this.text, {
    super.key,
    this.primaryStyle,
    this.secondaryStyle,
    this.showOriginal = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TranslatedText(
          text,
          style: primaryStyle,
        ),
        if (showOriginal) ...[
          const SizedBox(height: 4),
          Text(
            text,
            style: secondaryStyle ??
                TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
          ),
        ],
      ],
    );
  }
}
