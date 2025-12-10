import 'package:flutter/material.dart';
import '../services/openai_realtime_audio_service.dart';
import '../theme/app_theme.dart';
import '../config/responsive_typography.dart';

/// Voice persona card widget for selecting AI voice
///
/// Displays a beautiful card with voice emoji, name, and description
/// Shows selection state with gradient border and checkmark
class VoicePersonaCard extends StatelessWidget {
  final VoicePersona persona;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isCompact;

  const VoicePersonaCard({
    super.key,
    required this.persona,
    required this.isSelected,
    required this.onTap,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: isCompact ? 100 : 140,
        margin: EdgeInsets.symmetric(
          horizontal: isCompact ? 6 : 8,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          gradient: isSelected
              ? AppTheme.primaryGradient
              : LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.1),
                    Colors.white.withValues(alpha: 0.05),
                  ],
                ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.white.withValues(alpha: 0.2),
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.4),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Stack(
          children: [
            // Main content
            Padding(
              padding: EdgeInsets.all(isCompact ? 8 : 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Emoji icon
                  AnimatedScale(
                    duration: const Duration(milliseconds: 300),
                    scale: isSelected ? 1.2 : 1.0,
                    child: Text(
                      persona.emoji,
                      style: TextStyle(
                        fontSize: isCompact ? 32 : 40,
                      ),
                    ),
                  ),

                  SizedBox(height: isCompact ? 6 : 8),

                  // Voice name
                  Text(
                    persona.name,
                    style: ResponsiveTypography.body1(context).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: isCompact ? 12 : 14,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  if (!isCompact) ...[
                    const SizedBox(height: 4),

                    // Description
                    Text(
                      persona.description,
                      style: ResponsiveTypography.caption2(context).copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),

            // Selection checkmark
            if (isSelected)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check,
                    color: AppTheme.primaryColor,
                    size: 16,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Voice persona selector widget
///
/// Horizontal scrollable list of voice persona cards
/// Handles voice selection and displays current selection
class VoicePersonaSelector extends StatelessWidget {
  final String selectedVoiceId;
  final Function(String voiceId) onVoiceSelected;
  final bool isCompact;
  final bool showTitle;

  const VoicePersonaSelector({
    super.key,
    required this.selectedVoiceId,
    required this.onVoiceSelected,
    this.isCompact = false,
    this.showTitle = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showTitle) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.record_voice_over,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Choose Your Voice',
                  style: ResponsiveTypography.body1(context).copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primaryColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        color: Colors.white,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'ElevenLabs',
                        style: ResponsiveTypography.caption2(context).copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],

        // Scrollable voice cards
        SizedBox(
          height: isCompact ? 110 : 140,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: OpenAIRealtimeAudioService.voicePersonas.length,
            itemBuilder: (context, index) {
              final persona = OpenAIRealtimeAudioService.voicePersonas[index];
              final isSelected = persona.id == selectedVoiceId;

              return VoicePersonaCard(
                persona: persona,
                isSelected: isSelected,
                onTap: () => onVoiceSelected(persona.id),
                isCompact: isCompact,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Voice persona bottom sheet
///
/// Full-screen bottom sheet for selecting voice persona
/// Shows all available voices with preview capability
class VoicePersonaBottomSheet extends StatefulWidget {
  final String currentVoiceId;
  final Function(String voiceId) onVoiceSelected;

  const VoicePersonaBottomSheet({
    super.key,
    required this.currentVoiceId,
    required this.onVoiceSelected,
  });

  @override
  State<VoicePersonaBottomSheet> createState() =>
      _VoicePersonaBottomSheetState();

  static Future<String?> show(
    BuildContext context, {
    required String currentVoiceId,
  }) async {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => VoicePersonaBottomSheet(
        currentVoiceId: currentVoiceId,
        onVoiceSelected: (voiceId) {
          Navigator.pop(context, voiceId);
        },
      ),
    );
  }
}

class _VoicePersonaBottomSheetState extends State<VoicePersonaBottomSheet> {
  late String _selectedVoiceId;

  @override
  void initState() {
    super.initState();
    _selectedVoiceId = widget.currentVoiceId;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.9),
            AppTheme.accentColor.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.record_voice_over,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Choose AI Voice',
                        style: ResponsiveTypography.title2(context).copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Select your preferred voice persona',
                        style: ResponsiveTypography.caption1(context).copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Voice grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.1,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: OpenAIRealtimeAudioService.voicePersonas.length,
              itemBuilder: (context, index) {
                final persona = OpenAIRealtimeAudioService.voicePersonas[index];
                final isSelected = persona.id == _selectedVoiceId;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedVoiceId = persona.id;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? LinearGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.3),
                                Colors.white.withValues(alpha: 0.2),
                              ],
                            )
                          : LinearGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.1),
                                Colors.white.withValues(alpha: 0.05),
                              ],
                            ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.2),
                        width: isSelected ? 3 : 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Emoji
                        Text(
                          persona.emoji,
                          style: const TextStyle(fontSize: 48),
                        ),

                        const SizedBox(height: 12),

                        // Name
                        Text(
                          persona.name,
                          style: ResponsiveTypography.body1(context).copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        const SizedBox(height: 4),

                        // Description
                        Text(
                          persona.description,
                          style:
                              ResponsiveTypography.caption1(context).copyWith(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),

                        if (isSelected) ...[
                          const SizedBox(height: 8),
                          Icon(
                            Icons.check_circle,
                            color: Colors.white,
                            size: 24,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Apply button
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  widget.onVoiceSelected(_selectedVoiceId);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      'Apply Voice',
                      style: ResponsiveTypography.body1(context).copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
