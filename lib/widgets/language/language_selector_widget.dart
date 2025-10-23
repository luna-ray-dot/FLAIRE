import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/language_provider.dart';

/// Quick language selector widget that can be placed anywhere
///
/// Shows current language flag and opens language selector on tap
class LanguageQuickSelector extends StatelessWidget {
  final bool showLabel;
  final double size;
  final EdgeInsets? padding;

  const LanguageQuickSelector({
    super.key,
    this.showLabel = true,
    this.size = 40,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final currentLanguage = languageProvider.availableLanguages.firstWhere(
      (lang) => lang.locale == languageProvider.currentLocale,
      orElse: () => languageProvider.availableLanguages.first,
    );

    return InkWell(
      onTap: () => _showLanguageSelector(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).dividerColor,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Flag icon
            Text(
              currentLanguage.flag,
              style: TextStyle(fontSize: size * 0.6),
            ),

            if (showLabel) ...[
              const SizedBox(width: 8),
              Text(
                currentLanguage.nativeName,
                style: TextStyle(
                  fontSize: size * 0.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],

            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              size: size * 0.5,
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageSelector(BuildContext context) {
    final languageProvider =
        Provider.of<LanguageProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Title
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(
                    Icons.language,
                    size: 28,
                    color: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Select Language',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Language list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: languageProvider.availableLanguages.length,
                itemBuilder: (context, index) {
                  final language = languageProvider.availableLanguages[index];
                  final isSelected =
                      languageProvider.currentLocale == language.locale;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: isSelected ? 4 : 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isSelected
                            ? Theme.of(context).primaryColor
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Theme.of(context)
                                  .primaryColor
                                  .withValues(alpha: 0.1)
                              : Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            language.flag,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                      title: Text(
                        language.nativeName,
                        style: TextStyle(
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        language.name,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle,
                              color: Theme.of(context).primaryColor,
                              size: 28,
                            )
                          : const Icon(
                              Icons.circle_outlined,
                              color: Colors.grey,
                              size: 28,
                            ),
                      onTap: () async {
                        await languageProvider.changeLanguage(language.locale);

                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  Text(language.flag,
                                      style: const TextStyle(fontSize: 20)),
                                  const SizedBox(width: 12),
                                  Text(
                                      'Language changed to ${language.nativeName}'),
                                ],
                              ),
                              duration: const Duration(seconds: 2),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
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
}

/// Language selector floating action button
class LanguageFAB extends StatelessWidget {
  const LanguageFAB({super.key});

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final currentLanguage = languageProvider.availableLanguages.firstWhere(
      (lang) => lang.locale == languageProvider.currentLocale,
      orElse: () => languageProvider.availableLanguages.first,
    );

    return FloatingActionButton(
      mini: true,
      onPressed: () => _showLanguageSelector(context),
      child: Text(
        currentLanguage.flag,
        style: const TextStyle(fontSize: 20),
      ),
    );
  }

  void _showLanguageSelector(BuildContext context) {
    Navigator.pushNamed(context, '/language-selection');
  }
}

/// Language indicator for app bar
class LanguageAppBarIndicator extends StatelessWidget {
  const LanguageAppBarIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final currentLanguage = languageProvider.availableLanguages.firstWhere(
      (lang) => lang.locale == languageProvider.currentLocale,
      orElse: () => languageProvider.availableLanguages.first,
    );

    return IconButton(
      icon: Text(
        currentLanguage.flag,
        style: const TextStyle(fontSize: 24),
      ),
      onPressed: () => Navigator.pushNamed(context, '/language-selection'),
      tooltip: 'Change Language (${currentLanguage.nativeName})',
    );
  }
}
