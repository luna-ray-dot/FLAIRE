import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import '../../utils/logger.dart';

/// Email Digest Service
/// Sends periodic email summaries of marketplace activity
///
/// NOTE: Email functionality requires the 'mailer' package to be installed.
/// To enable email digests:
/// 1. Add to pubspec.yaml: mailer: ^6.0.1
/// 2. Uncomment the mailer imports above
/// 3. Uncomment the email sending implementation in each method
///
/// Features:
/// - Daily digest of marketplace notifications
/// - Weekly revenue summaries for creators
/// - Personalized recommendations
/// - Trending items alerts
class EmailDigestService {
  factory EmailDigestService() => _instance;
  EmailDigestService._internal();
  static final EmailDigestService _instance = EmailDigestService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Email configuration from environment variables
  static String get _smtpHost => dotenv.env['SMTP_HOST'] ?? 'smtp.gmail.com';

  static int get _smtpPort =>
      int.tryParse(dotenv.env['SMTP_PORT'] ?? '') ?? 587;

  static String get _senderEmail =>
      dotenv.env['SMTP_SENDER_EMAIL'] ?? 'noreply@flaire.app';

  static String get _senderPassword => dotenv.env['SMTP_SENDER_PASSWORD'] ?? '';

  static String get _senderName =>
      dotenv.env['SMTP_SENDER_NAME'] ?? 'FLAIRE Marketplace';

  /// Send daily digest to user
  Future<void> sendDailyDigest({
    required String userId,
    required String userEmail,
    required String userName,
  }) async {
    try {
      Logger.info('Generating daily digest for user: $userId');

      // Check if user has email digests enabled
      if (!await _isEmailDigestEnabled(userId, 'daily')) {
        Logger.info('Daily digest disabled for user: $userId');
        return;
      }

      // Get notifications from last 24 hours
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final notifications = await _getRecentNotifications(userId, yesterday);

      if (notifications.isEmpty) {
        Logger.info('No notifications for daily digest: $userId');
        return;
      }

      // Group notifications by type
      final grouped = _groupNotifications(notifications);

      // Generate email HTML
      final html = _generateDailyDigestHTML(
        userName: userName,
        notifications: grouped,
        totalCount: notifications.length,
      );

      // Send email
      await _sendEmail(
        to: userEmail,
        subject:
            '📬 Your Daily Marketplace Digest - ${DateTime.now().toString().split(' ')[0]}',
        htmlBody: html,
      );

      // Record digest sent
      await _recordDigestSent(userId, 'daily');

      Logger.info('Daily digest sent successfully to: $userEmail');
    } catch (e) {
      Logger.error('Error sending daily digest: $e');
    }
  }

  /// Send weekly creator revenue summary
  Future<void> sendWeeklyCreatorSummary({
    required String creatorId,
    required String creatorEmail,
    required String creatorName,
  }) async {
    try {
      Logger.info('Generating weekly summary for creator: $creatorId');

      // Check if user has email digests enabled
      if (!await _isEmailDigestEnabled(creatorId, 'weekly')) {
        Logger.info('Weekly digest disabled for creator: $creatorId');
        return;
      }

      // Get stats from last 7 days
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));

      // Get sales data
      final sales = await _getWeeklySales(creatorId, weekAgo);

      if (sales.isEmpty) {
        Logger.info('No sales this week for creator: $creatorId');
        // Still send email with "no sales" message
      }

      // Calculate stats
      final stats = _calculateWeeklyStats(sales);

      // Generate email HTML
      final html = _generateWeeklySummaryHTML(
        creatorName: creatorName,
        stats: stats,
        weekStart: weekAgo,
        weekEnd: DateTime.now(),
      );

      // Send email
      await _sendEmail(
        to: creatorEmail,
        subject:
            '💰 Your Weekly Revenue Summary - Week of ${weekAgo.toString().split(' ')[0]}',
        htmlBody: html,
      );

      // Record digest sent
      await _recordDigestSent(creatorId, 'weekly');

      Logger.info('Weekly summary sent successfully to: $creatorEmail');
    } catch (e) {
      Logger.error('Error sending weekly summary: $e');
    }
  }

  /// Send monthly trending items digest
  Future<void> sendMonthlyTrendingDigest({
    required String userId,
    required String userEmail,
    required String userName,
  }) async {
    try {
      Logger.info('Generating monthly trending digest for: $userId');

      // Check if user has email digests enabled
      if (!await _isEmailDigestEnabled(userId, 'monthly')) {
        Logger.info('Monthly digest disabled for user: $userId');
        return;
      }

      // Get trending items from last 30 days
      final monthAgo = DateTime.now().subtract(const Duration(days: 30));
      final trendingItems = await _getTrendingItems(monthAgo);

      if (trendingItems.isEmpty) {
        Logger.info('No trending items for monthly digest');
        return;
      }

      // Generate email HTML
      final html = _generateMonthlyTrendingHTML(
        userName: userName,
        items: trendingItems,
        month: DateTime.now().month,
        year: DateTime.now().year,
      );

      // Send email
      await _sendEmail(
        to: userEmail,
        subject:
            '🔥 Monthly Trending Items - ${_getMonthName(DateTime.now().month)} ${DateTime.now().year}',
        htmlBody: html,
      );

      // Record digest sent
      await _recordDigestSent(userId, 'monthly');

      Logger.info('Monthly trending digest sent to: $userEmail');
    } catch (e) {
      Logger.error('Error sending monthly trending digest: $e');
    }
  }

  // ==================== HELPER METHODS ====================

  /// Check if user has email digests enabled
  Future<bool> _isEmailDigestEnabled(String userId, String frequency) async {
    try {
      final prefsDoc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('email_digest_preferences')
          .get();

      if (!prefsDoc.exists) return true; // Default to enabled

      final prefs = prefsDoc.data();
      return prefs?['${frequency}_digest'] as bool? ?? true;
    } catch (e) {
      Logger.error('Error checking email digest preferences: $e');
      return true;
    }
  }

  /// Get recent notifications for user
  Future<List<Map<String, dynamic>>> _getRecentNotifications(
    String userId,
    DateTime since,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('createdAt', isGreaterThan: Timestamp.fromDate(since))
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
    } catch (e) {
      Logger.error('Error getting recent notifications: $e');
      return [];
    }
  }

  /// Get weekly sales for creator
  Future<List<Map<String, dynamic>>> _getWeeklySales(
    String creatorId,
    DateTime since,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('marketplace_unlocks')
          .where('creatorId', isEqualTo: creatorId)
          .where('unlockedAt', isGreaterThan: Timestamp.fromDate(since))
          .get();

      return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
    } catch (e) {
      Logger.error('Error getting weekly sales: $e');
      return [];
    }
  }

  /// Get trending items
  Future<List<Map<String, dynamic>>> _getTrendingItems(DateTime since) async {
    try {
      final snapshot = await _firestore
          .collection('marketplace_items')
          .where('status', isEqualTo: 'published')
          .where('publishedAt', isGreaterThan: Timestamp.fromDate(since))
          .orderBy('unlockCount', descending: true)
          .limit(10)
          .get();

      return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
    } catch (e) {
      Logger.error('Error getting trending items: $e');
      return [];
    }
  }

  /// Group notifications by type
  Map<String, List<Map<String, dynamic>>> _groupNotifications(
    List<Map<String, dynamic>> notifications,
  ) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};

    for (final notif in notifications) {
      final type = notif['type'] as String;
      if (!grouped.containsKey(type)) {
        grouped[type] = [];
      }
      grouped[type]!.add(notif);
    }

    return grouped;
  }

  /// Calculate weekly statistics
  Map<String, dynamic> _calculateWeeklyStats(
    List<Map<String, dynamic>> sales,
  ) {
    int totalSales = sales.length;
    int totalRevenue = 0;
    Set<String> uniqueBuyers = {};

    for (final sale in sales) {
      totalRevenue += (sale['pricePaid'] as int? ?? 0);
      if (sale['userId'] != null) {
        uniqueBuyers.add(sale['userId'] as String);
      }
    }

    int creatorEarnings = (totalRevenue * 0.7).round();

    return {
      'totalSales': totalSales,
      'totalRevenue': totalRevenue,
      'creatorEarnings': creatorEarnings,
      'uniqueBuyers': uniqueBuyers.length,
    };
  }

  /// Generate daily digest HTML
  String _generateDailyDigestHTML({
    required String userName,
    required Map<String, List<Map<String, dynamic>>> notifications,
    required int totalCount,
  }) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <style>
    body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; }
    .header { background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 30px; text-align: center; }
    .content { padding: 20px; }
    .section { margin-bottom: 30px; padding: 15px; background: #f8f9fa; border-radius: 8px; }
    .notification { margin-bottom: 15px; padding: 10px; background: white; border-left: 4px solid #667eea; }
    .footer { text-align: center; padding: 20px; color: #666; font-size: 12px; }
    .button { display: inline-block; padding: 12px 30px; background: #667eea; color: white; text-decoration: none; border-radius: 5px; margin: 10px 0; }
  </style>
</head>
<body>
  <div class="header">
    <h1>📬 Your Daily Digest</h1>
    <p>Hi $userName! Here's what happened in the marketplace today.</p>
  </div>
  <div class="content">
    <p><strong>$totalCount new notifications</strong></p>
    ${_generateNotificationSections(notifications)}
    <div style="text-align: center; margin-top: 30px;">
      <a href="https://flaire.app/marketplace" class="button">View Marketplace</a>
    </div>
  </div>
  <div class="footer">
    <p>You're receiving this because you have daily digests enabled.</p>
    <p><a href="https://flaire.app/settings/notifications">Update preferences</a></p>
  </div>
</body>
</html>
''';
  }

  /// Generate notification sections for email
  String _generateNotificationSections(
    Map<String, List<Map<String, dynamic>>> notifications,
  ) {
    final buffer = StringBuffer();

    for (final entry in notifications.entries) {
      final type = entry.key;
      final items = entry.value;

      buffer.write('<div class="section">');
      buffer.write('<h3>${_getNotificationTypeTitle(type)}</h3>');

      for (final item in items) {
        buffer.write('<div class="notification">');
        buffer.write('<strong>${item['title']}</strong><br>');
        buffer.write('${item['body']}');
        buffer.write('</div>');
      }

      buffer.write('</div>');
    }

    return buffer.toString();
  }

  /// Generate weekly summary HTML
  String _generateWeeklySummaryHTML({
    required String creatorName,
    required Map<String, dynamic> stats,
    required DateTime weekStart,
    required DateTime weekEnd,
  }) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <style>
    body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; }
    .header { background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%); color: white; padding: 30px; text-align: center; }
    .stat-card { background: white; padding: 20px; margin: 15px 0; border-radius: 8px; box-shadow: 0 2px 4px rgba(0,0,0,0.1); }
    .stat-value { font-size: 36px; font-weight: bold; color: #667eea; }
    .stat-label { font-size: 14px; color: #666; margin-top: 5px; }
    .button { display: inline-block; padding: 12px 30px; background: #667eea; color: white; text-decoration: none; border-radius: 5px; margin: 10px 0; }
    .footer { text-align: center; padding: 20px; color: #666; font-size: 12px; }
  </style>
</head>
<body>
  <div class="header">
    <h1>💰 Weekly Revenue Summary</h1>
    <p>Hey $creatorName! Here's how you did this week.</p>
    <p style="font-size: 14px;">${weekStart.toString().split(' ')[0]} to ${weekEnd.toString().split(' ')[0]}</p>
  </div>
  <div style="padding: 20px;">
    <div class="stat-card">
      <div class="stat-value">${stats['totalSales']}</div>
      <div class="stat-label">Total Sales</div>
    </div>
    <div class="stat-card">
      <div class="stat-value">${stats['creatorEarnings']} LP</div>
      <div class="stat-label">Your Earnings (70%)</div>
    </div>
    <div class="stat-card">
      <div class="stat-value">${stats['uniqueBuyers']}</div>
      <div class="stat-label">Unique Buyers</div>
    </div>
    <div style="text-align: center; margin-top: 30px;">
      <a href="https://flaire.app/marketplace/earnings" class="button">View Detailed Analytics</a>
    </div>
  </div>
  <div class="footer">
    <p>Keep creating great content!</p>
    <p><a href="https://flaire.app/settings/email-digests">Update digest preferences</a></p>
  </div>
</body>
</html>
''';
  }

  /// Generate monthly trending HTML
  String _generateMonthlyTrendingHTML({
    required String userName,
    required List<Map<String, dynamic>> items,
    required int month,
    required int year,
  }) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <style>
    body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; }
    .header { background: linear-gradient(135deg, #fa709a 0%, #fee140 100%); color: white; padding: 30px; text-align: center; }
    .item { background: white; padding: 15px; margin: 15px 0; border-radius: 8px; box-shadow: 0 2px 4px rgba(0,0,0,0.1); }
    .item-title { font-size: 18px; font-weight: bold; color: #333; }
    .item-stats { font-size: 14px; color: #666; margin-top: 5px; }
    .button { display: inline-block; padding: 12px 30px; background: #667eea; color: white; text-decoration: none; border-radius: 5px; margin: 10px 0; }
    .footer { text-align: center; padding: 20px; color: #666; font-size: 12px; }
  </style>
</head>
<body>
  <div class="header">
    <h1>🔥 Trending This Month</h1>
    <p>Hi $userName! Check out what's hot in the marketplace.</p>
    <p style="font-size: 14px;">${_getMonthName(month)} $year</p>
  </div>
  <div style="padding: 20px;">
    <h2>Top 10 Trending Items</h2>
    ${_generateItemsList(items)}
    <div style="text-align: center; margin-top: 30px;">
      <a href="https://flaire.app/marketplace/trending" class="button">Explore Marketplace</a>
    </div>
  </div>
  <div class="footer">
    <p>Discover amazing content created by your peers!</p>
    <p><a href="https://flaire.app/settings/email-digests">Update digest preferences</a></p>
  </div>
</body>
</html>
''';
  }

  /// Generate items list HTML
  String _generateItemsList(List<Map<String, dynamic>> items) {
    final buffer = StringBuffer();

    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      buffer.write('<div class="item">');
      buffer.write('<div class="item-title">${i + 1}. ${item['title']}</div>');
      buffer.write('<div class="item-stats">');
      buffer.write('${item['unlockCount']} unlocks • ');
      buffer.write('${item['priceLP']} LP • ');
      buffer.write('${(item['qualityScore'] * 10).toStringAsFixed(1)}/10');
      buffer.write('</div>');
      buffer.write('</div>');
    }

    return buffer.toString();
  }

  /// Send email via SMTP
  Future<void> _sendEmail({
    required String to,
    required String subject,
    required String htmlBody,
  }) async {
    try {
      // Create SMTP server configuration from environment variables
      final smtpServer = SmtpServer(
        _smtpHost,
        port: _smtpPort,
        username: _senderEmail,
        password: _senderPassword,
        // Use STARTTLS for secure connection (works with most SMTP providers)
        ignoreBadCertificate: false,
        ssl: false, // STARTTLS starts unencrypted then upgrades
        allowInsecure: false,
      );

      final message = Message()
        ..from = Address(_senderEmail, _senderName)
        ..recipients.add(to)
        ..subject = subject
        ..html = htmlBody;

      final sendReport = await send(message, smtpServer);
      Logger.info('Email sent: ${sendReport.toString()}');
    } catch (e) {
      Logger.error('Error sending email: $e');
      rethrow;
    }
  }

  /// Record digest sent
  Future<void> _recordDigestSent(String userId, String frequency) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('email_digests')
          .add({
        'frequency': frequency,
        'sentAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error recording digest sent: $e');
    }
  }

  /// Get notification type title
  String _getNotificationTypeTitle(String type) {
    const titles = {
      'itemPublished': '✅ Items Published',
      'itemPurchased': '💰 Sales',
      'itemComment': '💬 Comments',
      'itemRating': '⭐ Ratings',
      'revenueMilestone': '🎉 Milestones',
      'itemUnlocked': '🎉 Purchases',
      'itemVersionUpdate': '🆕 Updates',
      'creatorNewItem': '📚 New Items',
    };

    return titles[type] ?? 'Notifications';
  }

  /// Get month name
  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[month - 1];
  }
}
