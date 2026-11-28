import 'dart:math';
import 'package:dio/dio.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridex/core/config/app_config.dart';
import 'package:ridex/core/services/mock_location_service.dart';
import 'package:ridex/data/models/ride_models.dart';

/// Combined Location, Google Places, and Google Routes API Service
class LocationAndRoutesService {
  LocationAndRoutesService._();
  static final LocationAndRoutesService instance =
      LocationAndRoutesService._();

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  /// Determine current GPS location with permissions check and fallback
  Future<LocationPoint> getCurrentLocation() async {
    if (AppConfig.isMockMode) {
      return MockLocationService.instance.getMockCurrentLocation();
    }

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return MockLocationService.instance.getMockCurrentLocation();
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return MockLocationService.instance.getMockCurrentLocation();
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return MockLocationService.instance.getMockCurrentLocation();
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      // Reverse geocode to get human-readable street address
      String address = 'Current Location';
      try {
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          final parts = [
            if (place.name != null && place.name!.isNotEmpty) place.name,
            if (place.subLocality != null && place.subLocality!.isNotEmpty)
              place.subLocality,
            if (place.locality != null && place.locality!.isNotEmpty)
              place.locality,
          ];
          if (parts.isNotEmpty) {
            address = parts.join(', ');
          }
        }
      } catch (_) {
        address = '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
      }

      return LocationPoint(
        lat: position.latitude,
        lng: position.longitude,
        address: address,
      );
    } catch (_) {
      return MockLocationService.instance.getMockCurrentLocation();
    }
  }

  /// Autocomplete search using Google Places API with Mock fallback
  Future<List<PlaceSuggestion>> searchPlaces(String query) async {
    if (query.trim().length < 2) return [];

    final apiKey = AppConfig.googlePlacesApiKey;
    final isKeyConfigured = apiKey.isNotEmpty && !apiKey.contains('YOUR_');

    if (AppConfig.isMockMode || !isKeyConfigured) {
      return MockLocationService.instance.getMockSuggestions(query);
    }

    try {
      final response = await _dio.get(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json',
        queryParameters: {
          'input': query,
          'key': apiKey,
          'components': 'country:bd',
        },
      );

      if (response.statusCode == 200 && response.data['status'] == 'OK') {
        final predictions = response.data['predictions'] as List;
        return predictions.map((item) {
          final structured = item['structured_formatting'] ?? {};
          return PlaceSuggestion(
            placeId: item['place_id'] ?? '',
            mainText: structured['main_text'] ?? item['description'] ?? '',
            secondaryText: structured['secondary_text'] ?? '',
            fullText: item['description'] ?? '',
          );
        }).toList();
      }
    } catch (_) {
      // Fallback to mock on network or API failure
    }

    return MockLocationService.instance.getMockSuggestions(query);
  }

  /// Get coordinates from Place ID via Google Places Details API
  Future<LocationPoint> getPlaceDetails(String placeId, String fullAddress) async {
    final apiKey = AppConfig.googlePlacesApiKey;
    final isKeyConfigured = apiKey.isNotEmpty && !apiKey.contains('YOUR_');

    if (AppConfig.isMockMode || !isKeyConfigured || placeId.startsWith('mock_')) {
      return MockLocationService.instance.getLocationFromPlaceId(placeId);
    }

    try {
      final response = await _dio.get(
        'https://maps.googleapis.com/maps/api/place/details/json',
        queryParameters: {
          'place_id': placeId,
          'fields': 'geometry,formatted_address',
          'key': apiKey,
        },
      );

      if (response.statusCode == 200 && response.data['status'] == 'OK') {
        final result = response.data['result'];
        final loc = result['geometry']['location'];
        return LocationPoint(
          lat: (loc['lat'] as num).toDouble(),
          lng: (loc['lng'] as num).toDouble(),
          address: result['formatted_address'] ?? fullAddress,
          placeId: placeId,
        );
      }
    } catch (_) {}

    return MockLocationService.instance.getLocationFromPlaceId(placeId);
  }

  /// Calculate route & ETA using Google Routes API v2
  Future<RouteResult> computeRoute(LatLng origin, LatLng destination) async {
    final apiKey = AppConfig.googleRoutesApiKey;
    final isKeyConfigured = apiKey.isNotEmpty && !apiKey.contains('YOUR_');

    if (AppConfig.isMockMode || !isKeyConfigured) {
      final polyline = MockLocationService.instance.generateMockRoute(origin, destination);
      final distKm = MockLocationService.instance.calculateDistance(origin, destination);
      final etaMin = MockLocationService.instance.calculateETA(distKm);
      return RouteResult(
        polyline: polyline,
        distanceKm: distKm,
        durationMinutes: etaMin,
      );
    }

    try {
      final response = await _dio.post(
        'https://routes.googleapis.com/directions/v2:computeRoutes',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'X-Goog-Api-Key': apiKey,
            'X-Goog-FieldMask':
                'routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline',
          },
        ),
        data: {
          'origin': {
            'location': {
              'latLng': {
                'latitude': origin.latitude,
                'longitude': origin.longitude,
              }
            }
          },
          'destination': {
            'location': {
              'latLng': {
                'latitude': destination.latitude,
                'longitude': destination.longitude,
              }
            }
          },
          'travelMode': 'DRIVE',
          'routingPreference': 'TRAFFIC_AWARE',
        },
      );

      if (response.statusCode == 200 && response.data['routes'] != null) {
        final routes = response.data['routes'] as List;
        if (routes.isNotEmpty) {
          final route = routes.first;
          final meters = (route['distanceMeters'] as num?)?.toDouble() ?? 1000.0;
          final distanceKm = meters / 1000.0;

          String durStr = (route['duration'] as String?) ?? '300s';
          durStr = durStr.replaceAll('s', '');
          final seconds = double.tryParse(durStr) ?? 300.0;
          final durationMinutes = max(1.0, seconds / 60.0);

          final encoded = route['polyline']?['encodedPolyline'] as String?;
          final points = encoded != null ? decodePolyline(encoded) : <LatLng>[];

          return RouteResult(
            polyline: points.isNotEmpty
                ? points
                : MockLocationService.instance.generateMockRoute(origin, destination),
            distanceKm: distanceKm,
            durationMinutes: durationMinutes,
          );
        }
      }
    } catch (_) {}

    final polyline = MockLocationService.instance.generateMockRoute(origin, destination);
    final distKm = MockLocationService.instance.calculateDistance(origin, destination);
    final etaMin = MockLocationService.instance.calculateETA(distKm);
    return RouteResult(
      polyline: polyline,
      distanceKm: distKm,
      durationMinutes: etaMin,
    );
  }

  /// Standard polyline decoding algorithm for Google Maps encoded polylines
  static List<LatLng> decodePolyline(String encoded) {
    List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return points;
  }

  /// Calculate bearing between two coordinates for marker heading
  static double calculateBearing(LatLng start, LatLng end) {
    final startLat = start.latitude * (pi / 180.0);
    final startLng = start.longitude * (pi / 180.0);
    final endLat = end.latitude * (pi / 180.0);
    final endLng = end.longitude * (pi / 180.0);

    final dLng = endLng - startLng;
    final y = sin(dLng) * cos(endLat);
    final x = cos(startLat) * sin(endLat) -
        sin(startLat) * cos(endLat) * cos(dLng);

    final initialBearing = atan2(y, x);
    return (initialBearing * (180.0 / pi) + 360.0) % 360.0;
  }
}

class RouteResult {
  final List<LatLng> polyline;
  final double distanceKm;
  final double durationMinutes;

  const RouteResult({
    required this.polyline,
    required this.distanceKm,
    required this.durationMinutes,
  });
}
