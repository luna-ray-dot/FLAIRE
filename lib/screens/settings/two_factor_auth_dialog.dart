import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../utils/logger.dart';
import '../../services/two_factor_auth_service.dart';
import '../../providers/auth_provider.dart';

class TwoFactorAuthDialog extends StatefulWidget {
  const TwoFactorAuthDialog({super.key});

  @override
  State<TwoFactorAuthDialog> createState() => _TwoFactorAuthDialogState();
}

class _TwoFactorAuthDialogState extends State<TwoFactorAuthDialog> {
  bool _isLoading = false;
  bool _is2FAEnabled = false;
  late TwoFactorAuthService _twoFactorService;
  String? _qrCodeData;
  List<String>? _backupCodes;

  @override
  void initState() {
    super.initState();
    _twoFactorService = TwoFactorAuthService();
    _check2FAStatus();
  }

  Future<void> _check2FAStatus() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) {
        throw Exception('User not authenticated');
      }

      final isEnabled =
          await _twoFactorService.is2FAEnabled(authProvider.user!.id);

      if (mounted) {
        setState(() {
          _is2FAEnabled = isEnabled;
          _isLoading = false;
        });
      }
    } catch (e) {
      Logger.error('Error checking 2FA status: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error checking 2FA status: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Two-Factor Authentication'),
      content: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_is2FAEnabled) ...[
                  const Text(
                    'Add an extra layer of security to your account by enabling two-factor authentication.',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _enable2FA,
                    icon: const Icon(Icons.security),
                    label: const Text('Enable 2FA'),
                  ),
                ] else ...[
                  const Text(
                    'Two-factor authentication is currently enabled on your account.',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _disable2FA,
                    icon: const Icon(Icons.security),
                    label: const Text('Disable 2FA'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Future<void> _enable2FA() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) {
        throw Exception('User not authenticated');
      }

      final result = await _twoFactorService.enable2FA(
        userId: authProvider.user!.id,
        userEmail: authProvider.user!.email,
      );

      if (result['success']) {
        setState(() {
          _is2FAEnabled = true;
          _qrCodeData = result['qrCodeData'];
          _backupCodes = result['backupCodes'];
          _isLoading = false;
        });

        // Show QR code and backup codes dialog
        _showSetupCompleteDialog();
      } else {
        throw Exception(result['error']);
      }
    } catch (e) {
      Logger.error('Error enabling 2FA: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text('Error enabling 2FA: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _disable2FA() async {
    // Show password confirmation dialog
    _showPasswordConfirmationDialog();
  }

  void _showPasswordConfirmationDialog() {
    final passwordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disable Two-Factor Authentication'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Enter your password to disable two-factor authentication:'),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _confirmDisable2FA(passwordController.text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Disable'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDisable2FA(String password) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) {
        throw Exception('User not authenticated');
      }

      final result = await _twoFactorService.disable2FA(
        userId: authProvider.user!.id,
        password: password,
      );

      if (result['success']) {
        setState(() {
          _is2FAEnabled = false;
          _isLoading = false;
        });

        messenger.showSnackBar(
          const SnackBar(
            content: Text('Two-factor authentication disabled successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception(result['error']);
      }
    } catch (e) {
      Logger.error('Error disabling 2FA: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text('Error disabling 2FA: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSetupCompleteDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('2FA Setup Complete'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Scan this QR code with your authenticator app:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (_qrCodeData != null)
                QrImageView(
                  data: _qrCodeData!,
                  version: QrVersions.auto,
                  size: 200.0,
                )
              else
                const SizedBox.shrink(),
              const SizedBox(height: 16),
              const Text(
                'Backup Codes (save these in a safe place):',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (_backupCodes != null)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: _backupCodes!
                        .map(
                          (code) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              code,
                              style: const TextStyle(fontFamily: 'monospace'),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              const SizedBox(height: 8),
              const Text(
                'These codes can be used to access your account if you lose your authenticator device.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
