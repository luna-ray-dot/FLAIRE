import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Terms of Service',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: () {
              Clipboard.setData(const ClipboardData(text: _termsOfServiceText));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Terms of Service copied to clipboard'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
            // Frosted info banner (uses dart:ui ImageFilter.blur)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Text(
                    'Track your progress and explore features.',
                    style: glassTextStyle(
                      ResponsiveTypography.body1(context),
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

                    Text(
                      'Last Updated: ${DateTime.now().toString().split(' ')[0]}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      _termsOfServiceText,
                      style: TextStyle(fontSize: 14, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const String _termsOfServiceText = '''
TERMS OF SERVICE

1. ACCEPTANCE OF TERMS

By accessing and using Flaire ("the App"), you accept and agree to be bound by the terms and provision of this agreement. If you do not agree to abide by the above, please do not use this service.

2. DESCRIPTION OF SERVICE

Flaire is an AI-powered study platform that provides:
- AI-powered learning and tutoring
- Adaptive learning with spaced repetition
- Real-time study battles and competitions
- Study groups and collaboration features
- Document processing and flashcard generation
- Proctored exam capabilities
- Cross-platform synchronization

3. USER ACCOUNTS

3.1 Account Creation
- You must provide accurate and complete information when creating an account
- You are responsible for maintaining the confidentiality of your account credentials
- You must be at least 13 years old to use this service

3.2 Account Security
- You are responsible for all activities that occur under your account
- You must notify us immediately of any unauthorized use of your account
- We reserve the right to suspend or terminate accounts that violate these terms

4. ACCEPTABLE USE

4.1 Permitted Uses
- Personal educational and study purposes
- Creating and sharing educational content
- Participating in study groups and battles
- Using AI tutoring features for learning

4.2 Prohibited Uses
You may not:
- Use the service for any illegal or unauthorized purpose
- Attempt to gain unauthorized access to any part of the service
- Upload malicious code, viruses, or harmful content
- Harass, abuse, or harm other users
- Violate any applicable laws or regulations
- Use automated systems to access the service without permission

5. CONTENT AND INTELLECTUAL PROPERTY

5.1 User Content
- You retain ownership of content you upload to the service
- By uploading content, you grant us a license to use, store, and process your content
- You are responsible for ensuring you have rights to any content you upload

5.2 Our Content
- The service and its original content are owned by Flaire and are protected by copyright and trademark laws
- You may not copy, modify, or distribute our content without permission

6. AI AND MACHINE LEARNING

6.1 AI Services
- Our AI services are provided "as is" and may not always be accurate
- AI-generated content should be verified for accuracy
- We continuously improve our AI models using anonymized user data

6.2 Data Usage
- We may use your data to improve our AI services
- Personal information is handled according to our Privacy Policy
- You can opt out of data collection for AI improvement

7. PRIVACY AND DATA PROTECTION

- Your privacy is important to us
- Please review our Privacy Policy for information on how we collect, use, and protect your data
- We comply with applicable data protection laws including GDPR and COPPA

8. PAYMENT AND SUBSCRIPTION

8.1 Free and Premium Features
- Basic features are available for free
- Premium features may require a subscription
- Subscription fees are non-refundable except as required by law

8.2 Billing
- Subscription fees are charged in advance
- You can cancel your subscription at any time
- Cancellation takes effect at the end of the current billing period

9. DISCLAIMERS AND LIMITATIONS

9.1 Service Availability
- We strive to maintain service availability but cannot guarantee 100% uptime
- We may temporarily suspend the service for maintenance or updates

9.2 Educational Content
- We do not guarantee the accuracy of educational content
- Users should verify information from multiple sources
- We are not responsible for academic outcomes

10. LIMITATION OF LIABILITY

TO THE MAXIMUM EXTENT PERMITTED BY LAW, FLAIRE SHALL NOT BE LIABLE FOR ANY INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL, OR PUNITIVE DAMAGES, INCLUDING WITHOUT LIMITATION, LOSS OF PROFITS, DATA, USE, GOODWILL, OR OTHER INTANGIBLE LOSSES.

11. TERMINATION

11.1 Termination by You
- You may terminate your account at any time
- Termination does not relieve you of obligations incurred before termination

11.2 Termination by Us
- We may terminate or suspend your account for violations of these terms
- We will provide reasonable notice when possible

12. CHANGES TO TERMS

- We may modify these terms at any time
- We will notify users of significant changes
- Continued use of the service constitutes acceptance of modified terms

13. GOVERNING LAW

These terms are governed by and construed in accordance with the laws of [Your Jurisdiction], without regard to conflict of law principles.

14. CONTACT INFORMATION

If you have any questions about these Terms of Service, please contact us at:
- Email: legal@flaire.com
- Address: [Your Company Address]

15. SEVERABILITY

If any provision of these terms is found to be unenforceable, the remaining provisions will remain in full force and effect.

16. ENTIRE AGREEMENT

These terms constitute the entire agreement between you and Flaire regarding the use of the service.
''';
