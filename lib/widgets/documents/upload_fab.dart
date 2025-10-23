import 'package:flutter/material.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';

/// Upload Floating Action Button
class UploadFAB extends StatelessWidget {
  const UploadFAB({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () {
        AppRouter.pushNamed(context, AppRouter.documentUploadRoute);
      },
      backgroundColor: AppTheme.primaryColor,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.upload),
      label: const Text('Upload'),
    );
  }
}
