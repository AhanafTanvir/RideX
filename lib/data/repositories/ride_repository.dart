import 'dart:async';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridex/data/models/ride_models.dart';

/// Abstract contract for Ride Repository (Firebase Firestore + RTDB or Mock)
abstract class RideRepository {
  /// Request a new ride
  Future<RideModel> requestRide({
    required LocationPoint pickup,
    required LocationPoint dropoff,
    required VehicleTier vehicleTier,
    required FareEstimate fare,
    required List<LatLng> routePolyline,
  });

  /// Driver accepts a ride request
  Future<void> acceptRide({
    required String rideId,
    required DriverInfo driver,
  });

  /// Driver starts the trip
  Future<void> startRide(String rideId);

  /// Driver completes the trip
  Future<void> completeRide(String rideId);

  /// Cancel an existing ride
  Future<void> cancelRide(String rideId);

  /// Continuous live stream of a ride's state
  Stream<RideModel?> streamRide(String rideId);

  /// Continuous stream of driver real-time GPS coordinates
  Stream<LatLng?> streamDriverLocation(String rideId);

  /// Update driver's live location
  Future<void> updateDriverLocation({
    required String rideId,
    required LatLng location,
    required double distanceToPickupMeters,
    required double etaMinutes,
  });

  /// Calculate all vehicle tier fare estimates
  Future<Map<VehicleTier, FareEstimate>> calculateFares({
    required LocationPoint pickup,
    required LocationPoint dropoff,
  });

  /// Dispose any active streams or subscriptions
  void dispose();
}
