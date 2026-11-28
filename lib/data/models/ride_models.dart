import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Location point with address
class LocationPoint {
  final double lat;
  final double lng;
  final String address;
  final String? placeId;

  const LocationPoint({
    required this.lat,
    required this.lng,
    required this.address,
    this.placeId,
  });

  LatLng get latLng => LatLng(lat, lng);

  LocationPoint copyWith({
    double? lat,
    double? lng,
    String? address,
    String? placeId,
  }) {
    return LocationPoint(
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      address: address ?? this.address,
      placeId: placeId ?? this.placeId,
    );
  }

  @override
  String toString() => 'LocationPoint($lat, $lng, $address)';
}

/// Vehicle tier for fare calculation
enum VehicleTier {
  bike('Ridex Bike', '🏍️', 25.0, 12.0, 1.5, 2, 'Fast & affordable'),
  cng('Ridex CNG', '🛺', 35.0, 14.0, 2.0, 3, 'Eco-friendly ride'),
  carMini('Car Mini', '🚗', 60.0, 18.0, 2.5, 4, 'Comfortable sedan'),
  carPlus('Car Plus', '🚙', 100.0, 25.0, 3.5, 4, 'Premium comfort');

  final String displayName;
  final String icon;
  final double baseFare; // in ৳
  final double perKmRate; // ৳ per km
  final double perMinRate; // ৳ per minute
  final int capacity;
  final String subtitle;

  const VehicleTier(
    this.displayName,
    this.icon,
    this.baseFare,
    this.perKmRate,
    this.perMinRate,
    this.capacity,
    this.subtitle,
  );
}

/// Fare breakdown
class FareEstimate {
  final VehicleTier tier;
  final double distanceKm;
  final double durationMinutes;
  final double baseFare;
  final double distanceFare;
  final double timeFare;
  final double totalFare;
  final double? surgeMultiplier;

  const FareEstimate({
    required this.tier,
    required this.distanceKm,
    required this.durationMinutes,
    required this.baseFare,
    required this.distanceFare,
    required this.timeFare,
    required this.totalFare,
    this.surgeMultiplier,
  });

  factory FareEstimate.calculate({
    required VehicleTier tier,
    required double distanceKm,
    required double durationMinutes,
    double surgeMultiplier = 1.0,
  }) {
    final baseFare = tier.baseFare;
    final distanceFare = distanceKm * tier.perKmRate;
    final timeFare = durationMinutes * tier.perMinRate;
    final subtotal = baseFare + distanceFare + timeFare;
    final total = (subtotal * surgeMultiplier).roundToDouble();

    return FareEstimate(
      tier: tier,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      baseFare: baseFare,
      distanceFare: double.parse(distanceFare.toStringAsFixed(2)),
      timeFare: double.parse(timeFare.toStringAsFixed(2)),
      totalFare: total,
      surgeMultiplier: surgeMultiplier > 1.0 ? surgeMultiplier : null,
    );
  }

  String get formattedTotal => '৳${totalFare.toStringAsFixed(0)}';
  String get formattedDistance => '${distanceKm.toStringAsFixed(1)} km';
  String get formattedDuration => '${durationMinutes.toStringAsFixed(0)} min';
}

/// Ride status enum
enum RideStatus {
  idle,
  searching,
  driverAssigned,
  driverEnRoute,
  driverArrived,
  rideInProgress,
  completed,
  cancelled,
}

/// Driver model
class DriverInfo {
  final String id;
  final String name;
  final String phone;
  final String vehicleModel;
  final String vehiclePlate;
  final double rating;
  final int totalTrips;
  final String photoUrl;

  const DriverInfo({
    required this.id,
    required this.name,
    required this.phone,
    required this.vehicleModel,
    required this.vehiclePlate,
    required this.rating,
    required this.totalTrips,
    this.photoUrl = '',
  });
}

/// Complete ride model
class RideModel {
  final String id;
  final LocationPoint pickup;
  final LocationPoint dropoff;
  final VehicleTier vehicleTier;
  final FareEstimate fare;
  final RideStatus status;
  final DriverInfo? driver;
  final LatLng? driverLocation;
  final double? driverDistanceToPickup; // in meters
  final double? driverEtaToPickup; // in minutes
  final List<LatLng> routePolyline;
  final DateTime? requestedAt;
  final DateTime? acceptedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  const RideModel({
    required this.id,
    required this.pickup,
    required this.dropoff,
    required this.vehicleTier,
    required this.fare,
    this.status = RideStatus.idle,
    this.driver,
    this.driverLocation,
    this.driverDistanceToPickup,
    this.driverEtaToPickup,
    this.routePolyline = const [],
    this.requestedAt,
    this.acceptedAt,
    this.startedAt,
    this.completedAt,
  });

  RideModel copyWith({
    String? id,
    LocationPoint? pickup,
    LocationPoint? dropoff,
    VehicleTier? vehicleTier,
    FareEstimate? fare,
    RideStatus? status,
    DriverInfo? driver,
    LatLng? driverLocation,
    double? driverDistanceToPickup,
    double? driverEtaToPickup,
    List<LatLng>? routePolyline,
    DateTime? requestedAt,
    DateTime? acceptedAt,
    DateTime? startedAt,
    DateTime? completedAt,
  }) {
    return RideModel(
      id: id ?? this.id,
      pickup: pickup ?? this.pickup,
      dropoff: dropoff ?? this.dropoff,
      vehicleTier: vehicleTier ?? this.vehicleTier,
      fare: fare ?? this.fare,
      status: status ?? this.status,
      driver: driver ?? this.driver,
      driverLocation: driverLocation ?? this.driverLocation,
      driverDistanceToPickup:
          driverDistanceToPickup ?? this.driverDistanceToPickup,
      driverEtaToPickup: driverEtaToPickup ?? this.driverEtaToPickup,
      routePolyline: routePolyline ?? this.routePolyline,
      requestedAt: requestedAt ?? this.requestedAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

/// Alarm configuration
class AlarmConfig {
  final bool enabled;
  final AlarmTriggerType triggerType;
  final double distanceThresholdMeters; // 300m, 500m, etc.
  final double timeThresholdMinutes; // 2 min, 5 min, etc.
  final bool vibrate;
  final bool playSound;

  const AlarmConfig({
    this.enabled = true,
    this.triggerType = AlarmTriggerType.distance,
    this.distanceThresholdMeters = 500.0,
    this.timeThresholdMinutes = 2.0,
    this.vibrate = true,
    this.playSound = true,
  });

  AlarmConfig copyWith({
    bool? enabled,
    AlarmTriggerType? triggerType,
    double? distanceThresholdMeters,
    double? timeThresholdMinutes,
    bool? vibrate,
    bool? playSound,
  }) {
    return AlarmConfig(
      enabled: enabled ?? this.enabled,
      triggerType: triggerType ?? this.triggerType,
      distanceThresholdMeters:
          distanceThresholdMeters ?? this.distanceThresholdMeters,
      timeThresholdMinutes: timeThresholdMinutes ?? this.timeThresholdMinutes,
      vibrate: vibrate ?? this.vibrate,
      playSound: playSound ?? this.playSound,
    );
  }
}

enum AlarmTriggerType {
  distance,
  time,
}

/// Place suggestion from autocomplete
class PlaceSuggestion {
  final String placeId;
  final String mainText;
  final String secondaryText;
  final String fullText;

  const PlaceSuggestion({
    required this.placeId,
    required this.mainText,
    required this.secondaryText,
    required this.fullText,
  });
}

/// App role for dual-mode
enum AppRole { rider, driver }
