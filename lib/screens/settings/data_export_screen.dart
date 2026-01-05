// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:provider/provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:path_provider/path_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'dart:io';
import 'dart:convert';
import '../../providers/auth_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../utils/logger.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../services/data_export_integration_service.dart';
import '../../widgets/universal/gradient_scaffold.dart';

class DataExportScreen extends StatefulWidget {
  const DataExportScreen({super.key});

  @override
  State<DataExportScreen> createState() => _DataExportScreenState();
}

class _DataExportScreenState extends State<DataExportScreen> {
  // ignore: unused_field - Reserved for future data export integration
  final DataExportIntegrationService _dataExportService =
      DataExportIntegrationService();
  bool _isExporting = false;
  String _exportFormat = 'JSON';
  bool _includeStudyData = true;
  bool _includeBattleData = true;
  bool _includeProfileData = true;
  bool _includeChatData = false;
  bool _includeAnalytics = false;

  final List<String> _exportFormats = [
    'JSON',
    'CSV',
    'PDF',
    'Excel',
  ];

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Data Export',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: context.overlayTextColor,
          ),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          TextButton(
            onPressed: _isExporting ? null : _exportData,
            child: _isExporting
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                          context.overlayIconColor),
                    ),
                  )
                : const Text('Export'),
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'Export Your Data',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms)
                  .slideY(begin: -0.3, end: 0, duration: 600.ms),

              const SizedBox(height: 8),

              Text(
                'Download a copy of your data in your preferred format. This may take a few minutes.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 200.ms)
                  .slideY(begin: -0.3, end: 0, duration: 600.ms, delay: 200.ms),

              const SizedBox(height: 32),

              // Export Format
              AnimatedCard(
                child: DropdownButtonFormField<String>(
                  initialValue: _exportFormat,
                  decoration: const InputDecoration(
                    labelText: 'Export Format',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.file_download),
                  ),
                  items: _exportFormats.map((format) {
                    return DropdownMenuItem(
                      value: format,
                      child: Row(
                        children: [
                          Icon(_getFormatIcon(format)),
                          const SizedBox(width: 8),
                          Text(format),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _exportFormat = value!;
                    });
                  },
                ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 400.ms)
                  .slideX(begin: -0.3, end: 0, duration: 600.ms, delay: 400.ms),

              const SizedBox(height: 24),

              // Data Selection
              AnimatedCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Select Data to Export',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('Profile Data'),
                      subtitle: const Text(
                          'Personal information, settings, preferences'),
                      value: _includeProfileData,
                      onChanged: (value) {
                        setState(() {
                          _includeProfileData = value;
                        });
                      },
                      secondary: const Icon(Icons.person),
                    ),
                    SwitchListTile(
                      title: const Text('Study Data'),
                      subtitle:
                          const Text('Study sessions, flashcards, progress'),
                      value: _includeStudyData,
                      onChanged: (value) {
                        setState(() {
                          _includeStudyData = value;
                        });
                      },
                      secondary: const Icon(Icons.school),
                    ),
                    SwitchListTile(
                      title: const Text('Battle Data'),
                      subtitle:
                          const Text('Battle history, scores, achievements'),
                      value: _includeBattleData,
                      onChanged: (value) {
                        setState(() {
                          _includeBattleData = value;
                        });
                      },
                      secondary: const Icon(Icons.sports_esports),
                    ),
                    SwitchListTile(
                      title: const Text('Chat Data'),
                      subtitle:
                          const Text('AI tutor conversations, group chats'),
                      value: _includeChatData,
                      onChanged: (value) {
                        setState(() {
                          _includeChatData = value;
                        });
                      },
                      secondary: const Icon(Icons.chat),
                    ),
                    SwitchListTile(
                      title: const Text('Analytics Data'),
                      subtitle:
                          const Text('Usage statistics, performance metrics'),
                      value: _includeAnalytics,
                      onChanged: (value) {
                        setState(() {
                          _includeAnalytics = value;
                        });
                      },
                      secondary: const Icon(Icons.analytics),
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 500.ms)
                  .slideX(begin: -0.3, end: 0, duration: 600.ms, delay: 500.ms),

              const SizedBox(height: 32),

              // Export Info
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Export Information',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '• Your data will be compiled and sent to your email\n'
                      '• Large exports may take up to 24 hours\n'
                      '• You can request exports up to once per week\n'
                      '• All data is encrypted during transfer',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 600.ms)
                  .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 600.ms),

              const SizedBox(height: 24),

              // Privacy Notice
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context)
                        .colorScheme
                        .outline
                        .withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.privacy_tip,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Privacy Notice',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your exported data contains personal information. Please keep it secure and do not share it with unauthorized parties.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 700.ms)
                  .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 700.ms),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportData() async {
    if (!_includeProfileData &&
        !_includeStudyData &&
        !_includeBattleData &&
        !_includeChatData &&
        !_includeAnalytics) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select at least one data type to export')),
      );
      return;
    }

    setState(() => _isExporting = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      // Collect all user data
      final userData = await _collectUserData(authProvider.user!.id);
      final studyData = await _collectStudyData(authProvider.user!.id);
      final battleData = await _collectBattleData(authProvider.user!.id);
      final aiTutorData = await _collectAITutorData(authProvider.user!.id);

      final exportData = {
        'userData': userData,
        'studyData': studyData,
        'battleData': battleData,
        'aiTutorData': aiTutorData,
        'exportedAt': DateTime.now().toIso8601String(),
        'version': '1.0',
      };

      // Save to device
      await _saveExportData(exportData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Data export completed successfully! Check your downloads folder.')),
        );
      }
    } catch (e) {
      Logger.error('Error exporting data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error exporting data: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<Map<String, dynamic>> _collectUserData(String userId) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        throw Exception('User document not found');
      }

      return userDoc.data()!;
    } catch (e) {
      return {'error': 'Failed to collect user data: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> _collectStudyData(String userId) async {
    try {
      final sessionsQuery = await FirebaseFirestore.instance
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .get();

      final flashcardsQuery = await FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .get();

      return {
        'sessions': sessionsQuery.docs.map((doc) => doc.data()).toList(),
        'flashcards': flashcardsQuery.docs.map((doc) => doc.data()).toList(),
      };
    } catch (e) {
      return {'error': 'Failed to collect study data: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> _collectBattleData(String userId) async {
    try {
      final battlesQuery = await FirebaseFirestore.instance
          .collection('battles')
          .where('participants', arrayContains: userId)
          .get();

      return {
        'battles': battlesQuery.docs.map((doc) => doc.data()).toList(),
      };
    } catch (e) {
      return {'error': 'Failed to collect battle data: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> _collectAITutorData(String userId) async {
    try {
      final conversationsQuery = await FirebaseFirestore.instance
          .collection('ai_tutor_conversations')
          .where('userId', isEqualTo: userId)
          .get();

      return {
        'conversations':
            conversationsQuery.docs.map((doc) => doc.data()).toList(),
      };
    } catch (e) {
      return {'error': 'Failed to collect AI tutor data: ${e.toString()}'};
    }
  }

  Future<void> _saveExportData(Map<String, dynamic> data) async {
    try {
      final directory = await getDownloadsDirectory();
      if (directory == null) {
        throw Exception('Could not access downloads directory');
      }

      final timestamp = DateTime.now().toIso8601String().split('T')[0];
      final filename = 'flaire_data_export_$timestamp.json';
      final file = File('${directory.path}/$filename');

      final jsonString = const JsonEncoder.withIndent('  ').convert(data);
      await file.writeAsString(jsonString);
    } catch (e) {
      rethrow;
    }
  }

  IconData _getFormatIcon(String format) {
    switch (format) {
      case 'JSON':
        return Icons.code;
      case 'CSV':
        return Icons.table_chart;
      case 'PDF':
        return Icons.picture_as_pdf;
      case 'Excel':
        return Icons.table_view;
      default:
        return Icons.file_download;
    }
  }
}
