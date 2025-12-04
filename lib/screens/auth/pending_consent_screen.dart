import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../services/parental_consent_service.dart';

/// Screen shown to users whose accounts are pending parental consent
class PendingConsentScreen extends StatefulWidget {
  final String? userId;
  final String? parentEmail;

  const PendingConsentScreen({
    super.key,
    this.userId,
    this.parentEmail,
  });

  @override
  State<PendingConsentScreen> createState() => _PendingConsentScreenState();
}

class _PendingConsentScreenState extends State<PendingConsentScreen> {
  final _parentalConsentService = ParentalConsentService();
  bool _isChecking = false;
  bool _isResending = false;
  Map<String, dynamic>? _consentStatus;
  String? _currentUserId;
  String? _currentParentEmail;

  @override
  void initState() {
    super.initState();
    _initializeUserData();
  }

  void _initializeUserData() {
    // Try to get userId from arguments or current user
    _currentUserId = widget.userId ?? FirebaseAuth.instance.currentUser?.uid;
    _currentParentEmail = widget.parentEmail;

    if (_currentUserId != null) {
      _loadConsentStatus();
    }
  }

  Future<void> _loadConsentStatus() async {
    if (_currentUserId == null) return;

    setState(() => _isChecking = true);

    try {
      final status =
          await _parentalConsentService.getConsentStatus(_currentUserId!);
      if (mounted) {
        setState(() {
          _consentStatus = status;
          _currentParentEmail ??= status?['parentEmail'] as String?;
        });
      }
    } catch (e) {
      // Handle error silently
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _checkStatus() async {
    setState(() => _isChecking = true);

    try {
      final isApproved = await _parentalConsentService.checkConsentApproved(
        _currentUserId!,
      );

      if (isApproved && mounted) {
        // Navigate to main app
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/dashboard',
          (route) => false,
        );
        return;
      }

      // Reload status
      await _loadConsentStatus();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Consent is still pending. Please ask your parent to check their email.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error checking status: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _resendEmail() async {
    if (_currentUserId == null || _currentParentEmail == null) return;

    setState(() => _isResending = true);

    try {
      // Get consent token from existing request
      final status =
          await _parentalConsentService.getConsentStatus(_currentUserId!);
      final consentToken = status?['consentToken'] as String?;
      final childName = status?['childName'] as String? ?? 'Your child';

      if (consentToken != null && mounted) {
        await _parentalConsentService.sendConsentEmailViaMailto(
          context: context,
          parentEmail: _currentParentEmail!,
          childName: childName,
          consentToken: consentToken,
          userId: _currentUserId!,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text(
                    'Email client opened. Please send the email to your parent.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Waiting for Parent'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
            tooltip: 'Sign Out',
          ),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),

                // Icon
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.hourglass_empty,
                    size: 64,
                    color: Colors.orange[700],
                  ),
                ),

                const SizedBox(height: 32),

                // Title
                const Text(
                  'Waiting for Parent Approval',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 16),

                // Description
                Text(
                  "We've sent an email to your parent asking for permission. Once they approve, you can start using FLAIRE!",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 32),

                // Status card
                if (_consentStatus != null || _currentParentEmail != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Request Status',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildStatusRow(
                          'Parent Email',
                          _currentParentEmail ?? 'Unknown',
                        ),
                        const SizedBox(height: 8),
                        _buildStatusRow(
                          'Status',
                          _getStatusText(_consentStatus?['status'] as String?),
                        ),
                        if (_consentStatus?['createdAt'] != null) ...[
                          const SizedBox(height: 8),
                          _buildStatusRow(
                            'Requested On',
                            _formatDate(_consentStatus!['createdAt']),
                          ),
                        ],
                      ],
                    ),
                  ),

                const SizedBox(height: 24),

                // Check status button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _isChecking ? null : _checkStatus,
                    icon: _isChecking
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                    label: Text(_isChecking ? 'Checking...' : 'Check Status'),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Resend email button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: _isResending ? null : _resendEmail,
                    icon: _isResending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.email_outlined),
                    label: Text(
                        _isResending ? 'Opening...' : 'Resend Email to Parent'),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Tips section
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.lightbulb_outline, color: Colors.blue),
                          SizedBox(width: 8),
                          Text(
                            'Tips',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '• Ask your parent to check their email (including spam folder)\n'
                        '• The email was sent from FLAIRE\n'
                        '• Your parent needs to click the approval link\n'
                        '• Come back here and tap "Check Status" after they approve',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Sign out / use different account
                TextButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.person_outline),
                  label: const Text('Use a Different Account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  String _getStatusText(String? status) {
    switch (status) {
      case 'pending':
        return 'Pending Approval';
      case 'approved':
        return 'Approved';
      case 'denied':
        return 'Denied';
      case 'expired':
        return 'Expired';
      default:
        return 'Unknown';
    }
  }

  String _formatDate(dynamic timestamp) {
    try {
      if (timestamp == null) return 'Unknown';
      final date = (timestamp as dynamic).toDate() as DateTime;
      return DateFormat('MMM d, yyyy').format(date);
    } catch (e) {
      return 'Unknown';
    }
  }
}
