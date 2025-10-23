import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as path;

class BackupResult {

  BackupResult({
    required this.success,
    this.error,
    required this.size,
    required this.filePath,
  });
  final bool success;
  final String? error;
  final String size;
  final String filePath;
}

class BackupService {
  static const String _backupFolderName = 'flaire_backups';
  
  /// Create a backup of the app data
  Future<BackupResult> createBackup({
    required bool includeDocuments,
    required bool includeChatHistory,
    required bool includeSettings,
    required bool includeProgress,
  }) async {
    try {
      // Get backup directory
      final backupDir = await _getBackupDirectory();
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      // Create backup filename with timestamp
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final backupFileName = 'flaire_backup_$timestamp.zip';
      final backupFile = File(path.join(backupDir.path, backupFileName));

      // Create archive
      final archive = Archive();

      // Add documents if requested
      if (includeDocuments) {
        await _addDocumentsToArchive(archive);
      }

      // Add chat history if requested
      if (includeChatHistory) {
        await _addChatHistoryToArchive(archive);
      }

      // Add settings if requested
      if (includeSettings) {
        await _addSettingsToArchive(archive);
      }

      // Add progress data if requested
      if (includeProgress) {
        await _addProgressToArchive(archive);
      }

      // Add backup metadata
      await _addMetadataToArchive(archive, {
        'timestamp': timestamp,
        'version': '1.0.0',
        'includes': {
          'documents': includeDocuments,
          'chatHistory': includeChatHistory,
          'settings': includeSettings,
          'progress': includeProgress,
        },
      });

      // Compress and save archive
      final zipData = ZipEncoder().encode(archive);
      if (zipData == null) {
        return BackupResult(
          success: false,
          error: 'Failed to create backup archive',
          size: '0 MB',
          filePath: '',
        );
      }

      await backupFile.writeAsBytes(zipData);

      // Get file size
      final fileSize = await backupFile.length();
      final sizeString = _formatFileSize(fileSize);

      // Save backup info to preferences
      await _saveBackupInfo(backupFileName, timestamp, sizeString);

      // Clean up old backups
      await _cleanupOldBackups();

      return BackupResult(
        success: true,
        size: sizeString,
        filePath: backupFile.path,
      );
    } catch (e) {
      return BackupResult(
        success: false,
        error: e.toString(),
        size: '0 MB',
        filePath: '',
      );
    }
  }

  /// Restore data from a backup file
  Future<BackupResult> restoreBackup(String backupFilePath) async {
    try {
      final backupFile = File(backupFilePath);
      if (!await backupFile.exists()) {
        return BackupResult(
          success: false,
          error: 'Backup file not found',
          size: '0 MB',
          filePath: '',
        );
      }

      // Read and decompress backup file
      final zipData = await backupFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(zipData);

      // Extract and restore data
      await _extractDocumentsFromArchive(archive);
      await _extractChatHistoryFromArchive(archive);
      await _extractSettingsFromArchive(archive);
      await _extractProgressFromArchive(archive);

      return BackupResult(
        success: true,
        size: _formatFileSize(await backupFile.length()),
        filePath: backupFilePath,
      );
    } catch (e) {
      return BackupResult(
        success: false,
        error: e.toString(),
        size: '0 MB',
        filePath: '',
      );
    }
  }

  /// Get list of available backups
  Future<List<Map<String, dynamic>>> getBackupList() async {
    try {
      final backupDir = await _getBackupDirectory();
      if (!await backupDir.exists()) {
        return [];
      }

      final files = await backupDir.list().toList();
      final backups = <Map<String, dynamic>>[];

      for (final file in files) {
        if (file is File && file.path.endsWith('.zip')) {
          final stat = await file.stat();
          final fileName = path.basename(file.path);
          
          // Try to get backup info from preferences
          final backupInfo = await _getBackupInfo(fileName);
          
          backups.add({
            'fileName': fileName,
            'filePath': file.path,
            'size': _formatFileSize(stat.size),
            'created': DateTime.fromMillisecondsSinceEpoch(stat.modified.millisecondsSinceEpoch),
            'timestamp': backupInfo['timestamp'] ?? stat.modified.millisecondsSinceEpoch,
            'includes': backupInfo['includes'] ?? {},
          });
        }
      }

      // Sort by creation date (newest first)
      backups.sort((a, b) => (b['created'] as DateTime).compareTo(a['created'] as DateTime));

      return backups;
    } catch (e) {
      return [];
    }
  }

  /// Delete a backup file
  Future<bool> deleteBackup(String backupFilePath) async {
    try {
      final backupFile = File(backupFilePath);
      if (await backupFile.exists()) {
        await backupFile.delete();
        
        // Remove backup info from preferences
        final fileName = path.basename(backupFilePath);
        await _removeBackupInfo(fileName);
        
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get backup directory
  Future<Directory> _getBackupDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    return Directory(path.join(appDir.path, _backupFolderName));
  }

  /// Add documents to archive
  Future<void> _addDocumentsToArchive(Archive archive) async {
    try {
      final documentsDir = await getApplicationDocumentsDirectory();
      final documentsPath = path.join(documentsDir.path, 'documents');
      final documentsDirFile = Directory(documentsPath);
      
      if (await documentsDirFile.exists()) {
        await _addDirectoryToArchive(archive, documentsDirFile, 'documents/');
      }
    } catch (e) {
      // Documents directory might not exist
    }
  }

  /// Add chat history to archive
  Future<void> _addChatHistoryToArchive(Archive archive) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final chatData = <String, dynamic>{};
      
      // Get all chat-related keys
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith('chat_') || key.startsWith('message_')) {
          final value = prefs.get(key);
          if (value != null) {
            chatData[key] = value;
          }
        }
      }
      
      if (chatData.isNotEmpty) {
        final chatJson = jsonEncode(chatData);
        archive.addFile(ArchiveFile('chat_history.json', chatJson.length, chatJson.codeUnits));
      }
    } catch (e) {
      // Chat history might not exist
    }
  }

  /// Add settings to archive
  Future<void> _addSettingsToArchive(Archive archive) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsData = <String, dynamic>{};
      
      // Get all settings-related keys
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith('setting_') || 
            key.startsWith('theme_') || 
            key.startsWith('preference_') ||
            key == 'user_preferences') {
          final value = prefs.get(key);
          if (value != null) {
            settingsData[key] = value;
          }
        }
      }
      
      if (settingsData.isNotEmpty) {
        final settingsJson = jsonEncode(settingsData);
        archive.addFile(ArchiveFile('settings.json', settingsJson.length, settingsJson.codeUnits));
      }
    } catch (e) {
      // Settings might not exist
    }
  }

  /// Add progress data to archive
  Future<void> _addProgressToArchive(Archive archive) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final progressData = <String, dynamic>{};
      
      // Get all progress-related keys
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith('progress_') || 
            key.startsWith('achievement_') || 
            key.startsWith('xp_') ||
            key.startsWith('level_') ||
            key.startsWith('streak_')) {
          final value = prefs.get(key);
          if (value != null) {
            progressData[key] = value;
          }
        }
      }
      
      if (progressData.isNotEmpty) {
        final progressJson = jsonEncode(progressData);
        archive.addFile(ArchiveFile('progress.json', progressJson.length, progressJson.codeUnits));
      }
    } catch (e) {
      // Progress data might not exist
    }
  }

  /// Add metadata to archive
  Future<void> _addMetadataToArchive(Archive archive, Map<String, dynamic> metadata) async {
    final metadataJson = jsonEncode(metadata);
    archive.addFile(ArchiveFile('backup_metadata.json', metadataJson.length, metadataJson.codeUnits));
  }

  /// Add directory to archive recursively
  Future<void> _addDirectoryToArchive(Archive archive, Directory dir, String archivePath) async {
    final files = await dir.list().toList();
    
    for (final file in files) {
      if (file is File) {
        final relativePath = path.join(archivePath, path.basename(file.path));
        final fileData = await file.readAsBytes();
        archive.addFile(ArchiveFile(relativePath, fileData.length, fileData));
      } else if (file is Directory) {
        final relativePath = path.join(archivePath, path.basename(file.path), '');
        await _addDirectoryToArchive(archive, file, relativePath);
      }
    }
  }

  /// Extract documents from archive
  Future<void> _extractDocumentsFromArchive(Archive archive) async {
    try {
      final documentsDir = await getApplicationDocumentsDirectory();
      final documentsPath = path.join(documentsDir.path, 'documents');
      final documentsDirFile = Directory(documentsPath);
      
      if (!await documentsDirFile.exists()) {
        await documentsDirFile.create(recursive: true);
      }
      
      for (final file in archive.files) {
        if (file.name.startsWith('documents/') && file.name != 'documents/') {
          final relativePath = file.name.substring('documents/'.length);
          final targetFile = File(path.join(documentsPath, relativePath));
          
          // Create parent directories if they don't exist
          await targetFile.parent.create(recursive: true);
          
          // Write file data
          await targetFile.writeAsBytes(file.content as List<int>);
        }
      }
    } catch (e) {
      // Documents extraction might fail
    }
  }

  /// Extract chat history from archive
  Future<void> _extractChatHistoryFromArchive(Archive archive) async {
    try {
      final chatFile = archive.files.firstWhere(
        (file) => file.name == 'chat_history.json',
        orElse: () => throw Exception('Chat history not found'),
      );
      
      final chatData = jsonDecode(String.fromCharCodes(chatFile.content as List<int>));
      final prefs = await SharedPreferences.getInstance();
      
      for (final entry in chatData.entries) {
        final key = entry.key as String;
        final value = entry.value;
        
        if (value is String) {
          await prefs.setString(key, value);
        } else if (value is int) {
          await prefs.setInt(key, value);
        } else if (value is bool) {
          await prefs.setBool(key, value);
        } else if (value is double) {
          await prefs.setDouble(key, value);
        }
      }
    } catch (e) {
      // Chat history extraction might fail
    }
  }

  /// Extract settings from archive
  Future<void> _extractSettingsFromArchive(Archive archive) async {
    try {
      final settingsFile = archive.files.firstWhere(
        (file) => file.name == 'settings.json',
        orElse: () => throw Exception('Settings not found'),
      );
      
      final settingsData = jsonDecode(String.fromCharCodes(settingsFile.content as List<int>));
      final prefs = await SharedPreferences.getInstance();
      
      for (final entry in settingsData.entries) {
        final key = entry.key as String;
        final value = entry.value;
        
        if (value is String) {
          await prefs.setString(key, value);
        } else if (value is int) {
          await prefs.setInt(key, value);
        } else if (value is bool) {
          await prefs.setBool(key, value);
        } else if (value is double) {
          await prefs.setDouble(key, value);
        }
      }
    } catch (e) {
      // Settings extraction might fail
    }
  }

  /// Extract progress data from archive
  Future<void> _extractProgressFromArchive(Archive archive) async {
    try {
      final progressFile = archive.files.firstWhere(
        (file) => file.name == 'progress.json',
        orElse: () => throw Exception('Progress data not found'),
      );
      
      final progressData = jsonDecode(String.fromCharCodes(progressFile.content as List<int>));
      final prefs = await SharedPreferences.getInstance();
      
      for (final entry in progressData.entries) {
        final key = entry.key as String;
        final value = entry.value;
        
        if (value is String) {
          await prefs.setString(key, value);
        } else if (value is int) {
          await prefs.setInt(key, value);
        } else if (value is bool) {
          await prefs.setBool(key, value);
        } else if (value is double) {
          await prefs.setDouble(key, value);
        }
      }
    } catch (e) {
      // Progress data extraction might fail
    }
  }

  /// Save backup info to preferences
  Future<void> _saveBackupInfo(String fileName, int timestamp, String size) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final backupKey = 'backup_info_$fileName';
      final backupInfo = {
        'timestamp': timestamp,
        'size': size,
        'created': DateTime.now().millisecondsSinceEpoch,
      };
      await prefs.setString(backupKey, jsonEncode(backupInfo));
      
      // Update last backup info
      await prefs.setInt('last_backup_timestamp', timestamp);
      await prefs.setString('last_backup_size', size);
    } catch (e) {
      // Backup info saving might fail
    }
  }

  /// Get backup info from preferences
  Future<Map<String, dynamic>> _getBackupInfo(String fileName) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final backupKey = 'backup_info_$fileName';
      final backupInfoString = prefs.getString(backupKey);
      
      if (backupInfoString != null) {
        return jsonDecode(backupInfoString);
      }
    } catch (e) {
      // Backup info retrieval might fail
    }
    
    return {};
  }

  /// Remove backup info from preferences
  Future<void> _removeBackupInfo(String fileName) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final backupKey = 'backup_info_$fileName';
      await prefs.remove(backupKey);
    } catch (e) {
      // Backup info removal might fail
    }
  }

  /// Clean up old backups based on max backup setting
  Future<void> _cleanupOldBackups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final maxBackups = prefs.getInt('max_backups') ?? 7;
      
      final backups = await getBackupList();
      if (backups.length > maxBackups) {
        // Sort by timestamp (oldest first)
        backups.sort((a, b) => (a['timestamp'] as int).compareTo(b['timestamp'] as int));
        
        // Delete oldest backups
        final backupsToDelete = backups.take(backups.length - maxBackups);
        for (final backup in backupsToDelete) {
          await deleteBackup(backup['filePath'] as String);
        }
      }
    } catch (e) {
      // Cleanup might fail
    }
  }

  /// Format file size in human readable format
  String _formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }
}
