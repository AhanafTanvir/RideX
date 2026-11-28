import 'dart:math';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridex/data/models/ride_models.dart';

/// Mock location/routing service for simulation mode
class MockLocationService {
  MockLocationService._();
  static final MockLocationService instance = MockLocationService._();

  final _random = Random(42);

  /// Dhaka landmarks for mock locations
  static const List<LocationPoint> _dhakaPOIs = [
    LocationPoint(
        lat: 23.8103, lng: 90.4125, address: 'Gulshan 2, Dhaka'),
    LocationPoint(
        lat: 23.7937, lng: 90.4066, address: 'Banani, Dhaka'),
    LocationPoint(
        lat: 23.7504, lng: 90.3920, address: 'Dhanmondi 27, Dhaka'),
    LocationPoint(
        lat: 23.7735, lng: 90.3657, address: 'Mohammadpur, Dhaka'),
    LocationPoint(
        lat: 23.7276, lng: 90.3917, address: 'New Market, Dhaka'),
    LocationPoint(
        lat: 23.7373, lng: 90.3961, address: 'Elephant Road, Dhaka'),
    LocationPoint(
        lat: 23.8117, lng: 90.4234, address: 'Gulshan 1 Circle, Dhaka'),
    LocationPoint(
        lat: 23.7948, lng: 90.4143, address: 'Mohakhali DOHS, Dhaka'),
    LocationPoint(
        lat: 23.7821, lng: 90.4195, address: 'Tejgaon, Dhaka'),
    LocationPoint(
        lat: 23.7577, lng: 90.3789, address: 'Lalmatia, Dhaka'),
    LocationPoint(
        lat: 23.8696, lng: 90.3985, address: 'Uttara Sector 7, Dhaka'),
    LocationPoint(
        lat: 23.7462, lng: 90.3764, address: 'Zigatola, Dhaka'),
  ];

  /// Get a mock current location
  LocationPoint getMockCurrentLocation() {
    return _dhakaPOIs[0]; // Gulshan 2 as default
  }

  /// Generate mock place suggestions
  List<PlaceSuggestion> getMockSuggestions(String query) {
    final filtered = _dhakaPOIs.where((poi) {
      return poi.address.toLowerCase().contains(query.toLowerCase());
    }).toList();

    if (filtered.isEmpty) {
      return _dhakaPOIs.take(5).map((poi) {
        return PlaceSuggestion(
          placeId: 'mock_${poi.lat}_${poi.lng}',
          mainText: poi.address.split(',').first,
          secondaryText: 'Dhaka, Bangladesh',
          fullText: poi.address,
        );
      }).toList();
    }

    return filtered.map((poi) {
      return PlaceSuggestion(
        placeId: 'mock_${poi.lat}_${poi.lng}',
        mainText: poi.address.split(',').first,
        secondaryText: 'Dhaka, Bangladesh',
        fullText: poi.address,
      );
    }).toList();
  }

  /// Get location from place ID
  LocationPoint getLocationFromPlaceId(String placeId) {
    final parts = placeId.replaceFirst('mock_', '').split('_');
    if (parts.length == 2) {
      final lat = double.tryParse(parts[0]);
      final lng = double.tryParse(parts[1]);
      if (lat != null && lng != null) {
        final match = _dhakaPOIs.where(
          (p) => (p.lat - lat).abs() < 0.001 && (p.lng - lng).abs() < 0.001,
        );
        if (match.isNotEmpty) return match.first;
      }
    }
    return _dhakaPOIs[1];
  }

  /// Generate route polyline between two points (mock curved path)
  List<LatLng> generateMockRoute(LatLng from, LatLng to) {
    final points = <LatLng>[];
    const steps = 40;

    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final midLat = from.latitude + (to.latitude - from.latitude) * t;
      final midLng = from.longitude + (to.longitude - from.longitude) * t;

      final jitterLat = sin(t * pi * 3) * 0.001 * (1 - t);
      final jitterLng = cos(t * pi * 2) * 0.0008 * t;

      points.add(LatLng(midLat + jitterLat, midLng + jitterLng));
    }

    return points;
  }

  /// Calculate mock distance in km between two points (Haversine)
  double calculateDistance(LatLng from, LatLng to) {
    const earthRadiusKm = 6371.0;
    final dLat = _toRadians(to.latitude - from.latitude);
    final dLng = _toRadians(to.longitude - from.longitude);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(from.latitude)) *
            cos(_toRadians(to.latitude)) *
            sin(dLng / 2) *
            sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusKm * c * 1.3;
  }

  double _toRadians(double degrees) => degrees * pi / 180.0;

  /// Calculate mock ETA in minutes
  double calculateETA(double distanceKm, {double avgSpeedKmh = 25.0}) {
    return (distanceKm / avgSpeedKmh) * 60.0;
  }

  /// Generate mock driver info
  DriverInfo generateMockDriver() {
    final names = [
      'Rahim Ahmed',
      'Kamal Hossain',
      'Sajib Kumar',
      'Farhan Tanvir',
      'Nayeem Islam'
    ];
    final vehicles = [
      'Toyota Corolla (White)',
      'Honda Civic (Silver)',
      'Suzuki Alto (Red)',
      'Bajaj RE CNG',
      'Honda CB Shine'
    ];
    final plates = [
      'DH Metro Ga 12-3456',
      'DH Metro Ka 78-9012',
      'DH Metro Cha 34-5678',
      'DH Metro Ba 56-7890',
      'DH Metro Da 90-1234'
    ];

    final idx = _random.nextInt(names.length);
    return DriverInfo(
      id: 'driver_${_random.nextInt(10000)}',
      name: names[idx],
      phone: '+8801${_random.nextInt(900000000) + 100000000}',
      vehicleModel: vehicles[idx],
      vehiclePlate: plates[idx],
      rating: 4.5 + _random.nextDouble() * 0.5,
      totalTrips: 500 + _random.nextInt(2000),
    );
  }

  /// Generate driver approaching route (from random nearby point to pickup)
  List<LatLng> generateDriverApproachRoute(LatLng pickup) {
    final offsetLat = (_random.nextDouble() - 0.5) * 0.02;
    final offsetLng = (_random.nextDouble() - 0.5) * 0.02;
    final driverStart = LatLng(
      pickup.latitude + offsetLat,
      pickup.longitude + offsetLng,
    );
    return generateMockRoute(driverStart, pickup);
  }
}
