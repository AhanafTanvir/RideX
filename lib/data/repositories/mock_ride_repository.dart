import 'dart:async';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridex/core/config/app_config.dart';
import 'package:ridex/core/services/location_and_routes_service.dart';
import 'package:ridex/core/services/mock_location_service.dart';
import 'package:ridex/data/models/ride_models.dart';
import 'package:ridex/data/repositories/ride_repository.dart';
import 'package:uuid/uuid.dart';

/// In-memory Simulation Implementation of RideRepository
class MockRideRepository implements RideRepository {
  RideModel? _currentRide;
  final StreamController<RideModel?> _rideStreamController =
      StreamController<RideModel?>.broadcast();
  final StreamController<LatLng?> _driverLocationStreamController =
      StreamController<LatLng?>.broadcast();

  Timer? _simulationTimer;
  List<LatLng> _driverApproachPath = [];
  int _currentPathIndex = 0;

  @override
  Future<RideModel> requestRide({
    required LocationPoint pickup,
    required LocationPoint dropoff,
    required VehicleTier vehicleTier,
    required FareEstimate fare,
    required List<LatLng> routePolyline,
  }) async {
    final ride = RideModel(
      id: const Uuid().v4(),
      pickup: pickup,
      dropoff: dropoff,
      vehicleTier: vehicleTier,
      fare: fare,
      status: RideStatus.searching,
      routePolyline: routePolyline,
      requestedAt: DateTime.now(),
    );

    _currentRide = ride;
    _rideStreamController.add(_currentRide);

    // In simulation mode, simulate finding and auto-assigning driver
    Timer(const Duration(seconds: 2), () {
      if (_currentRide != null &&
          _currentRide!.status == RideStatus.searching) {
        final mockDriver = MockLocationService.instance.generateMockDriver();
        acceptRide(rideId: _currentRide!.id, driver: mockDriver);
      }
    });

    return ride;
  }

  @override
  Future<void> acceptRide({
    required String rideId,
    required DriverInfo driver,
  }) async {
    if (_currentRide == null || _currentRide!.id != rideId) return;

    _driverApproachPath = MockLocationService.instance
        .generateDriverApproachRoute(_currentRide!.pickup.latLng);
    _currentPathIndex = 0;

    final driverStart = _driverApproachPath.first;
    final distKm = MockLocationService.instance.calculateDistance(
      driverStart,
      _currentRide!.pickup.latLng,
    );

    _currentRide = _currentRide!.copyWith(
      status: RideStatus.driverEnRoute,
      driver: driver,
      driverLocation: driverStart,
      driverDistanceToPickup: distKm * 1000,
      driverEtaToPickup: MockLocationService.instance.calculateETA(distKm),
      acceptedAt: DateTime.now(),
    );

    _rideStreamController.add(_currentRide);
    _driverLocationStreamController.add(driverStart);

    _startSimulatedMovement();
  }

  void _startSimulatedMovement() {
    _simulationTimer?.cancel();
    const intervalMs =
        (AppConfig.driverUpdateIntervalMs ~/ AppConfig.simulationSpeedMultiplier);

    _simulationTimer = Timer.periodic(
      const Duration(milliseconds: intervalMs),
      (timer) {
        if (_currentRide == null ||
            _currentPathIndex >= _driverApproachPath.length - 1) {
          timer.cancel();
          _onDriverArrived();
          return;
        }

        _currentPathIndex++;
        final nextPos = _driverApproachPath[_currentPathIndex];
        final distKm = MockLocationService.instance.calculateDistance(
          nextPos,
          _currentRide!.pickup.latLng,
        );

        _currentRide = _currentRide!.copyWith(
          driverLocation: nextPos,
          driverDistanceToPickup: distKm * 1000,
          driverEtaToPickup: MockLocationService.instance.calculateETA(distKm),
        );

        _rideStreamController.add(_currentRide);
        _driverLocationStreamController.add(nextPos);
      },
    );
  }

  void _onDriverArrived() {
    if (_currentRide == null) return;
    _currentRide = _currentRide!.copyWith(
      status: RideStatus.driverArrived,
      driverDistanceToPickup: 0,
      driverEtaToPickup: 0,
    );
    _rideStreamController.add(_currentRide);
  }

  @override
  Future<void> startRide(String rideId) async {
    if (_currentRide == null || _currentRide!.id != rideId) return;
    _currentRide = _currentRide!.copyWith(
      status: RideStatus.rideInProgress,
      startedAt: DateTime.now(),
    );
    _rideStreamController.add(_currentRide);

    // Simulate completion after 6 seconds in mock mode
    Timer(const Duration(seconds: 6), () {
      completeRide(rideId);
    });
  }

  @override
  Future<void> completeRide(String rideId) async {
    if (_currentRide == null || _currentRide!.id != rideId) return;
    _simulationTimer?.cancel();
    _currentRide = _currentRide!.copyWith(
      status: RideStatus.completed,
      completedAt: DateTime.now(),
    );
    _rideStreamController.add(_currentRide);
  }

  @override
  Future<void> cancelRide(String rideId) async {
    _simulationTimer?.cancel();
    if (_currentRide != null && _currentRide!.id == rideId) {
      _currentRide = _currentRide!.copyWith(status: RideStatus.cancelled);
      _rideStreamController.add(_currentRide);
    }
    _currentRide = null;
  }

  @override
  Stream<RideModel?> streamRide(String rideId) {
    return _rideStreamController.stream;
  }

  @override
  Stream<LatLng?> streamDriverLocation(String rideId) {
    return _driverLocationStreamController.stream;
  }

  @override
  Future<void> updateDriverLocation({
    required String rideId,
    required LatLng location,
    required double distanceToPickupMeters,
    required double etaMinutes,
  }) async {
    if (_currentRide == null || _currentRide!.id != rideId) return;
    _currentRide = _currentRide!.copyWith(
      driverLocation: location,
      driverDistanceToPickup: distanceToPickupMeters,
      driverEtaToPickup: etaMinutes,
    );
    _rideStreamController.add(_currentRide);
    _driverLocationStreamController.add(location);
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

  /// Manually advance driver for demo controls
  void advanceDriverStep() {
    if (_currentRide == null || _driverApproachPath.isEmpty) return;
    if (_currentPathIndex < _driverApproachPath.length - 1) {
      _currentPathIndex =
          (_currentPathIndex + 3).clamp(0, _driverApproachPath.length - 1);
      final nextPos = _driverApproachPath[_currentPathIndex];
      final distKm = MockLocationService.instance.calculateDistance(
        nextPos,
        _currentRide!.pickup.latLng,
      );

      _currentRide = _currentRide!.copyWith(
        driverLocation: nextPos,
        driverDistanceToPickup: distKm * 1000,
        driverEtaToPickup: MockLocationService.instance.calculateETA(distKm),
      );

      _rideStreamController.add(_currentRide);
      _driverLocationStreamController.add(nextPos);

      if (_currentPathIndex >= _driverApproachPath.length - 1) {
        _onDriverArrived();
      }
    }
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    _rideStreamController.close();
    _driverLocationStreamController.close();
  }
}
