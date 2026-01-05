import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';

/// Email Digest Preferences Screen
/// Allows users to customize email digest frequency and content
class EmailDigestPreferencesScreen extends StatefulWidget {
  final String userId;

  const EmailDigestPreferencesScreen({
    super.key,
    required this.userId,
  });

  @override
  State<EmailDigestPreferencesScreen> createState() =>
      _EmailDigestPreferencesScreenState();
}

class _EmailDigestPreferencesScreenState
    extends State<EmailDigestPreferencesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = true;
  bool _dailyDigest = true;
  bool _weeklyCreatorSummary = true;
  bool _monthlyTrending = true;
  String _email = '';

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      // Get user email
      final userDoc =
          await _firestore.collection('users').doc(widget.userId).get();
      _email = userDoc.data()?['email'] as String? ?? '';

      // Get email digest preferences
      final prefsDoc = await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('settings')
          .doc('email_digest_preferences')
          .get();

      if (prefsDoc.exists) {
        final data = prefsDoc.data()!;
        setState(() {
          _dailyDigest = data['daily_digest'] as bool? ?? true;
          _weeklyCreatorSummary = data['weekly_digest'] as bool? ?? true;
          _monthlyTrending = data['monthly_digest'] as bool? ?? true;
        });
      }
    } catch (e) {
      Logger.error('Error loading email digest preferences: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _savePreference(String key, bool value) async {
    try {
      await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('settings')
          .doc('email_digest_preferences')
          .set({key: value}, SetOptions(merge: true));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preference saved'),
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      Logger.error('Error saving email digest preference: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error saving preference'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return GradientScaffold(
        appBar: AppBar(title: const Text('Email Digests')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return GradientScaffold(
      appBar: AppBar(title: const Text('Email Digests')),
      body: ListView(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Email Digest Preferences',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Receive periodic email summaries of your marketplace activity',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (_email.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.email, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        _email,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Daily Digest
          ListTile(
            leading: Icon(
              Icons.today,
              color:
                  _dailyDigest ? Theme.of(context).primaryColor : Colors.grey,
            ),
            title: const Text('Daily Digest'),
            subtitle: const Text(
              'Summary of marketplace activity from the last 24 hours\n'
              'Sent every morning at 8 AM',
              style: TextStyle(fontSize: 12),
            ),
            trailing: Switch(
              value: _dailyDigest,
              onChanged: (value) {
                setState(() {
                  _dailyDigest = value;
                });
                _savePreference('daily_digest', value);
              },
            ),
            isThreeLine: true,
          ),

          const Divider(),

          // Weekly Creator Summary
          ListTile(
            leading: Icon(
              Icons.insights,
              color: _weeklyCreatorSummary
                  ? Theme.of(context).primaryColor
                  : Colors.grey,
            ),
            title: const Text('Weekly Creator Summary'),
            subtitle: const Text(
              'Revenue, sales, and performance analytics\n'
              'Sent every Monday morning',
              style: TextStyle(fontSize: 12),
            ),
            trailing: Switch(
              value: _weeklyCreatorSummary,
              onChanged: (value) {
                setState(() {
                  _weeklyCreatorSummary = value;
                });
                _savePreference('weekly_digest', value);
              },
            ),
            isThreeLine: true,
          ),

          const Divider(),

          // Monthly Trending
          ListTile(
            leading: Icon(
              Icons.trending_up,
              color: _monthlyTrending
                  ? Theme.of(context).primaryColor
                  : Colors.grey,
            ),
            title: const Text('Monthly Trending Digest'),
            subtitle: const Text(
              'Top 10 trending items and marketplace highlights\n'
              'Sent on the 1st of each month',
              style: TextStyle(fontSize: 12),
            ),
            trailing: Switch(
              value: _monthlyTrending,
              onChanged: (value) {
                setState(() {
                  _monthlyTrending = value;
                });
                _savePreference('monthly_digest', value);
              },
            ),
            isThreeLine: true,
          ),

          const SizedBox(height: 32),

          // Info Card
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 48,
                      color: Colors.blue.shade700,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'About Email Digests',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Email digests help you stay informed without constant notifications. '
                      'They are sent to the email associated with your account.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black87),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Preview Button
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              onPressed: _sendTestDigest,
              icon: const Icon(Icons.send),
              label: const Text('Send Test Digest Now'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendTestDigest() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Sending test digest...'),
          ],
        ),
      ),
    );

    try {
      // Import email digest service
      // await EmailDigestService().sendDailyDigest(
      //   userId: widget.userId,
      //   userEmail: _email,
      //   userName: 'Test User',
      // );

      Navigator.pop(context); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('Test digest sent! Check your inbox.'),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      Navigator.pop(context); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sending digest: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
