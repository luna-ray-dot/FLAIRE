import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/analytics/marketplace_analytics_service.dart';
import '../../services/analytics/analytics_export_service.dart';
import '../../services/analytics/analytics_insights_service.dart';
import '../../services/social/social_sharing_service.dart';
import '../../services/gamification/gamification_service.dart';

/// Quick test screen to verify all new services are properly initialized
class ServicesTestScreen extends StatelessWidget {
  const ServicesTestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Services Integration Test'),
        backgroundColor: Colors.green,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, size: 80, color: Colors.green),
              const SizedBox(height: 24),
              const Text(
                'Testing Service Integration',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => _testServices(context),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
                child: const Text('Test All Services'),
              ),
              const SizedBox(height: 48),
              const Text(
                'This screen verifies that all Phase 7, 8,\nSocial, and Gamification services\nare properly initialized.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _testServices(BuildContext context) {
    try {
      // Test Analytics Services (just accessing them to verify they're available)
      context.read<MarketplaceAnalyticsService>();
      context.read<AnalyticsExportService>();
      context.read<AnalyticsInsightsService>();

      // Test Social & Gamification
      context.read<SocialSharingService>();
      context.read<GamificationService>();

      // Show success
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 12),
              Text('Success!'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'All services initialized successfully:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildServiceStatus('MarketplaceAnalyticsService', true),
              _buildServiceStatus('AnalyticsExportService', true),
              _buildServiceStatus('AnalyticsInsightsService', true),
              _buildServiceStatus('SocialSharingService', true),
              _buildServiceStatus('GamificationService', true),
              const SizedBox(height: 16),
              const Text(
                '✅ All backend services are ready!',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      // Show error
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 12),
              Text('Error'),
            ],
          ),
          content: Text('Failed to initialize services:\n\n$e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildServiceStatus(String name, bool initialized) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            initialized ? Icons.check_circle : Icons.cancel,
            color: initialized ? Colors.green : Colors.red,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
