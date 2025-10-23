import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Settings section widget
class SettingsSectionWidget extends StatelessWidget {

  const SettingsSectionWidget({
    super.key,
    required this.title,
    required this.children,
  });
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            child: Text(
              title,
              style: AppTheme.headline6.copyWith(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // Section Content
          ...children.map((child) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingL),
              child: child,
            );
          }),

          const SizedBox(height: AppTheme.spacingL),
        ],
      ),
    );
  }
}
