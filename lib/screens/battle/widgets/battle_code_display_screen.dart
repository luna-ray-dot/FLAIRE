import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../widgets/ui/glass_card.dart';
import '../../../theme/app_theme.dart';
import '../../../config/responsive_typography.dart';

/// 🚀 P1.1 Task 2 & 3 + Phase 2.1: Battle Code Display with QR & Enhanced Sharing
/// Shows battle code with QR code and multiple sharing options
/// Phase 2.1: Added 15-minute countdown timer and expiry warning
class BattleCodeDisplayScreen extends StatefulWidget {
  final String battleCode;
  final String battleId;
  final String battleName;

  const BattleCodeDisplayScreen({
    super.key,
    required this.battleCode,
    required this.battleId,
    required this.battleName,
  });

  @override
  State<BattleCodeDisplayScreen> createState() =>
      _BattleCodeDisplayScreenState();
}

class _BattleCodeDisplayScreenState extends State<BattleCodeDisplayScreen> {
  late DateTime _expiryTime;
  late Stream<int> _countdownStream;

  @override
  void initState() {
    super.initState();
    // ⭐ Phase 2.1: 15-minute expiry from now
    _expiryTime = DateTime.now().add(const Duration(minutes: 15));
    _countdownStream = _createCountdownStream();
  }

  /// Create a stream that emits remaining seconds every second
  Stream<int> _createCountdownStream() async* {
    while (true) {
      final now = DateTime.now();
      final remaining = _expiryTime.difference(now).inSeconds;

      if (remaining <= 0) {
        yield 0;
        break;
      }

      yield remaining;
      await Future.delayed(const Duration(seconds: 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Battle Created!',
          style: ResponsiveTypography.headline1(context),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.purple.shade900,
              Colors.blue.shade900,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Success Icon
                const Icon(
                  Icons.check_circle,
                  color: Colors.greenAccent,
                  size: 80,
                ),
                const SizedBox(height: 16),

                // Success Message
                Text(
                  '🎉 Battle Created Successfully!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.battleName,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 18,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 32),

                // ⭐ Phase 2.1: Countdown Timer
                StreamBuilder<int>(
                  stream: _countdownStream,
                  initialData: 900, // 15 minutes in seconds
                  builder: (context, snapshot) {
                    final remainingSeconds = snapshot.data ?? 0;
                    final minutes = remainingSeconds ~/ 60;
                    final seconds = remainingSeconds % 60;

                    if (remainingSeconds <= 0) {
                      return GlassCard(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(Icons.warning,
                                  color: Colors.redAccent),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Battle code has expired! Create a new battle.',
                                  style: TextStyle(color: Colors.redAccent),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final isExpiringSoon = remainingSeconds <= 300; // 5 minutes

                    return GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.timer,
                              color: isExpiringSoon
                                  ? Colors.orange
                                  : Colors.white70,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Expires in: ',
                              style: TextStyle(
                                color: isExpiringSoon
                                    ? Colors.orange
                                    : Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                color: isExpiringSoon
                                    ? Colors.orange
                                    : Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // Battle Code Display
                GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text(
                          'BATTLE CODE',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Large Battle Code
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 20,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            widget.battleCode,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 8,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Copy Buttons Row
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _copyCode(context),
                                icon: const Icon(Icons.copy, size: 20),
                                label: const Text('Copy Code'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _copyAllInfo(context),
                                icon: const Icon(Icons.content_copy, size: 20),
                                label: const Text('Copy All'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.purple,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // QR Code Display
                GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text(
                          'SCAN TO JOIN',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // QR Code
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: QrImageView(
                            data: 'flaire://battle/join/${widget.battleCode}',
                            version: QrVersions.auto,
                            size: 200,
                            backgroundColor: Colors.white,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: Colors.black,
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: Colors.black,
                            ),
                            errorCorrectionLevel: QrErrorCorrectLevel.H,
                          ),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Players can scan this QR code to join instantly',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Share Options - Enhanced with 6 options
                const Text(
                  'SHARE BATTLE',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 16),

                // First row of share buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildShareButton(
                      context,
                      icon: Icons.copy_all,
                      label: 'Copy Link',
                      color: Colors.blue,
                      onTap: () => _copyLink(context),
                    ),
                    _buildShareButton(
                      context,
                      icon: Icons.chat,
                      label: 'WhatsApp',
                      color: const Color(0xFF25D366),
                      onTap: () => _shareWhatsApp(context),
                    ),
                    _buildShareButton(
                      context,
                      icon: Icons.telegram,
                      label: 'Telegram',
                      color: const Color(0xFF0088cc),
                      onTap: () => _shareTelegram(context),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Second row of share buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildShareButton(
                      context,
                      icon: Icons.message,
                      label: 'SMS',
                      color: Colors.green,
                      onTap: () => _shareSMS(context),
                    ),
                    _buildShareButton(
                      context,
                      icon: Icons.email,
                      label: 'Email',
                      color: Colors.red,
                      onTap: () => _shareEmail(context),
                    ),
                    _buildShareButton(
                      context,
                      icon: Icons.share,
                      label: 'More',
                      color: Colors.purple,
                      onTap: () => _shareGeneral(context),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Instructions
                GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.white70),
                            SizedBox(width: 8),
                            Text(
                              'How to Join',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildInstruction(
                            '1', 'Share the battle code with players'),
                        _buildInstruction(
                            '2', 'Players enter the code or scan QR'),
                        _buildInstruction('3', 'Battle starts when ready!'),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Done Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context)
                        .popUntil((route) => route.isFirst),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShareButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: color, width: 2),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstruction(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _copyCode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: widget.battleCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Text('Battle code "${widget.battleCode}" copied to clipboard!'),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  /// Copy complete battle information
  void _copyAllInfo(BuildContext context) {
    final fullInfo = '''
🎮 FLAIRE BATTLE INVITATION 🎮

Battle Name: ${widget.battleName}
Battle Code: ${widget.battleCode}
Battle Link: https://flaire.app/battle/join/${widget.battleCode}

HOW TO JOIN:
1. Open FLAIRE app
2. Go to Battles section
3. Tap "Join Battle"
4. Enter code: ${widget.battleCode}
   OR scan the QR code

See you in battle! 🔥
''';

    Clipboard.setData(ClipboardData(text: fullInfo));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            const Expanded(child: Text('Complete battle info copied!')),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // 🚀 P1.1 Task 3: Enhanced Sharing Methods

  /// Copy shareable link to clipboard
  void _copyLink(BuildContext context) {
    final link = 'https://flaire.app/battle/join/${widget.battleCode}';
    Clipboard.setData(ClipboardData(text: link));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            const Expanded(child: Text('Battle link copied to clipboard!')),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'View',
          textColor: Colors.white,
          onPressed: () {
            // Show the copied link
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: Colors.grey[900],
                title: const Text('Battle Link',
                    style: TextStyle(color: Colors.white)),
                content: SelectableText(
                  link,
                  style: const TextStyle(color: Colors.white70),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child:
                        const Text('OK', style: TextStyle(color: Colors.blue)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Share via WhatsApp
  void _shareWhatsApp(BuildContext context) async {
    final message = Uri.encodeComponent('🎮 Join my FLAIRE Battle!\n\n'
        'Battle: ${widget.battleName}\n'
        'Code: ${widget.battleCode}\n\n'
        'Open FLAIRE app and enter the code to join!');

    final whatsappUrl = 'https://wa.me/?text=$message';
    final uri = Uri.parse(whatsappUrl);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('WhatsApp is not installed'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  /// Share via Telegram
  void _shareTelegram(BuildContext context) async {
    final message = Uri.encodeComponent('🎮 Join my FLAIRE Battle!\n\n'
        'Battle: ${widget.battleName}\n'
        'Code: ${widget.battleCode}\n\n'
        'Open FLAIRE app and enter the code to join!');

    final telegramUrl =
        'https://t.me/share/url?url=https://flaire.app&text=$message';
    final uri = Uri.parse(telegramUrl);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Telegram is not installed'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  void _shareGeneral(BuildContext context) {
    final message = '''
🎮 Join my FLAIRE Battle!

Battle Name: ${widget.battleName}
Battle Code: ${widget.battleCode}

Open FLAIRE app and enter the code to join, or scan the QR code!
    ''';

    Share.share(
      message,
      subject: 'Join my FLAIRE Battle: ${widget.battleName}',
    );
  }

  void _shareSMS(BuildContext context) {
    final message = '''
Join my FLAIRE Battle "${widget.battleName}"! 
Code: ${widget.battleCode}
Open FLAIRE app and enter the code.
    ''';

    // Note: SMS sharing is platform-specific
    // This will open the share dialog where user can choose SMS
    Share.share(message);
  }

  void _shareEmail(BuildContext context) {
    final subject = 'Join my FLAIRE Battle: ${widget.battleName}';
    final body = '''
Hi!

You're invited to join my FLAIRE Battle!

Battle Name: ${widget.battleName}
Battle Code: ${widget.battleCode}

To join:
1. Open the FLAIRE app
2. Go to Battles
3. Tap "Join Battle"
4. Enter code: ${widget.battleCode}

Or scan the QR code (screenshot this email)!

See you in the battle! 🎮
    ''';

    Share.share(
      body,
      subject: subject,
    );
  }
}
