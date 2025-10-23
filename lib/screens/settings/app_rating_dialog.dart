import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import '../../utils/logger.dart';
import '../../providers/auth_provider.dart';

class AppRatingDialog extends StatefulWidget {
  const AppRatingDialog({super.key});

  @override
  State<AppRatingDialog> createState() => _AppRatingDialogState();
}

class _AppRatingDialogState extends State<AppRatingDialog> {
  int _selectedRating = 0;
  final TextEditingController _feedbackController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rate Flaire'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'How would you rate your experience with Flaire?',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),

            // Star Rating
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedRating = index + 1;
                    });
                  },
                  child: Icon(
                    index < _selectedRating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 40,
                  ),
                );
              }),
            ),

            const SizedBox(height: 20),

            // Rating Description
            if (_selectedRating > 0)
              Text(
                _getRatingDescription(_selectedRating),
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),

            const SizedBox(height: 20),

            // Feedback Text Field
            if (_selectedRating > 0 && _selectedRating < 5)
              TextField(
                controller: _feedbackController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Tell us how we can improve (optional)',
                  border: OutlineInputBorder(),
                  hintText: 'Your feedback helps us make Flaire better...',
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Maybe Later'),
        ),
        if (_selectedRating > 0)
          ElevatedButton(
            onPressed: _isSubmitting ? null : _submitRating,
            child: _isSubmitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Submit'),
          ),
      ],
    );
  }

  String _getRatingDescription(int rating) {
    switch (rating) {
      case 1:
        return 'Poor - We\'re sorry to hear that';
      case 2:
        return 'Fair - We\'ll work to improve';
      case 3:
        return 'Good - Thanks for the feedback';
      case 4:
        return 'Great - We\'re glad you like it';
      case 5:
        return 'Excellent - Thank you so much!';
      default:
        return '';
    }
  }

  Future<void> _submitRating() async {
    setState(() => _isSubmitting = true);

    try {
      // Submit rating to Firestore
      await _saveRatingToFirestore();

      // Save rating locally to prevent repeated prompts
      await _saveRatingLocally();

      if (mounted) {
        Navigator.pop(context);

        if (_selectedRating >= 4) {
          // High rating - encourage app store review
          _showAppStoreReviewDialog();
        } else {
          // Low rating - thank for feedback
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Thank you for your feedback! We\'ll use it to improve Flaire.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      Logger.error('Error submitting rating: $e');
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting rating: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveRatingToFirestore() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      await FirebaseFirestore.instance.collection('app_ratings').add({
        'userId': authProvider.user!.id,
        'rating': _selectedRating,
        'timestamp': FieldValue.serverTimestamp(),
        'platform': Platform.isIOS ? 'iOS' : 'Android',
        'appVersion': _getAppVersion(),
      });
    } catch (e) {
      Logger.error('Error saving rating to Firestore: $e');
      // Don't throw error, just log it
    }
  }

  Future<void> _saveRatingLocally() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasRatedApp', true);
    await prefs.setInt('lastRating', _selectedRating);
  }

  void _showAppStoreReviewDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Love Flaire?'),
        content: const Text(
          'We\'re thrilled you\'re enjoying Flaire! Would you mind taking a moment to rate us on the app store? Your review helps other students discover our platform.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _openAppStore();
            },
            child: const Text('Rate on App Store'),
          ),
        ],
      ),
    );
  }

  Future<void> _openAppStore() async {
    try {
      // App store URLs for Flaire
      const String appStoreUrl =
          'https://apps.apple.com/app/flaire-ai-study-companion/id123456789';
      const String playStoreUrl =
          'https://play.google.com/store/apps/details?id=com.flaire.studyapp';

      // Detect platform and open appropriate store
      if (Theme.of(context).platform == TargetPlatform.iOS) {
        await _launchUrl(Uri.parse(appStoreUrl));
      } else {
        await _launchUrl(Uri.parse(playStoreUrl));
      }
    } catch (e) {
      Logger.error('Error opening app store: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open app store. Please try again later.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _launchUrl(Uri url) async {
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Could not launch $url');
    }
  }

  String _getAppVersion() {
    try {
      // In a real app, you would get this from package_info_plus
      // For now, return a placeholder version
      return '1.0.0';
    } catch (e) {
      return '1.0.0';
    }
  }
}
