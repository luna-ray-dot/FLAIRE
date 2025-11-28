import 'package:flutter/material.dart';
import '../../services/advanced_study_tools_service.dart';
import '../../utils/logger.dart';

/// Enterprise Research Settings Tab
///
/// Comprehensive settings for research tools:
/// - Default citation style
/// - Auto-save preferences
/// - Cloud sync options
/// - Export defaults
/// - AI features toggle
/// - Database preferences
class ResearchSettingsTab extends StatefulWidget {
  final String userId;
  final VoidCallback onSettingsChanged;

  const ResearchSettingsTab({
    super.key,
    required this.userId,
    required this.onSettingsChanged,
  });

  @override
  State<ResearchSettingsTab> createState() => _ResearchSettingsTabState();
}

class _ResearchSettingsTabState extends State<ResearchSettingsTab> {
  final AdvancedStudyToolsService _studyToolsService =
      AdvancedStudyToolsService();

  // Citation Settings
  String _defaultCitationStyle = 'APA';
  bool _autoGenerateCitations = true;
  bool _includeDOI = true;
  bool _includeAccessDate = false;

  // Source Settings
  bool _autoImportMetadata = true;
  bool _validateSources = true;
  bool _showReliabilityScores = true;
  String _defaultSourceType = 'Academic';

  // Bibliography Settings
  String _defaultExportFormat = 'Plain Text';
  bool _alphabeticalOrder = true;
  bool _includeAnnotations = false;
  bool _numberedReferences = false;

  // AI Features
  bool _enableAISuggestions = true;
  bool _enableAutoSummarize = true;
  bool _enablePlagiarismCheck = true;
  bool _enableFactCheck = true;

  // Cloud & Sync
  bool _cloudSyncEnabled = true;
  bool _autoSave = true;
  int _autoSaveInterval = 5; // minutes

  // Database Preferences
  Set<String> _enabledDatabases = {
    'Google Scholar',
    'PubMed',
    'arXiv',
  };

  bool _isLoading = true;

  final List<String> _citationStyles = [
    'APA',
    'MLA',
    'Chicago',
    'Harvard',
    'IEEE',
    'Vancouver',
    'AMA',
    'Turabian',
  ];

  final List<String> _sourceTypes = [
    'Academic',
    'Journal',
    'Book',
    'Website',
    'Video',
    'Conference',
    'Thesis',
    'Report',
  ];

  final List<String> _exportFormats = [
    'Plain Text',
    'BibTeX',
    'Word Document',
    'PDF',
    'RIS',
    'EndNote',
  ];

  final Map<String, IconData> _databaseIcons = {
    'Google Scholar': Icons.school,
    'PubMed': Icons.medical_services_outlined,
    'arXiv': Icons.science,
    'Semantic Scholar': Icons.psychology,
    'IEEE Xplore': Icons.computer,
    'CrossRef': Icons.link,
    'JSTOR': Icons.library_books,
    'Web of Science': Icons.public,
  };

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      setState(() => _isLoading = true);
      // Load settings from service
      final settings = _studyToolsService.getResearchSettings();

      // Convert ResearchSettings object to local UI state
      setState(() {
        _defaultCitationStyle = settings.citationStyle;
        _autoGenerateCitations = settings.enableAutoCitation;
        _includeDOI = true; // Extended UI setting
        _includeAccessDate = false; // Extended UI setting
        _autoImportMetadata = settings.enableSourceTracking;
        _validateSources = settings.enableSourceVerification;
        _showReliabilityScores = settings.enableSourceVerification;
        _defaultSourceType = 'Academic'; // Extended UI setting
        _defaultExportFormat = 'Plain Text'; // Extended UI setting
        _alphabeticalOrder = true; // Extended UI setting
        _includeAnnotations = settings.enableNoteTaking;
        _numberedReferences = false; // Extended UI setting
        _enableAISuggestions = settings.enableResearchSuggestions;
        _enableAutoSummarize = settings.enableResearchSuggestions;
        _enablePlagiarismCheck = settings.enablePlagiarismCheck;
        _enableFactCheck = settings.enableSourceVerification;
        _cloudSyncEnabled = settings.autoSave;
        _autoSave = settings.autoSave;
        _autoSaveInterval = 5; // Extended UI setting
      });
    } catch (e) {
      Logger.error('Error loading settings: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveSettings() async {
    try {
      await _studyToolsService.saveResearchSettings({
        'citationStyle': _defaultCitationStyle,
        'autoSave': _autoSave,
        'enableSourceVerification': _validateSources,
        'enablePlagiarismCheck': _enablePlagiarismCheck,
        'enableAutoCitation': _autoGenerateCitations,
        'enableResearchSuggestions': _enableAISuggestions,
        'enableSourceTracking': _autoImportMetadata,
        'enableNoteTaking': _includeAnnotations,
        'enableHighlighting': true,
        'enableBookmarking': true,
      });
      widget.onSettingsChanged();
    } catch (e) {
      Logger.error('Error saving settings: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to save settings: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildCitationSettings(theme, isDark),
        const SizedBox(height: 16),
        _buildSourceSettings(theme, isDark),
        const SizedBox(height: 16),
        _buildBibliographySettings(theme, isDark),
        const SizedBox(height: 16),
        _buildAISettings(theme, isDark),
        const SizedBox(height: 16),
        _buildCloudSyncSettings(theme, isDark),
        const SizedBox(height: 16),
        _buildDatabaseSettings(theme, isDark),
        const SizedBox(height: 24),
        _buildResetButton(theme),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildCitationSettings(ThemeData theme, bool isDark) {
    return _buildSettingsSection(
      theme: theme,
      isDark: isDark,
      icon: Icons.format_quote,
      title: 'Citation Settings',
      children: [
        _buildDropdownSetting(
          label: 'Default Citation Style',
          value: _defaultCitationStyle,
          items: _citationStyles,
          onChanged: (value) {
            setState(() => _defaultCitationStyle = value);
            _saveSettings();
          },
          isDark: isDark,
        ),
        _buildSwitchSetting(
          title: 'Auto-generate Citations',
          subtitle: 'Automatically create citations from sources',
          value: _autoGenerateCitations,
          onChanged: (value) {
            setState(() => _autoGenerateCitations = value);
            _saveSettings();
          },
        ),
        _buildSwitchSetting(
          title: 'Include DOI',
          subtitle: 'Add DOI to citations when available',
          value: _includeDOI,
          onChanged: (value) {
            setState(() => _includeDOI = value);
            _saveSettings();
          },
        ),
        _buildSwitchSetting(
          title: 'Include Access Date',
          subtitle: 'Add access date for online sources',
          value: _includeAccessDate,
          onChanged: (value) {
            setState(() => _includeAccessDate = value);
            _saveSettings();
          },
        ),
      ],
    );
  }

  Widget _buildSourceSettings(ThemeData theme, bool isDark) {
    return _buildSettingsSection(
      theme: theme,
      isDark: isDark,
      icon: Icons.source,
      title: 'Source Settings',
      children: [
        _buildDropdownSetting(
          label: 'Default Source Type',
          value: _defaultSourceType,
          items: _sourceTypes,
          onChanged: (value) {
            setState(() => _defaultSourceType = value);
            _saveSettings();
          },
          isDark: isDark,
        ),
        _buildSwitchSetting(
          title: 'Auto-import Metadata',
          subtitle: 'Extract metadata from URLs and DOIs',
          value: _autoImportMetadata,
          onChanged: (value) {
            setState(() => _autoImportMetadata = value);
            _saveSettings();
          },
        ),
        _buildSwitchSetting(
          title: 'Validate Sources',
          subtitle: 'Check source accessibility and validity',
          value: _validateSources,
          onChanged: (value) {
            setState(() => _validateSources = value);
            _saveSettings();
          },
        ),
        _buildSwitchSetting(
          title: 'Show Reliability Scores',
          subtitle: 'Display source reliability indicators',
          value: _showReliabilityScores,
          onChanged: (value) {
            setState(() => _showReliabilityScores = value);
            _saveSettings();
          },
        ),
      ],
    );
  }

  Widget _buildBibliographySettings(ThemeData theme, bool isDark) {
    return _buildSettingsSection(
      theme: theme,
      isDark: isDark,
      icon: Icons.library_books,
      title: 'Bibliography Settings',
      children: [
        _buildDropdownSetting(
          label: 'Default Export Format',
          value: _defaultExportFormat,
          items: _exportFormats,
          onChanged: (value) {
            setState(() => _defaultExportFormat = value);
            _saveSettings();
          },
          isDark: isDark,
        ),
        _buildSwitchSetting(
          title: 'Alphabetical Order',
          subtitle: 'Sort entries alphabetically by author',
          value: _alphabeticalOrder,
          onChanged: (value) {
            setState(() => _alphabeticalOrder = value);
            _saveSettings();
          },
        ),
        _buildSwitchSetting(
          title: 'Numbered References',
          subtitle: 'Add numbers to bibliography entries',
          value: _numberedReferences,
          onChanged: (value) {
            setState(() => _numberedReferences = value);
            _saveSettings();
          },
        ),
        _buildSwitchSetting(
          title: 'Include Annotations',
          subtitle: 'Add notes to bibliography entries',
          value: _includeAnnotations,
          onChanged: (value) {
            setState(() => _includeAnnotations = value);
            _saveSettings();
          },
        ),
      ],
    );
  }

  Widget _buildAISettings(ThemeData theme, bool isDark) {
    return _buildSettingsSection(
      theme: theme,
      isDark: isDark,
      icon: Icons.auto_awesome,
      title: 'AI Features',
      children: [
        _buildSwitchSetting(
          title: 'AI Research Suggestions',
          subtitle: 'Get personalized paper recommendations',
          value: _enableAISuggestions,
          onChanged: (value) {
            setState(() => _enableAISuggestions = value);
            _saveSettings();
          },
        ),
        _buildSwitchSetting(
          title: 'Auto-summarize Papers',
          subtitle: 'Generate summaries for imported papers',
          value: _enableAutoSummarize,
          onChanged: (value) {
            setState(() => _enableAutoSummarize = value);
            _saveSettings();
          },
        ),
        _buildSwitchSetting(
          title: 'Plagiarism Detection',
          subtitle: 'Check content for originality',
          value: _enablePlagiarismCheck,
          onChanged: (value) {
            setState(() => _enablePlagiarismCheck = value);
            _saveSettings();
          },
        ),
        _buildSwitchSetting(
          title: 'Fact Checking',
          subtitle: 'Verify claims against sources',
          value: _enableFactCheck,
          onChanged: (value) {
            setState(() => _enableFactCheck = value);
            _saveSettings();
          },
        ),
      ],
    );
  }

  Widget _buildCloudSyncSettings(ThemeData theme, bool isDark) {
    return _buildSettingsSection(
      theme: theme,
      isDark: isDark,
      icon: Icons.cloud_sync,
      title: 'Cloud & Sync',
      children: [
        _buildSwitchSetting(
          title: 'Cloud Sync',
          subtitle: 'Sync research data across devices',
          value: _cloudSyncEnabled,
          onChanged: (value) {
            setState(() => _cloudSyncEnabled = value);
            _saveSettings();
          },
        ),
        _buildSwitchSetting(
          title: 'Auto-save',
          subtitle: 'Automatically save changes',
          value: _autoSave,
          onChanged: (value) {
            setState(() => _autoSave = value);
            _saveSettings();
          },
        ),
        if (_autoSave) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Auto-save Interval: $_autoSaveInterval minutes',
                  style: theme.textTheme.bodyMedium,
                ),
                Slider(
                  value: _autoSaveInterval.toDouble(),
                  min: 1,
                  max: 30,
                  divisions: 29,
                  label: '$_autoSaveInterval min',
                  activeColor: const Color(0xFF6366F1),
                  onChanged: (value) {
                    setState(() => _autoSaveInterval = value.round());
                  },
                  onChangeEnd: (value) => _saveSettings(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDatabaseSettings(ThemeData theme, bool isDark) {
    return _buildSettingsSection(
      theme: theme,
      isDark: isDark,
      icon: Icons.storage,
      title: 'Academic Databases',
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Select which databases to search:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
        ),
        ..._databaseIcons.entries.map((entry) {
          final name = entry.key;
          final icon = entry.value;
          final isEnabled = _enabledDatabases.contains(name);

          return CheckboxListTile(
            secondary: Icon(icon,
                color: isEnabled ? const Color(0xFF6366F1) : Colors.grey),
            title: Text(name),
            value: isEnabled,
            onChanged: (value) {
              setState(() {
                if (value == true) {
                  _enabledDatabases.add(name);
                } else {
                  _enabledDatabases.remove(name);
                }
              });
              _saveSettings();
            },
            activeColor: const Color(0xFF6366F1),
          );
        }),
      ],
    );
  }

  Widget _buildSettingsSection({
    required ThemeData theme,
    required bool isDark,
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: const Color(0xFF6366F1)),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Divider(
            color: isDark ? Colors.white10 : Colors.grey.shade200,
            height: 1,
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSwitchSetting({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey.shade600,
        ),
      ),
      value: value,
      onChanged: onChanged,
      activeTrackColor: const Color(0xFF6366F1),
    );
  }

  Widget _buildDropdownSetting({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                items: items.map((item) {
                  return DropdownMenuItem(value: item, child: Text(item));
                }).toList(),
                onChanged: (newValue) {
                  if (newValue != null) onChanged(newValue);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResetButton(ThemeData theme) {
    return Center(
      child: OutlinedButton.icon(
        onPressed: _resetToDefaults,
        icon: const Icon(Icons.restore, color: Colors.orange),
        label: const Text(
          'Reset to Defaults',
          style: TextStyle(color: Colors.orange),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.orange),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
    );
  }

  Future<void> _resetToDefaults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Settings'),
        content: const Text(
            'Are you sure you want to reset all research settings to their defaults?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.orange),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _defaultCitationStyle = 'APA';
        _autoGenerateCitations = true;
        _includeDOI = true;
        _includeAccessDate = false;
        _autoImportMetadata = true;
        _validateSources = true;
        _showReliabilityScores = true;
        _defaultSourceType = 'Academic';
        _defaultExportFormat = 'Plain Text';
        _alphabeticalOrder = true;
        _includeAnnotations = false;
        _numberedReferences = false;
        _enableAISuggestions = true;
        _enableAutoSummarize = true;
        _enablePlagiarismCheck = true;
        _enableFactCheck = true;
        _cloudSyncEnabled = true;
        _autoSave = true;
        _autoSaveInterval = 5;
        _enabledDatabases = {
          'Google Scholar',
          'PubMed',
          'arXiv',
        };
      });
      _saveSettings();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings reset to defaults'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }
}
