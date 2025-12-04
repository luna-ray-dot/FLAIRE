import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import '../../services/parental_consent_service.dart';

/// Parental consent screen for users under 13 (COPPA compliance)
class ParentalConsentScreen extends StatefulWidget {
  final String email;
  final String password;
  final String displayName;
  final DateTime birthdate;

  const ParentalConsentScreen({
    super.key,
    required this.email,
    required this.password,
    required this.displayName,
    required this.birthdate,
  });

  @override
  State<ParentalConsentScreen> createState() => _ParentalConsentScreenState();
}

class _ParentalConsentScreenState extends State<ParentalConsentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _parentEmailController = TextEditingController();
  final _parentalConsentService = ParentalConsentService();
  bool _isProcessing = false;

  @override
  void dispose() {
    _parentEmailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parental Consent Required'),
        elevation: 0,
        backgroundColor: Colors.transparent,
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
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.3),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.family_restroom,
                              color: Colors.orange[700],
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Parent Permission Needed',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Because you're under 13, we need your parent or guardian's permission before you can use FLAIRE.",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[800],
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Title
                  const Text(
                    "Parent's Email",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    "We'll send your parent an email to ask for their permission.",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Parent email field
                  TextFormField(
                    controller: _parentEmailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: "Parent's Email Address",
                      hintText: 'parent@example.com',
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Please enter your parent's email";
                      }
                      if (!value.contains('@')) {
                        return 'Please enter a valid email';
                      }
                      if (value.toLowerCase() == widget.email.toLowerCase()) {
                        return 'Parent email must be different from yours';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 32),

                  // What happens next
                  Container(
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
                            Icon(Icons.info_outline, color: Colors.blue),
                            SizedBox(width: 8),
                            Text(
                              'What happens next?',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildStep(
                          '1',
                          'Email sent to parent',
                          'Your parent receives an email explaining FLAIRE',
                        ),
                        const SizedBox(height: 12),
                        _buildStep(
                          '2',
                          'Parent reviews & approves',
                          'They click a link to give permission',
                        ),
                        const SizedBox(height: 12),
                        _buildStep(
                          '3',
                          'Account activated',
                          'You can start using FLAIRE!',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Privacy note
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          color: Colors.grey[700],
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'We take child safety seriously. Your data is protected and only used for educational purposes.',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Send email button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : _sendConsentEmail,
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isProcessing
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text(
                              'Send Email to Parent',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep(String number, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _sendConsentEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final authService = AuthService();

      // Create the account but mark it as pending parental consent
      final result = await authService.signUpWithEmailAndPassword(
        email: widget.email,
        password: widget.password,
        displayName: widget.displayName,
      );

      if (result.isSuccess && result.data != null) {
        final userId = result.data!.uid;

        // Store user data with parental consent pending
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .update({
          'birthdate': Timestamp.fromDate(widget.birthdate),
          'age': _calculateAge(widget.birthdate),
          'requiresParentalConsent': true,
          'parentalConsentGiven': false,
          'parentEmail': _parentEmailController.text.trim(),
          'accountStatus': 'pending_parental_consent',
          'isChild': true,
          'childSafeMode': true,
        });

        // Create consent request and send email using ParentalConsentService
        final consentToken = await _parentalConsentService.createConsentRequest(
          userId: userId,
          childName: widget.displayName,
          childEmail: widget.email,
          parentEmail: _parentEmailController.text.trim(),
          birthdate: widget.birthdate,
        );

        // Launch email client for parent
        await _parentalConsentService.sendConsentEmailViaMailto(
          context: context,
          parentEmail: _parentEmailController.text.trim(),
          childName: widget.displayName,
          consentToken: consentToken,
          userId: userId,
        );

        if (mounted) {
          // Navigate to pending consent screen
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/pending-consent',
            (route) => false,
            arguments: {
              'userId': userId,
              'parentEmail': _parentEmailController.text.trim(),
            },
          );
        }
      } else {
        throw Exception(result.errorMessage ?? 'Signup failed');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: \$e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  int _calculateAge(DateTime birthdate) {
    final now = DateTime.now();
    int age = now.year - birthdate.year;
    if (now.month < birthdate.month ||
        (now.month == birthdate.month && now.day < birthdate.day)) {
      age--;
    }
    return age;
  }
}
