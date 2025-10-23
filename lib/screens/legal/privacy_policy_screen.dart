import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Privacy Policy',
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
              Clipboard.setData(const ClipboardData(text: _privacyPolicyText));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Privacy Policy copied to clipboard'),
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
                      _privacyPolicyText,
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

const String _privacyPolicyText = '''
PRIVACY POLICY

1. INTRODUCTION

Flaire ("we," "our," or "us") is committed to protecting your privacy. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our AI-powered study platform.

2. INFORMATION WE COLLECT

2.1 Personal Information
- Name and email address
- Profile information and preferences
- Study goals and learning preferences
- Academic information and progress

2.2 Usage Information
- Study session data and progress
- Feature usage and interaction patterns
- Device information and app performance data
- Error logs and crash reports

2.3 Content Information
- Documents and materials you upload
- Study notes and flashcards you create
- Chat messages and AI interactions
- Battle and competition results

2.4 Technical Information
- Device type and operating system
- IP address and location data
- Browser type and version
- App version and installation details

3. HOW WE USE YOUR INFORMATION

3.1 Service Provision
- Provide and maintain our educational services
- Process your study materials and generate content
- Enable AI tutoring and adaptive learning
- Facilitate study groups and battles

3.2 Personalization
- Customize learning experiences
- Recommend relevant study materials
- Adapt difficulty levels and content
- Provide personalized study schedules

3.3 Communication
- Send study reminders and notifications
- Provide customer support
- Share important updates and announcements
- Respond to your inquiries

3.4 Improvement and Analytics
- Analyze usage patterns to improve our services
- Develop new features and capabilities
- Train and improve our AI models
- Conduct research and analytics

4. INFORMATION SHARING

4.1 We Do Not Sell Your Data
- We do not sell, trade, or rent your personal information to third parties
- We do not share your data for marketing purposes without consent

4.2 Limited Sharing
We may share your information in the following circumstances:
- With your explicit consent
- To comply with legal obligations
- To protect our rights and safety
- With service providers who assist our operations
- In case of business transfers or mergers

4.3 Anonymized Data
- We may share anonymized and aggregated data for research purposes
- This data cannot be used to identify individual users

5. DATA SECURITY

5.1 Security Measures
- Encryption of data in transit and at rest
- Regular security audits and assessments
- Access controls and authentication
- Secure data centers and infrastructure

5.2 Data Breach Response
- We have procedures to detect and respond to data breaches
- We will notify affected users and authorities as required by law
- We will take immediate action to secure compromised data

6. DATA RETENTION

6.1 Retention Periods
- Account data: Retained while your account is active
- Study progress: Retained for educational continuity
- Usage analytics: Retained for up to 2 years
- Support communications: Retained for up to 3 years

6.2 Data Deletion
- You can request deletion of your personal data
- We will delete data within 30 days of your request
- Some data may be retained for legal or safety reasons

7. YOUR RIGHTS AND CHOICES

7.1 Access and Control
- Access your personal information
- Update or correct your data
- Download your data in a portable format
- Delete your account and data

7.2 Communication Preferences
- Opt out of marketing communications
- Customize notification settings
- Manage study reminders
- Control data collection preferences

7.3 Privacy Settings
- Control who can see your profile
- Manage study group visibility
- Set battle and competition privacy
- Configure AI interaction preferences

8. CHILDREN'S PRIVACY (COPPA COMPLIANCE)

8.1 Age Requirements
- Our service is designed for users 13 and older
- We do not knowingly collect data from children under 13
- Parents can request deletion of their child's data

8.2 Parental Controls
- Parents can monitor their child's account activity
- Educational content is age-appropriate
- Limited data collection for users under 18

9. INTERNATIONAL DATA TRANSFERS

9.1 Global Operations
- We operate globally and may transfer data across borders
- We ensure adequate protection for international transfers
- We comply with applicable data protection laws

9.2 Regional Compliance
- GDPR compliance for European users
- CCPA compliance for California residents
- Other regional privacy law compliance

10. COOKIES AND TRACKING

10.1 Cookies
- We use cookies to improve your experience
- You can control cookie settings in your browser
- Some features may not work without cookies

10.2 Analytics
- We use analytics to understand usage patterns
- Analytics data is anonymized and aggregated
- You can opt out of analytics tracking

11. THIRD-PARTY SERVICES

11.1 Integrated Services
- We integrate with educational platforms and tools
- Third-party services have their own privacy policies
- We only share necessary data with integrated services

11.2 AI and Machine Learning
- We use third-party AI services for enhanced features
- AI providers are bound by strict data protection agreements
- Your data is processed securely by AI services

12. UPDATES TO THIS POLICY

12.1 Policy Changes
- We may update this Privacy Policy periodically
- We will notify you of significant changes
- Continued use constitutes acceptance of updated policy

12.2 Notification Methods
- In-app notifications
- Email notifications
- Website announcements
- Push notifications

13. CONTACT US

If you have questions about this Privacy Policy or our data practices, please contact us:

- Email: privacy@flaire.com
- Address: [Your Company Address]
- Phone: [Your Phone Number]

14. DATA PROTECTION OFFICER

For EU users, you can contact our Data Protection Officer at:
- Email: dpo@flaire.com

15. COMPLAINTS

If you believe we have violated your privacy rights, you can:
- Contact us directly to resolve the issue
- File a complaint with your local data protection authority
- Seek legal remedies as available under applicable law

16. EFFECTIVE DATE

This Privacy Policy is effective as of the date listed above and will remain in effect except with respect to any changes in its provisions in the future.
''';
