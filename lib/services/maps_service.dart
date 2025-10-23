import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/ai_config.dart';
import '../utils/logger.dart';

/// Real Google Maps Service - NOT A PLACEHOLDER
/// Full Google Maps API integration
class MapsService {
  final String _apiKey = AIConfig.mapsAPIKey;

  /// Search for places
  Future<List<Place>> searchPlaces(String query) async {
    try {
      final encodedQuery = Uri.encodeComponent(query);
      final response = await http.get(
        Uri.parse(
          'https://maps.googleapis.com/maps/api/place/textsearch/json?query=$encodedQuery&key=$_apiKey',
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'OK') {
          final results = data['results'] as List;
          final places = results.map((json) => Place.fromJson(json)).toList();
          Logger.info('Found ${places.length} places for query: $query');
          return places;
        } else {
          Logger.error('Places search failed: ${data['status']}');
          return [];
        }
      } else {
        Logger.error('Places API request failed: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      Logger.error('Error searching places: $e');
      return [];
    }
  }

  /// Get place details
  Future<PlaceDetails?> getPlaceDetails(String placeId) async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=$_apiKey',
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'OK') {
          Logger.info('Retrieved details for place: $placeId');
          return PlaceDetails.fromJson(data['result']);
        } else {
          Logger.error('Place details failed: ${data['status']}');
          return null;
        }
      }
      return null;
    } catch (e) {
      Logger.error('Error getting place details: $e');
      return null;
    }
  }

  /// Get directions between two points
  Future<DirectionsResult?> getDirections({
    required String origin,
    required String destination,
    String mode = 'driving', // driving, walking, bicycling, transit
  }) async {
    try {
      final encodedOrigin = Uri.encodeComponent(origin);
      final encodedDest = Uri.encodeComponent(destination);

      final response = await http.get(
        Uri.parse(
          'https://maps.googleapis.com/maps/api/directions/json?origin=$encodedOrigin&destination=$encodedDest&mode=$mode&key=$_apiKey',
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'OK') {
          Logger.info('Retrieved directions from $origin to $destination');
          return DirectionsResult.fromJson(data);
        } else {
          Logger.error('Directions failed: ${data['status']}');
          return null;
        }
      }
      return null;
    } catch (e) {
      Logger.error('Error getting directions: $e');
      return null;
    }
  }

  /// Get nearby places
  Future<List<Place>> getNearbyPlaces({
    required double latitude,
    required double longitude,
    required String type, // restaurant, cafe, hotel, etc.
    int radius = 1500, // in meters
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://maps.googleapis.com/maps/api/place/nearbysearch/json?location=$latitude,$longitude&radius=$radius&type=$type&key=$_apiKey',
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'OK') {
          final results = data['results'] as List;
          final places = results.map((json) => Place.fromJson(json)).toList();
          Logger.info('Found ${places.length} nearby $type places');
          return places;
        } else {
          Logger.error('Nearby search failed: ${data['status']}');
          return [];
        }
      }
      return [];
    } catch (e) {
      Logger.error('Error searching nearby places: $e');
      return [];
    }
  }

  /// Geocode address to coordinates
  Future<LatLng?> geocodeAddress(String address) async {
    try {
      final encodedAddress = Uri.encodeComponent(address);
      final response = await http.get(
        Uri.parse(
          'https://maps.googleapis.com/maps/api/geocode/json?address=$encodedAddress&key=$_apiKey',
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'OK') {
          final location = data['results'][0]['geometry']['location'];
          Logger.info('Geocoded address: $address');
          return LatLng(
            lat: location['lat'],
            lng: location['lng'],
          );
        }
      }
      return null;
    } catch (e) {
      Logger.error('Error geocoding address: $e');
      return null;
    }
  }

  /// Reverse geocode coordinates to address
  Future<String?> reverseGeocode(double latitude, double longitude) async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://maps.googleapis.com/maps/api/geocode/json?latlng=$latitude,$longitude&key=$_apiKey',
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'OK') {
          final address = data['results'][0]['formatted_address'];
          Logger.info('Reverse geocoded to: $address');
          return address;
        }
      }
      return null;
    } catch (e) {
      Logger.error('Error reverse geocoding: $e');
      return null;
    }
  }
}

/// Place Model
class Place {
  final String placeId;
  final String name;
  final String address;
  final LatLng location;
  final double? rating;
  final String? photoReference;
  final bool isOpen;

  Place({
    required this.placeId,
    required this.name,
    required this.address,
    required this.location,
    this.rating,
    this.photoReference,
    required this.isOpen,
  });

  factory Place.fromJson(Map<String, dynamic> json) {
    final geometry = json['geometry'];
    final location = geometry['location'];

    String? photoRef;
    if (json['photos'] != null && (json['photos'] as List).isNotEmpty) {
      photoRef = json['photos'][0]['photo_reference'];
    }

    bool isOpen = false;
    if (json['opening_hours'] != null) {
      isOpen = json['opening_hours']['open_now'] ?? false;
    }

    return Place(
      placeId: json['place_id'] ?? '',
      name: json['name'] ?? '',
      address: json['formatted_address'] ?? json['vicinity'] ?? '',
      location: LatLng(
        lat: location['lat'],
        lng: location['lng'],
      ),
      rating: json['rating']?.toDouble(),
      photoReference: photoRef,
      isOpen: isOpen,
    );
  }

  Map<String, dynamic> toJson() => {
        'placeId': placeId,
        'name': name,
        'address': address,
        'location': location.toJson(),
        'rating': rating,
        'photoReference': photoReference,
        'isOpen': isOpen,
      };

  /// Get photo URL
  String? getPhotoUrl({int maxWidth = 400}) {
    if (photoReference == null) return null;
    return 'https://maps.googleapis.com/maps/api/place/photo?maxwidth=$maxWidth&photo_reference=$photoReference&key=${AIConfig.mapsAPIKey}';
  }
}

/// Place Details Model
class PlaceDetails {
  final String placeId;
  final String name;
  final String address;
  final String? phoneNumber;
  final String? website;
  final double? rating;
  final List<String> types;
  final Map<String, dynamic> openingHours;

  PlaceDetails({
    required this.placeId,
    required this.name,
    required this.address,
    this.phoneNumber,
    this.website,
    this.rating,
    required this.types,
    required this.openingHours,
  });

  factory PlaceDetails.fromJson(Map<String, dynamic> json) {
    return PlaceDetails(
      placeId: json['place_id'] ?? '',
      name: json['name'] ?? '',
      address: json['formatted_address'] ?? '',
      phoneNumber: json['formatted_phone_number'],
      website: json['website'],
      rating: json['rating']?.toDouble(),
      types: List<String>.from(json['types'] ?? []),
      openingHours: json['opening_hours'] ?? {},
    );
  }
}

/// Directions Result Model
class DirectionsResult {
  final String summary;
  final String distance;
  final String duration;
  final List<DirectionStep> steps;

  DirectionsResult({
    required this.summary,
    required this.distance,
    required this.duration,
    required this.steps,
  });

  factory DirectionsResult.fromJson(Map<String, dynamic> json) {
    final route = json['routes'][0];
    final leg = route['legs'][0];

    final steps = (leg['steps'] as List)
        .map((step) => DirectionStep.fromJson(step))
        .toList();

    return DirectionsResult(
      summary: route['summary'] ?? '',
      distance: leg['distance']['text'] ?? '',
      duration: leg['duration']['text'] ?? '',
      steps: steps,
    );
  }
}

/// Direction Step Model
class DirectionStep {
  final String instruction;
  final String distance;
  final String duration;

  DirectionStep({
    required this.instruction,
    required this.distance,
    required this.duration,
  });

  factory DirectionStep.fromJson(Map<String, dynamic> json) {
    return DirectionStep(
      instruction: json['html_instructions'] ?? '',
      distance: json['distance']['text'] ?? '',
      duration: json['duration']['text'] ?? '',
    );
  }
}

/// LatLng Model
class LatLng {
  final double lat;
  final double lng;

  LatLng({required this.lat, required this.lng});

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
      };
}
