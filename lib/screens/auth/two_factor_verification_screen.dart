import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';
import '../../services/two_factor_auth_service.dart';
import '../../utils/logger.dart';

class TwoFactorVerificationScreen extends StatefulWidget {
  final String userId;
  final VoidCallback onVerificationSuccess;
  final VoidCallback? onCancel;

  const TwoFactorVerificationScreen({
    super.key,
    required this.userId,
    required this.onVerificationSuccess,
    this.onCancel,
  });

  @override
  State<TwoFactorVerificationScreen> createState() =>
      _TwoFactorVerificationScreenState();
}

class _TwoFactorVerificationScreenState
    extends State<TwoFactorVerificationScreen> {
  final _totpController = TextEditingController();
  final _backupCodeController = TextEditingController();
  final _twoFactorService = TwoFactorAuthService();

  bool _isLoading = false;
  bool _useBackupCode = false;
  String? _errorMessage;
  final List<TextEditingController> _codeControllers =
      List.generate(6, (index) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (index) => FocusNode());

  @override
  void dispose() {
    _totpController.dispose();
    _backupCodeController.dispose();
    for (var controller in _codeControllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  Future<void> _verifyCode() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      Map<String, dynamic> result;

      if (_useBackupCode) {
        // Verify backup code
        final code = _backupCodeController.text.trim();
        if (code.isEmpty) {
          setState(() {
            _errorMessage = AppLocalizations.of(context)!.pleaseEnterBackupCode;
            _isLoading = false;
          });
          return;
        }

        result = await _twoFactorService.verifyBackupCode(
          userId: widget.userId,
          code: code,
        );
      } else {
        // Verify TOTP code
        final code = _codeControllers.map((c) => c.text).join();
        if (code.length != 6) {
          setState(() {
            _errorMessage =
                AppLocalizations.of(context)!.pleaseEnterComplete6DigitCode;
            _isLoading = false;
          });
          return;
        }

        result = await _twoFactorService.verifyTOTPCode(
          userId: widget.userId,
          code: code,
        );
      }

      if (result['success'] == true) {
        // Verification successful
        widget.onVerificationSuccess();
      } else {
        setState(() {
          _errorMessage = result['error'] ?? 'Verification failed';
          _isLoading = false;
        });

        // Clear code inputs
        if (!_useBackupCode) {
          for (var controller in _codeControllers) {
            controller.clear();
          }
          _focusNodes[0].requestFocus();
        } else {
          _backupCodeController.clear();
        }
      }
    } catch (e) {
      Logger.error('Error verifying 2FA code: $e');
      setState(() {
        _errorMessage =
            AppLocalizations.of(context)!.anErrorOccurredPleaseTryAgain;
        _isLoading = false;
      });
    }
  }

  void _onCodeChanged(int index, String value) {
    if (value.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }

    // Auto-submit when all 6 digits are entered
    if (index == 5 && value.isNotEmpty) {
      final code = _codeControllers.map((c) => c.text).join();
      if (code.length == 6) {
        _verifyCode();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.twoFactorAuthentication),
        leading: widget.onCancel != null
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: widget.onCancel,
              )
            : null,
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
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Icon
                const Icon(
                  Icons.security,
                  size: 80,
                  color: Colors.blue,
                ),
                const SizedBox(height: 24),

                // Title
                Text(
                  _useBackupCode
                      ? AppLocalizations.of(context)!.enterBackupCode
                      : AppLocalizations.of(context)!.enterVerificationCode,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),

                // Description
                Text(
                  _useBackupCode
                      ? AppLocalizations.of(context)!.backupCodeDescription
                      : AppLocalizations.of(context)!.totpCodeDescription,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                // Code input
                if (!_useBackupCode) ...[
                  // TOTP code input (6 boxes)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(
                      6,
                      (index) => SizedBox(
                        width: 45,
                        child: TextField(
                          controller: _codeControllers[index],
                          focusNode: _focusNodes[index],
                          textAlign: TextAlign.center,
                          keyboardType: TextInputType.number,
                          maxLength: 1,
                          enabled: !_isLoading,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.grey[100],
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (value) => _onCodeChanged(index, value),
                          onTap: () {
                            // Clear on tap for better UX
                            _codeControllers[index].clear();
                          },
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  // Backup code input
                  TextField(
                    controller: _backupCodeController,
                    enabled: !_isLoading,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                    ),
                    decoration: InputDecoration(
                      hintText: '12345678',
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                  ),
                ],

                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: Colors.red[700]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: Colors.red[700]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Verify button
                ElevatedButton(
                  onPressed: _isLoading ? null : _verifyCode,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          AppLocalizations.of(context)!.verify,
                          style: const TextStyle(fontSize: 16),
                        ),
                ),

                const SizedBox(height: 16),

                // Switch between TOTP and backup code
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () {
                          setState(() {
                            _useBackupCode = !_useBackupCode;
                            _errorMessage = null;
                          });
                        },
                  child: Text(
                    _useBackupCode
                        ? AppLocalizations.of(context)!
                            .useAuthenticatorAppCodeInstead
                        : AppLocalizations.of(context)!.useBackupCodeInstead,
                  ),
                ),

                const SizedBox(height: 24),

                // Help text
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.blue[700]),
                          const SizedBox(width: 8),
                          Text(
                            AppLocalizations.of(context)!.needHelp,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[700],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _useBackupCode
                            ? AppLocalizations.of(context)!.backupCodeHelpText
                            : AppLocalizations.of(context)!.totpCodeHelpText,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.blue[900],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
