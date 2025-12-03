/// Deep Link Initialization Service
///
/// Handles initialization and listening for deep links from:
/// - App launch (cold start)
/// - App opened via deep link (warm start)
/// - Universal Links (iOS)
/// - App Links (Android)
///
/// Usage:
/// ```dart
/// // In main.dart, after runApp:
/// await DeepLinkService.instance.initialize();
/// ```
library;

import 'dart:async';
import 'package:app_links/app_links.dart';
import '../utils/logger.dart';
import 'deep_link_handler.dart';

/// Deep link routes for URL-based navigation
class DeepLinkRoutes {
  static const String flashcard = 'flashcard';
  static const String study = 'study';
  static const String battle = 'battle';
  static const String course = 'course';
  static const String exam = 'exam';
  static const String achievement = 'achievement';
  static const String invite = 'invite';
  static const String share = 'share';
  static const String review = 'review';
  static const String timetable = 'timetable';
}

/// Deep Link Service
///
/// Singleton service that manages deep link listening and routing.
class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  static DeepLinkService get instance => _instance;
  DeepLinkService._internal();

  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;
  bool _isInitialized = false;
  Uri? _initialLink;
  final _pendingLinks = <Uri>[];

  /// Check if the service is initialized
  bool get isInitialized => _isInitialized;

  /// Get the initial link that launched the app (if any)
  Uri? get initialLink => _initialLink;

  /// Initialize the deep link service
  ///
  /// Call this after [DeepLinkHandler.setNavigatorKey] has been called.
  Future<void> initialize() async {
    if (_isInitialized) {
      Logger.warning('DeepLinkService already initialized');
      return;
    }

    try {
      _appLinks = AppLinks();

      // Check for initial link (app opened via deep link)
      _initialLink = await _appLinks.getInitialLink();
      if (_initialLink != null) {
        Logger.info('App launched with deep link: $_initialLink');
        // Queue the initial link to be processed after navigation is ready
        _pendingLinks.add(_initialLink!);
      }

      // Listen for incoming links while app is running
      _linkSubscription = _appLinks.uriLinkStream.listen(
        _handleIncomingLink,
        onError: (error) {
          Logger.error('Deep link stream error', error);
        },
      );

      _isInitialized = true;
      Logger.info('DeepLinkService initialized successfully');
    } catch (e, stackTrace) {
      Logger.error('Failed to initialize DeepLinkService', null, e, stackTrace);
    }
  }

  /// Process any pending deep links
  ///
  /// Call this after the app's navigation is ready.
  Future<void> processPendingLinks() async {
    if (_pendingLinks.isEmpty) return;

    Logger.info('Processing ${_pendingLinks.length} pending deep links');

    for (final uri in _pendingLinks) {
      await _handleIncomingLink(uri);
    }

    _pendingLinks.clear();
  }

  /// Handle incoming deep link
  Future<void> _handleIncomingLink(Uri uri) async {
    try {
      Logger.info('Handling deep link: $uri');

      final payload = _uriToPayload(uri);
      if (payload != null) {
        await DeepLinkHandler().handleDeepLink(payload);
      } else {
        Logger.warning('Could not parse deep link: $uri');
      }
    } catch (e, stackTrace) {
      Logger.error('Error handling deep link', null, e, stackTrace);
    }
  }

  /// Convert URI to payload for DeepLinkHandler
  String? _uriToPayload(Uri uri) {
    try {
      // Handle custom scheme (flaire://...)
      if (uri.scheme == 'flaire') {
        return _parseCustomSchemeUri(uri);
      }

      // Handle universal links (https://app.flaire.io/... or https://flaire.io/...)
      if (uri.scheme == 'https' &&
          (uri.host == 'app.flaire.io' || uri.host == 'flaire.io')) {
        return _parseUniversalLinkUri(uri);
      }

      Logger.warning('Unknown deep link scheme: ${uri.scheme}');
      return null;
    } catch (e) {
      Logger.error('Error parsing URI to payload: $e');
      return null;
    }
  }

  /// Parse custom scheme URI (flaire://type/id?params)
  String? _parseCustomSchemeUri(Uri uri) {
    final path = uri.pathSegments;
    final params = uri.queryParameters;

    if (path.isEmpty) return null;

    final type = path.first;
    final data = <String, dynamic>{
      'type': _mapRouteToType(type),
      'params': <String, dynamic>{
        ...params,
        if (path.length > 1) 'id': path[1],
      },
    };

    return _encodePayload(data);
  }

  /// Parse universal link URI (https://app.flaire.io/route/id?params)
  String? _parseUniversalLinkUri(Uri uri) {
    final path = uri.pathSegments;
    final params = uri.queryParameters;

    if (path.isEmpty) return null;

    final type = path.first;
    final data = <String, dynamic>{
      'type': _mapRouteToType(type),
      'params': <String, dynamic>{
        ...params,
        if (path.length > 1) 'id': path[1],
      },
    };

    return _encodePayload(data);
  }

  /// Map route string to DeepLinkType name
  String _mapRouteToType(String route) {
    switch (route.toLowerCase()) {
      case DeepLinkRoutes.flashcard:
        return 'flashcardSession';
      case DeepLinkRoutes.study:
        return 'dailyQueue';
      case DeepLinkRoutes.battle:
      case DeepLinkRoutes.invite:
        return 'battleInvite';
      case DeepLinkRoutes.course:
        return 'courseDetail';
      case DeepLinkRoutes.exam:
        return 'examReminder';
      case DeepLinkRoutes.achievement:
        return 'achievement';
      case DeepLinkRoutes.review:
        return 'reviewSession';
      case DeepLinkRoutes.timetable:
        return 'timetableEvent';
      case DeepLinkRoutes.share:
        return 'documentUpload';
      default:
        return 'unknown';
    }
  }

  /// Encode payload data to JSON string
  String _encodePayload(Map<String, dynamic> data) {
    // Manual JSON encoding to avoid import
    final buffer = StringBuffer('{');
    var first = true;

    for (final entry in data.entries) {
      if (!first) buffer.write(',');
      first = false;

      buffer.write('"${entry.key}":');

      if (entry.value is String) {
        buffer.write('"${entry.value}"');
      } else if (entry.value is Map) {
        buffer.write(_encodeMap(entry.value as Map<String, dynamic>));
      } else {
        buffer.write(entry.value);
      }
    }

    buffer.write('}');
    return buffer.toString();
  }

  /// Encode nested map to JSON string
  String _encodeMap(Map<String, dynamic> map) {
    final buffer = StringBuffer('{');
    var first = true;

    for (final entry in map.entries) {
      if (!first) buffer.write(',');
      first = false;

      buffer.write('"${entry.key}":');

      if (entry.value is String) {
        buffer.write('"${entry.value}"');
      } else {
        buffer.write(entry.value);
      }
    }

    buffer.write('}');
    return buffer.toString();
  }

  /// Generate a deep link URL for sharing
  static Uri generateShareLink({
    required String type,
    required String id,
    Map<String, String>? params,
  }) {
    return Uri(
      scheme: 'https',
      host: 'app.flaire.io',
      pathSegments: [type, id],
      queryParameters: params,
    );
  }

  /// Generate a custom scheme deep link
  static Uri generateCustomLink({
    required String type,
    required String id,
    Map<String, String>? params,
  }) {
    return Uri(
      scheme: 'flaire',
      host: type,
      pathSegments: id.isNotEmpty ? [id] : [],
      queryParameters: params,
    );
  }

  /// Dispose of resources
  void dispose() {
    _linkSubscription?.cancel();
    _linkSubscription = null;
    _isInitialized = false;
    Logger.info('DeepLinkService disposed');
  }
}

/// Extension methods for generating share URLs
extension DeepLinkExtensions on String {
  /// Generate a battle invite link
  Uri toBattleInviteLink() => DeepLinkService.generateShareLink(
        type: DeepLinkRoutes.battle,
        id: this,
      );

  /// Generate a course share link
  Uri toCourseShareLink() => DeepLinkService.generateShareLink(
        type: DeepLinkRoutes.course,
        id: this,
      );

  /// Generate an exam link
  Uri toExamLink() => DeepLinkService.generateShareLink(
        type: DeepLinkRoutes.exam,
        id: this,
      );

  /// Generate an achievement share link
  Uri toAchievementLink() => DeepLinkService.generateShareLink(
        type: DeepLinkRoutes.achievement,
        id: this,
      );

  /// Generate a flashcard session link
  Uri toFlashcardLink({String? subject, String? topic}) =>
      DeepLinkService.generateShareLink(
        type: DeepLinkRoutes.flashcard,
        id: this,
        params: {
          if (subject != null) 'subject': subject,
          if (topic != null) 'topic': topic,
        },
      );
}
