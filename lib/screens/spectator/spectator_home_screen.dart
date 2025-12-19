import 'package:flutter/material.dart';
import '../battle/live_battle_feed_screen.dart';

/// Spectator Home Screen
/// Entry point for all spectator features - displays the enhanced Live Battle Feed
///
/// Features:
/// - Real-time battle discovery (public battles only)
/// - Friend battle filtering
/// - Featured battles showcase
/// - Trending battles
/// - One-tap spectate mode
/// - Respects private battle privacy settings
class SpectatorHomeScreen extends StatelessWidget {
  const SpectatorHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Redirect to the new enterprise-grade Live Battle Feed Screen
    // This screen provides all spectator functionality including:
    // - Live battle feed with filtering (All, Friends, Featured, Trending)
    // - Real-time spectator counts
    // - One-tap navigation to Spectator View
    // - Pull-to-refresh functionality
    // - Search by participant name
    // - Private battle protection (no spectators allowed)
    return const LiveBattleFeedScreen();
  }
}
