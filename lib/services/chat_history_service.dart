import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/ai_chat_message.dart';
import '../utils/logger.dart';

class ChatHistoryService {
  static final ChatHistoryService _instance = ChatHistoryService._internal();
  factory ChatHistoryService() => _instance;
  ChatHistoryService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'flaire_chat_history.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // Conversations table
        await db.execute('''
          CREATE TABLE conversations (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            message_count INTEGER DEFAULT 0
          )
        ''');

        // Messages table
        await db.execute('''
          CREATE TABLE messages (
            id TEXT PRIMARY KEY,
            conversation_id TEXT NOT NULL,
            content TEXT NOT NULL,
            type TEXT NOT NULL,
            is_user INTEGER NOT NULL,
            timestamp TEXT NOT NULL,
            media_path TEXT,
            thumbnail_url TEXT,
            metadata TEXT,
            FOREIGN KEY (conversation_id) REFERENCES conversations (id) ON DELETE CASCADE
          )
        ''');

        // Create indexes for better performance
        await db.execute('''
          CREATE INDEX idx_messages_conversation 
          ON messages(conversation_id, timestamp)
        ''');
      },
    );
  }

  // ==================== Conversation Management ====================

  Future<String> createConversation({String? title}) async {
    final db = await database;
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().toIso8601String();

    await db.insert('conversations', {
      'id': id,
      'title': title ?? 'New Conversation',
      'created_at': now,
      'updated_at': now,
      'message_count': 0,
    });

    Logger.info('Created conversation: $id');
    return id;
  }

  Future<void> updateConversationTitle(
      String conversationId, String title) async {
    final db = await database;
    await db.update(
      'conversations',
      {
        'title': title,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [conversationId],
    );
  }

  Future<List<Map<String, dynamic>>> getAllConversations() async {
    final db = await database;
    return await db.query(
      'conversations',
      orderBy: 'updated_at DESC',
    );
  }

  Future<void> deleteConversation(String conversationId) async {
    final db = await database;
    await db.delete(
      'conversations',
      where: 'id = ?',
      whereArgs: [conversationId],
    );
    // Messages will be deleted automatically due to CASCADE
    Logger.info('Deleted conversation: $conversationId');
  }

  // ==================== Message Management ====================

  Future<void> saveMessage(String conversationId, AIChatMessage message) async {
    final db = await database;

    await db.insert('messages', {
      'id': message.id,
      'conversation_id': conversationId,
      'content': message.content,
      'type': message.type.toString().split('.').last,
      'is_user': message.isUser ? 1 : 0,
      'timestamp': message.timestamp.toIso8601String(),
      'media_path': message.mediaPath,
      'thumbnail_url': message.thumbnailUrl,
      'metadata': message.metadata?.toString(),
    });

    // Update conversation
    await db.rawUpdate('''
      UPDATE conversations 
      SET message_count = message_count + 1,
          updated_at = ?
      WHERE id = ?
    ''', [DateTime.now().toIso8601String(), conversationId]);
  }

  Future<List<AIChatMessage>> getMessages(String conversationId) async {
    final db = await database;
    final results = await db.query(
      'messages',
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
      orderBy: 'timestamp ASC',
    );

    return results.map((map) {
      return AIChatMessage(
        id: map['id'] as String,
        content: map['content'] as String,
        type: _parseMessageType(map['type'] as String),
        isUser: (map['is_user'] as int) == 1,
        timestamp: DateTime.parse(map['timestamp'] as String),
        mediaPath: map['media_path'] as String?,
        thumbnailUrl: map['thumbnail_url'] as String?,
        metadata: map['metadata'] != null
            ? _parseMetadata(map['metadata'] as String)
            : null,
      );
    }).toList();
  }

  Future<void> deleteMessage(String messageId) async {
    final db = await database;
    await db.delete(
      'messages',
      where: 'id = ?',
      whereArgs: [messageId],
    );
  }

  Future<void> clearAllHistory() async {
    final db = await database;
    await db.delete('conversations');
    await db.delete('messages');
    Logger.info('Cleared all chat history');
  }

  // ==================== Search ====================

  Future<List<Map<String, dynamic>>> searchConversations(String query) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT DISTINCT c.* 
      FROM conversations c
      INNER JOIN messages m ON c.id = m.conversation_id
      WHERE c.title LIKE ? OR m.content LIKE ?
      ORDER BY c.updated_at DESC
    ''', ['%$query%', '%$query%']);
  }

  // ==================== Export ====================

  Future<String> exportConversation(String conversationId) async {
    final db = await database;

    final conversation = await db.query(
      'conversations',
      where: 'id = ?',
      whereArgs: [conversationId],
    );

    if (conversation.isEmpty) return '';

    final messages = await getMessages(conversationId);

    final buffer = StringBuffer();
    buffer.writeln('FLAIRE AI Conversation');
    buffer.writeln('Title: ${conversation.first['title']}');
    buffer.writeln('Date: ${conversation.first['created_at']}');
    buffer.writeln('=' * 50);
    buffer.writeln();

    for (final message in messages) {
      final sender = message.isUser ? 'You' : 'AI';
      final time = _formatTime(message.timestamp);
      buffer.writeln('[$time] $sender:');
      buffer.writeln(message.content);

      if (message.mediaPath != null) {
        buffer.writeln(
            '[${message.type.toString().split('.').last.toUpperCase()}]: ${message.mediaPath}');
      }

      buffer.writeln();
    }

    return buffer.toString();
  }

  // ==================== Helper Methods ====================

  MessageType _parseMessageType(String type) {
    switch (type.toLowerCase()) {
      case 'text':
        return MessageType.text;
      case 'image':
        return MessageType.image;
      case 'video':
        return MessageType.video;
      case 'youtube':
        return MessageType.youtube;
      case 'error':
        return MessageType.error;
      default:
        return MessageType.text;
    }
  }

  Map<String, dynamic>? _parseMetadata(String metadata) {
    try {
      // Wrap raw metadata string in a map for consistent handling
      return {'raw': metadata};
    } catch (e) {
      return null;
    }
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
