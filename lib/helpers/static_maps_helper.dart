import '../config/environment_config.dart';
import '../utils/logger.dart';

/// Helper service for Google Maps static images
/// Replaces expensive dynamic maps with cheaper static images
/// Expected savings: $50/month
class StaticMapsHelper {
  static final StaticMapsHelper _instance = StaticMapsHelper._internal();
  factory StaticMapsHelper() => _instance;
  StaticMapsHelper._internal();

  static const String _baseUrl =
      'https://maps.googleapis.com/maps/api/staticmap';

  // Statistics
  int _staticMapsGenerated = 0;

  /// Generate static map URL
  ///
  /// Parameters:
  /// - [latitude]: Latitude coordinate
  /// - [longitude]: Longitude coordinate
  /// - [zoom]: Zoom level (1-20), default 15
  /// - [width]: Image width in pixels, default 600
  /// - [height]: Image height in pixels, default 400
  /// - [markers]: List of marker coordinates
  /// - [mapType]: Type of map (roadmap, satellite, terrain, hybrid)
  String generateStaticMapUrl({
    required double latitude,
    required double longitude,
    int zoom = 15,
    int width = 600,
    int height = 400,
    List<MapMarker>? markers,
    String mapType = 'roadmap',
    String markerColor = 'red',
    String markerSize = 'mid',
  }) {
    final apiKey = EnvironmentConfig.googleMapsApiKey;

    if (apiKey.isEmpty) {
      Logger.error('Google Maps API key not configured');
      return '';
    }

    // Build URL
    final params = <String, String>{
      'center': '$latitude,$longitude',
      'zoom': zoom.toString(),
      'size': '${width}x$height',
      'maptype': mapType,
      'key': apiKey,
      'scale': '2', // High resolution
    };

    // Add markers
    if (markers != null && markers.isNotEmpty) {
      final markerStrings = markers
          .map((m) =>
              'color:${m.color}|size:${m.size}|${m.latitude},${m.longitude}')
          .join('&markers=');
      params['markers'] = markerStrings;
    } else {
      // Default marker at center
      params['markers'] =
          'color:$markerColor|size:$markerSize|$latitude,$longitude';
    }

    // Build URL
    final uri = Uri.parse(_baseUrl).replace(queryParameters: params);

    _staticMapsGenerated++;
    Logger.info('Generated static map URL: ${uri.toString()}');

    return uri.toString();
  }

  /// Generate thumbnail static map (smaller, cheaper)
  String generateThumbnailMapUrl({
    required double latitude,
    required double longitude,
    int zoom = 13,
  }) {
    return generateStaticMapUrl(
      latitude: latitude,
      longitude: longitude,
      zoom: zoom,
      width: 300,
      height: 200,
      markerSize: 'small',
    );
  }

  /// Generate route map with path
  String generateRouteMapUrl({
    required List<LatLng> path,
    int zoom = 15,
    int width = 600,
    int height = 400,
    String pathColor = 'blue',
    int pathWeight = 5,
  }) {
    final apiKey = EnvironmentConfig.googleMapsApiKey;

    if (apiKey.isEmpty) {
      Logger.error('Google Maps API key not configured');
      return '';
    }

    // Build path string
    final pathString =
        path.map((point) => '${point.latitude},${point.longitude}').join('|');

    final params = <String, String>{
      'size': '${width}x$height',
      'path': 'color:$pathColor|weight:$pathWeight|$pathString',
      'key': apiKey,
      'scale': '2',
    };

    final uri = Uri.parse(_baseUrl).replace(queryParameters: params);

    _staticMapsGenerated++;
    return uri.toString();
  }

  /// Get optimization statistics
  Map<String, dynamic> getStatistics() {
    return {
      'staticMapsGenerated': _staticMapsGenerated,
      'estimatedSavings': _calculateSavings(),
    };
  }

  /// Calculate estimated savings
  String _calculateSavings() {
    // Google Maps pricing:
    // Dynamic maps: $7 per 1000 loads
    // Static maps: $2 per 1000 loads
    // Savings: $5 per 1000 loads
    const savingsPerThousand = 5.0;
    final savedCost = (_staticMapsGenerated / 1000) * savingsPerThousand;

    return '\$${savedCost.toStringAsFixed(2)}';
  }

  /// Reset statistics
  void resetStatistics() {
    _staticMapsGenerated = 0;
    Logger.info('Reset static maps statistics');
  }
}

/// Map marker model
class MapMarker {
  final double latitude;
  final double longitude;
  final String color;
  final String size;
  final String? label;

  MapMarker({
    required this.latitude,
    required this.longitude,
    this.color = 'red',
    this.size = 'mid',
    this.label,
  });
}

/// Latitude/Longitude coordinate
class LatLng {
  final double latitude;
  final double longitude;

  LatLng(this.latitude, this.longitude);
}
