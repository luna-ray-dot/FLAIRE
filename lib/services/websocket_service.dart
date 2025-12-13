import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import '../config/environment_config.dart';
import '../models/groups/group_message.dart' as models;
import '../utils/logger.dart';

class WebSocketService {
  factory WebSocketService() => _instance;
  WebSocketService._internal();

  static final WebSocketService _instance = WebSocketService._internal();

  WebSocketChannel? _channel;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  bool _isConnected = false;
  bool _isConnecting = false;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  static const Duration _reconnectDelay = Duration(seconds: 5);
  static const Duration _heartbeatInterval = Duration(seconds: 30);

  // Stream controllers for different message types
  final StreamController<WebSocketMessage> _messageController =
      StreamController<WebSocketMessage>.broadcast();
  final StreamController<ConnectionStatus> _connectionController =
      StreamController<ConnectionStatus>.broadcast();
  final StreamController<BattleUpdate> _battleController =
      StreamController<BattleUpdate>.broadcast();
  final StreamController<models.GroupMessage> _groupMessageController =
      StreamController<models.GroupMessage>.broadcast();
  final StreamController<NotificationUpdate> _notificationController =
      StreamController<NotificationUpdate>.broadcast();

  // Public streams
  Stream<WebSocketMessage> get messageStream => _messageController.stream;
  Stream<ConnectionStatus> get connectionStream => _connectionController.stream;
  Stream<BattleUpdate> get battleStream => _battleController.stream;
  Stream<models.GroupMessage> get groupMessageStream =>
      _groupMessageController.stream;
  Stream<NotificationUpdate> get notificationStream =>
      _notificationController.stream;

  bool get isConnected => _isConnected;
  bool get isConnecting => _isConnecting;

  // Initialize WebSocket service
  Future<void> initialize() async {
    // WebSocket service doesn't need initialization
    Logger.info('WebSocket service initialized');
  }

  // Connect to WebSocket server
  Future<void> connect({String? authToken}) async {
    if (_isConnected || _isConnecting) return;

    _isConnecting = true;
    _connectionController.add(ConnectionStatus.connecting);

    try {
      final uri = Uri.parse(
          '${EnvironmentConfig.websocketUrl}?token=${authToken ?? ''}');
      _channel = WebSocketChannel.connect(uri);

      // Listen to messages
      _channel!.stream.listen(
        _handleMessage,
        onError: _handleError,
        onDone: _handleDisconnection,
      );

      _isConnected = true;
      _isConnecting = false;
      _reconnectAttempts = 0;
      _connectionController.add(ConnectionStatus.connected);

      // Start heartbeat
      _startHeartbeat();

      Logger.info('WebSocket connected successfully');
    } catch (e) {
      _isConnecting = false;
      _connectionController.add(ConnectionStatus.disconnected);
      Logger.error('WebSocket connection failed: $e');
      _scheduleReconnect();
    }
  }

  // Disconnect from WebSocket server
  Future<void> disconnect() async {
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();

    if (_channel != null) {
      await _channel!.sink.close(status.goingAway);
      _channel = null;
    }

    _isConnected = false;
    _isConnecting = false;
    _connectionController.add(ConnectionStatus.disconnected);

    Logger.info('WebSocket disconnected');
  }

  // Send message
  Future<void> sendMessage(WebSocketMessage message) async {
    if (!_isConnected || _channel == null) {
      Logger.warning('Cannot send message: WebSocket not connected');
      return;
    }

    try {
      final jsonMessage = jsonEncode(message.toJson());
      _channel!.sink.add(jsonMessage);
      Logger.debug('Message sent: ${message.type}');
    } catch (e) {
      Logger.error('Failed to send message: $e');
    }
  }

  // Send battle update
  Future<void> sendBattleUpdate(BattleUpdate update) async {
    final message = WebSocketMessage(
      type: 'battle_update',
      data: update.toJson(),
      timestamp: DateTime.now(),
    );
    await sendMessage(message);
  }

  // Send group message
  Future<void> sendGroupMessage(models.GroupMessage message) async {
    final wsMessage = WebSocketMessage(
      type: 'group_message',
      data: message.toFirestore(),
      timestamp: DateTime.now(),
    );
    await sendMessage(wsMessage);
  }

  // Send notification
  Future<void> sendNotification(NotificationUpdate notification) async {
    final message = WebSocketMessage(
      type: 'notification',
      data: notification.toJson(),
      timestamp: DateTime.now(),
    );
    await sendMessage(message);
  }

  // Handle incoming messages
  void _handleMessage(dynamic data) {
    try {
      final json = jsonDecode(data);
      final message = WebSocketMessage.fromJson(json);

      Logger.debug('Message received: ${message.type}');

      // Route message to appropriate stream
      switch (message.type) {
        case 'battle_update':
          final battleUpdate = BattleUpdate.fromJson(message.data);
          _battleController.add(battleUpdate);
          break;
        case 'group_message':
          // Convert WebSocket data to GroupMessage
          final groupMessage = _convertToGroupMessage(message.data);
          _groupMessageController.add(groupMessage);
          break;
        case 'notification':
          final notification = NotificationUpdate.fromJson(message.data);
          _notificationController.add(notification);
          break;
        case 'pong':
          // Heartbeat response
          break;
        default:
          _messageController.add(message);
      }
    } catch (e) {
      Logger.error('Error handling WebSocket message: $e');
    }
  }

  // Handle WebSocket errors
  void _handleError(dynamic error) {
    Logger.error('WebSocket error: $error');
    _isConnected = false;
    _connectionController.add(ConnectionStatus.error);
    _scheduleReconnect();
  }

  // Handle disconnection
  void _handleDisconnection() {
    Logger.info('WebSocket disconnected');
    _isConnected = false;
    _connectionController.add(ConnectionStatus.disconnected);
    _scheduleReconnect();
  }

  // Schedule reconnection
  void _scheduleReconnect() {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      Logger.error('Max reconnection attempts reached');
      _connectionController.add(ConnectionStatus.failed);
      return;
    }

    _reconnectAttempts++;
    _reconnectTimer = Timer(_reconnectDelay, () {
      Logger.info(
          'Attempting to reconnect (attempt $_reconnectAttempts/$_maxReconnectAttempts)');
      connect();
    });
  }

  // Start heartbeat
  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (timer) {
      if (_isConnected) {
        sendMessage(WebSocketMessage(
          type: 'ping',
          data: {},
          timestamp: DateTime.now(),
        ));
      }
    });
  }

  // Convert WebSocket data to GroupMessage
  models.GroupMessage _convertToGroupMessage(Map<String, dynamic> data) {
    // Collect extra fields into metadata to match current GroupMessage API
    final metadata = <String, dynamic>{};
    if (data.containsKey('senderName')) {
      metadata['senderName'] = data['senderName'];
    }
    if (data.containsKey('replyToMessageId')) {
      metadata['replyToMessageId'] = data['replyToMessageId'];
    }
    if (data.containsKey('reactionsByType')) {
      metadata['reactionsByType'] = data['reactionsByType'];
    }
    if (data.containsKey('isPinned')) {
      metadata['isPinned'] = data['isPinned'];
    }

    return models.GroupMessage(
      id: data['id'] ?? '',
      groupId: data['groupId'] ?? '',
      senderId: data['senderId'] ?? '',
      content: data['content'] ?? '',
      type: models.MessageType.values.firstWhere(
        (type) => type.toString().split('.').last == (data['type'] ?? 'text'),
        orElse: () => models.MessageType.text,
      ),
      timestamp:
          DateTime.parse(data['timestamp'] ?? DateTime.now().toIso8601String()),
      metadata: metadata.isEmpty ? null : metadata,
    );
  }

  // Dispose resources
  void dispose() {
    disconnect();
    _messageController.close();
    _connectionController.close();
    _battleController.close();
    _groupMessageController.close();
    _notificationController.close();
  }
}

// WebSocket message model
class WebSocketMessage {
  WebSocketMessage({
    required this.type,
    required this.data,
    required this.timestamp,
  });

  factory WebSocketMessage.fromJson(Map<String, dynamic> json) {
    return WebSocketMessage(
      type: json['type'] ?? '',
      data: Map<String, dynamic>.from(json['data'] ?? {}),
      timestamp:
          DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
    );
  }
  final String type;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'data': data,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

// Battle update model
class BattleUpdate {
  BattleUpdate({
    required this.battleId,
    required this.type,
    required this.data,
    required this.timestamp,
  });

  factory BattleUpdate.fromJson(Map<String, dynamic> json) {
    return BattleUpdate(
      battleId: json['battleId'] ?? '',
      type: json['type'] ?? '',
      data: Map<String, dynamic>.from(json['data'] ?? {}),
      timestamp:
          DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
    );
  }
  final String battleId;
  final String type;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  Map<String, dynamic> toJson() {
    return {
      'battleId': battleId,
      'type': type,
      'data': data,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

// Notification update model
class NotificationUpdate {
  NotificationUpdate({
    required this.notificationId,
    required this.type,
    required this.title,
    required this.body,
    required this.data,
    required this.timestamp,
  });

  factory NotificationUpdate.fromJson(Map<String, dynamic> json) {
    return NotificationUpdate(
      notificationId: json['notificationId'] ?? '',
      type: json['type'] ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      data: Map<String, dynamic>.from(json['data'] ?? {}),
      timestamp:
          DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
    );
  }
  final String notificationId;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  Map<String, dynamic> toJson() {
    return {
      'notificationId': notificationId,
      'type': type,
      'title': title,
      'body': body,
      'data': data,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

// Connection status enum
enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  error,
  failed,
}
