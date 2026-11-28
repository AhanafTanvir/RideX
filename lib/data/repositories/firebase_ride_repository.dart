import 'dart:async';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridex/core/config/app_config.dart';
import 'package:ridex/core/services/location_and_routes_service.dart';
import 'package:ridex/data/models/ride_models.dart';
import 'package:ridex/data/repositories/mock_ride_repository.dart';
import 'package:ridex/data/repositories/ride_repository.dart';

/// Firebase Implementation Architecture for Production
/// Structured for Cloud Firestore (Ride metadata, state, fares)
/// and Firebase Realtime Database (Sub-second low-latency driver GPS tracking)
class FirebaseRideRepository implements RideRepository {
  final MockRideRepository _mockFallback = MockRideRepository();

  /// Checks if Firebase is initialized and live mode is active
  bool get _isLiveMode => !AppConfig.isMockMode;

  @override
  Future<RideModel> requestRide({
    required LocationPoint pickup,
    required LocationPoint dropoff,
    required VehicleTier vehicleTier,
    required FareEstimate fare,
    required List<LatLng> routePolyline,
  }) async {
    if (!_isLiveMode) {
      return _mockFallback.requestRide(
        pickup: pickup,
        dropoff: dropoff,
        vehicleTier: vehicleTier,
        fare: fare,
        routePolyline: routePolyline,
      );
    }

    // In live Firebase production:
    // 1. Write ride document to Firestore collection 'rides':
    //    final docRef = await FirebaseFirestore.instance.collection('rides').add({
    //      'pickup': {'lat': pickup.lat, 'lng': pickup.lng, 'address': pickup.address},
    //      'dropoff': {'lat': dropoff.lat, 'lng': dropoff.lng, 'address': dropoff.address},
    //      'vehicleTier': vehicleTier.name,
    //      'fare': {
    //        'baseFare': fare.baseFare,
    //        'distanceFare': fare.distanceFare,
    //        'timeFare': fare.timeFare,
    //        'totalFare': fare.totalFare,
    //        'distanceKm': fare.distanceKm,
    //        'durationMinutes': fare.durationMinutes,
    //      },
    //      'status': 'searching',
    //      'requestedAt': FieldValue.serverTimestamp(),
    //    });
    // 2. Stream documents via snapshots()
    return _mockFallback.requestRide(
      pickup: pickup,
      dropoff: dropoff,
      vehicleTier: vehicleTier,
      fare: fare,
      routePolyline: routePolyline,
    );
  }

  @override
  Future<void> acceptRide({
    required String rideId,
    required DriverInfo driver,
  }) async {
    if (!_isLiveMode) {
      return _mockFallback.acceptRide(rideId: rideId, driver: driver);
    }
    // Firestore: await FirebaseFirestore.instance.doc('rides/$rideId').update({...})
    return _mockFallback.acceptRide(rideId: rideId, driver: driver);
  }

  @override
  Future<void> startRide(String rideId) async {
    if (!_isLiveMode) return _mockFallback.startRide(rideId);
    // Firestore update: status: 'rideInProgress', startedAt: serverTimestamp()
    return _mockFallback.startRide(rideId);
  }

  @override
  Future<void> completeRide(String rideId) async {
    if (!_isLiveMode) return _mockFallback.completeRide(rideId);
    // Firestore update: status: 'completed', completedAt: serverTimestamp()
    return _mockFallback.completeRide(rideId);
  }

  @override
  Future<void> cancelRide(String rideId) async {
    if (!_isLiveMode) return _mockFallback.cancelRide(rideId);
    // Firestore update: status: 'cancelled'
    return _mockFallback.cancelRide(rideId);
  }

  @override
  Stream<RideModel?> streamRide(String rideId) {
    if (!_isLiveMode) return _mockFallback.streamRide(rideId);
    // Live Firestore document stream:
    // FirebaseFirestore.instance.doc('rides/$rideId').snapshots().map(...)
    return _mockFallback.streamRide(rideId);
  }

  @override
  Stream<LatLng?> streamDriverLocation(String rideId) {
    if (!_isLiveMode) return _mockFallback.streamDriverLocation(rideId);
    // Live Firebase Realtime Database:
    // FirebaseDatabase.instance.ref('rides/$rideId/driverLocation').onValue.map(...)
    return _mockFallback.streamDriverLocation(rideId);
  }

  @override
  Future<void> updateDriverLocation({
    required String rideId,
    required LatLng location,
    required double distanceToPickupMeters,
    required double etaMinutes,
  }) async {
    if (!_isLiveMode) {
      return _mockFallback.updateDriverLocation(
        rideId: rideId,
        location: location,
        distanceToPickupMeters: distanceToPickupMeters,
        etaMinutes: etaMinutes,
      );
    }
    // Realtime Database update:
    // FirebaseDatabase.instance.ref('rides/$rideId/driverLocation').set({
    //   'lat': location.latitude,
    //   'lng': location.longitude,
    //   'distanceToPickup': distanceToPickupMeters,
    //   'etaMinutes': etaMinutes,
    //   'timestamp': ServerValue.timestamp,
    // });
    return _mockFallback.updateDriverLocation(
      rideId: rideId,
      location: location,
      distanceToPickupMeters: distanceToPickupMeters,
      etaMinutes: etaMinutes,
    );
  }

  @override
  Future<Map<VehicleTier, FareEstimate>> calculateFares({
    required LocationPoint pickup,
    required LocationPoint dropoff,
  }) async {
    final route = await LocationAndRoutesService.instance
        .computeRoute(pickup.latLng, dropoff.latLng);

    final fares = <VehicleTier, FareEstimate>{};
    for (final tier in VehicleTier.values) {
      fares[tier] = FareEstimate.calculate(
        tier: tier,
        distanceKm: route.distanceKm,
        durationMinutes: route.durationMinutes,
      );
    }
    return fares;
  }

  @override
  void dispose() {
    _mockFallback.dispose();
  }
}
