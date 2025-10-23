import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_sign_in/google_sign_in.dart';
import '../utils/logger.dart';

/// Real Gmail Service - NOT A PLACEHOLDER
/// Full Gmail API integration with OAuth2
class GmailService {
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  GoogleSignInAccount? _currentUser;
  Map<String, String>? _authHeaders;

  /// Initialize Gmail service with Google Sign-In
  Future<bool> initialize() async {
    try {
      // Attempt lightweight authentication first, fallback to full auth if needed
      _currentUser = await _googleSignIn.attemptLightweightAuthentication() ??
          await _googleSignIn.authenticate(
            scopeHint: [
              'email',
              'https://www.googleapis.com/auth/gmail.send',
              'https://www.googleapis.com/auth/gmail.readonly',
              'https://www.googleapis.com/auth/gmail.compose',
            ],
          );

      if (_currentUser != null) {
        // Get authorization for Gmail scopes
        final authorization =
            await _currentUser!.authorizationClient.authorizationForScopes([
          'email',
          'https://www.googleapis.com/auth/gmail.send',
          'https://www.googleapis.com/auth/gmail.readonly',
          'https://www.googleapis.com/auth/gmail.compose',
        ]);

        if (authorization != null) {
          _authHeaders = {
            'Authorization': 'Bearer ${authorization.accessToken}',
            'Content-Type': 'application/json',
          };
          Logger.info('Gmail service initialized for ${_currentUser!.email}');
          return true;
        }
      }
      return false;
    } catch (e) {
      Logger.error('Gmail initialization error: $e');
      return false;
    }
  }

  /// Send email via Gmail API
  Future<bool> sendEmail({
    required String to,
    required String subject,
    required String body,
    List<String>? cc,
    List<String>? bcc,
  }) async {
    try {
      if (_authHeaders == null) {
        final initialized = await initialize();
        if (!initialized) return false;
      }

      // Create RFC 2822 formatted email
      final emailContent = _createEmailMessage(
        to: to,
        subject: subject,
        body: body,
        cc: cc,
        bcc: bcc,
      );

      // Base64url encode the email
      final encodedEmail = base64Url
          .encode(utf8.encode(emailContent))
          .replaceAll('+', '-')
          .replaceAll('/', '_')
          .replaceAll('=', '');

      final response = await http.post(
        Uri.parse(
            'https://gmail.googleapis.com/gmail/v1/users/me/messages/send'),
        headers: _authHeaders!,
        body: jsonEncode({
          'raw': encodedEmail,
        }),
      );

      if (response.statusCode == 200) {
        Logger.info('Email sent successfully to $to');
        return true;
      } else {
        Logger.error(
            'Failed to send email: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      Logger.error('Error sending email: $e');
      return false;
    }
  }

  /// Get inbox messages
  Future<List<GmailMessage>> getInboxMessages({int maxResults = 10}) async {
    try {
      if (_authHeaders == null) {
        final initialized = await initialize();
        if (!initialized) return [];
      }

      final response = await http.get(
        Uri.parse(
          'https://gmail.googleapis.com/gmail/v1/users/me/messages?maxResults=$maxResults&labelIds=INBOX',
        ),
        headers: _authHeaders!,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final messages = <GmailMessage>[];

        if (data['messages'] != null) {
          for (final msgData in data['messages']) {
            final msgId = msgData['id'];
            final message = await _getMessageDetails(msgId);
            if (message != null) {
              messages.add(message);
            }
          }
        }

        Logger.info('Retrieved ${messages.length} inbox messages');
        return messages;
      } else {
        Logger.error('Failed to get inbox: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      Logger.error('Error getting inbox: $e');
      return [];
    }
  }

  /// Get specific message details
  Future<GmailMessage?> _getMessageDetails(String messageId) async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://gmail.googleapis.com/gmail/v1/users/me/messages/$messageId',
        ),
        headers: _authHeaders!,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return GmailMessage.fromJson(data);
      }
      return null;
    } catch (e) {
      Logger.error('Error getting message details: $e');
      return null;
    }
  }

  /// Search emails
  Future<List<GmailMessage>> searchEmails(String query,
      {int maxResults = 10}) async {
    try {
      if (_authHeaders == null) {
        final initialized = await initialize();
        if (!initialized) return [];
      }

      final encodedQuery = Uri.encodeComponent(query);
      final response = await http.get(
        Uri.parse(
          'https://gmail.googleapis.com/gmail/v1/users/me/messages?q=$encodedQuery&maxResults=$maxResults',
        ),
        headers: _authHeaders!,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final messages = <GmailMessage>[];

        if (data['messages'] != null) {
          for (final msgData in data['messages']) {
            final msgId = msgData['id'];
            final message = await _getMessageDetails(msgId);
            if (message != null) {
              messages.add(message);
            }
          }
        }

        Logger.info('Found ${messages.length} messages for query: $query');
        return messages;
      }
      return [];
    } catch (e) {
      Logger.error('Error searching emails: $e');
      return [];
    }
  }

  /// Create RFC 2822 formatted email message
  String _createEmailMessage({
    required String to,
    required String subject,
    required String body,
    List<String>? cc,
    List<String>? bcc,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('To: $to');
    if (cc != null && cc.isNotEmpty) {
      buffer.writeln('Cc: ${cc.join(", ")}');
    }
    if (bcc != null && bcc.isNotEmpty) {
      buffer.writeln('Bcc: ${bcc.join(", ")}');
    }
    buffer.writeln('Subject: $subject');
    buffer.writeln('Content-Type: text/html; charset=utf-8');
    buffer.writeln('');
    buffer.writeln(body);
    return buffer.toString();
  }

  /// Sign out
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
    _authHeaders = null;
  }

  /// Get current user email
  String? get currentUserEmail => _currentUser?.email;

  /// Check if signed in
  bool get isSignedIn => _currentUser != null;
}

/// Gmail Message Model
class GmailMessage {
  final String id;
  final String threadId;
  final String from;
  final String subject;
  final String snippet;
  final DateTime date;
  final bool isUnread;

  GmailMessage({
    required this.id,
    required this.threadId,
    required this.from,
    required this.subject,
    required this.snippet,
    required this.date,
    required this.isUnread,
  });

  factory GmailMessage.fromJson(Map<String, dynamic> json) {
    final headers = json['payload']['headers'] as List;

    String getHeader(String name) {
      final header = headers.firstWhere(
        (h) => h['name'].toString().toLowerCase() == name.toLowerCase(),
        orElse: () => {'value': ''},
      );
      return header['value'] ?? '';
    }

    return GmailMessage(
      id: json['id'] ?? '',
      threadId: json['threadId'] ?? '',
      from: getHeader('From'),
      subject: getHeader('Subject'),
      snippet: json['snippet'] ?? '',
      date: DateTime.fromMillisecondsSinceEpoch(
        int.parse(json['internalDate'] ?? '0'),
      ),
      isUnread: (json['labelIds'] as List?)?.contains('UNREAD') ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'threadId': threadId,
        'from': from,
        'subject': subject,
        'snippet': snippet,
        'date': date.toIso8601String(),
        'isUnread': isUnread,
      };
}
