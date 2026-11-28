import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridex/core/config/app_config.dart';
import 'package:ridex/core/services/location_and_routes_service.dart';
import 'package:ridex/core/services/mock_location_service.dart';
import 'package:ridex/core/services/notification_service.dart';
import 'package:ridex/data/models/ride_models.dart';
import 'package:ridex/data/repositories/firebase_ride_repository.dart';
import 'package:ridex/data/repositories/mock_ride_repository.dart';
import 'package:ridex/data/repositories/ride_repository.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import 'package:uuid/uuid.dart';

// ============================================================
// Repository Providers
// ============================================================
final mockRideRepositoryProvider =
    Provider<MockRideRepository>((ref) => MockRideRepository());

final firebaseRideRepositoryProvider =
    Provider<FirebaseRideRepository>((ref) => FirebaseRideRepository());

final rideRepositoryProvider = Provider<RideRepository>((ref) {
  if (AppConfig.isMockMode) {
    return ref.watch(mockRideRepositoryProvider);
  }
  return ref.watch(firebaseRideRepositoryProvider);
});

// ============================================================
// App Role Provider (Rider / Driver mode switch)
// ============================================================
final appRoleProvider = StateProvider<AppRole>((ref) => AppRole.rider);

// ============================================================
// Current Location Provider
// ============================================================
final currentLocationProvider = StateProvider<LocationPoint?>((ref) {
  return MockLocationService.instance.getMockCurrentLocation();
});

// ============================================================
// Pickup & Dropoff Providers
// ============================================================
final pickupLocationProvider = StateProvider<LocationPoint?>((ref) {
  return ref.read(currentLocationProvider);
});

final dropoffLocationProvider = StateProvider<LocationPoint?>((ref) => null);

// ============================================================
// Selected Vehicle Tier
// ============================================================
final selectedVehicleTierProvider =
    StateProvider<VehicleTier>((ref) => VehicleTier.carMini);

// ============================================================
// Route Polyline Provider
// ============================================================
final routePolylineProvider = StateProvider<List<LatLng>>((ref) => []);

// ============================================================
// Fare Estimates Provider (all tiers)
// ============================================================
final fareEstimatesProvider =
    StateProvider<Map<VehicleTier, FareEstimate>>((ref) => {});

// ============================================================
// Alarm Config Provider
// ============================================================
final alarmConfigProvider = StateProvider<AlarmConfig>((ref) {
  return const AlarmConfig();
});

final alarmFiredProvider = StateProvider<bool>((ref) => false);

// ============================================================
// Ride State Provider (the main ride state machine)
// ============================================================
class RideNotifier extends StateNotifier<RideModel?> {
  final Ref ref;
  Timer? _driverMovementTimer;
  Timer? _alarmCheckTimer;
  int _driverRouteIndex = 0;
  List<LatLng> _driverApproachRoute = [];
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _alarmTriggered = false;

  RideNotifier(this.ref) : super(null);

  /// Request a ride (rider flow)
  Future<void> requestRide() async {
    final pickup = ref.read(pickupLocationProvider);
    final dropoff = ref.read(dropoffLocationProvider);
    final tier = ref.read(selectedVehicleTierProvider);
    final fares = ref.read(fareEstimatesProvider);

    if (pickup == null || dropoff == null) return;

    final fare = fares[tier];
    if (fare == null) return;

    final ride = RideModel(
      id: const Uuid().v4(),
      pickup: pickup,
      dropoff: dropoff,
      vehicleTier: tier,
      fare: fare,
      status: RideStatus.searching,
      routePolyline: ref.read(routePolylineProvider),
      requestedAt: DateTime.now(),
    );

    state = ride;

    // Simulate driver assignment after 2 seconds in mock mode
    if (AppConfig.isMockMode) {
      await Future.delayed(const Duration(seconds: 2));
      _assignMockDriver();
    }
  }

  void _assignMockDriver() {
    if (state == null) return;

    final driver = MockLocationService.instance.generateMockDriver();
    _driverApproachRoute = MockLocationService.instance
        .generateDriverApproachRoute(state!.pickup.latLng);
    _driverRouteIndex = 0;
    _alarmTriggered = false;
    ref.read(alarmFiredProvider.notifier).state = false;

    final driverStart = _driverApproachRoute.first;
    final distToPickup = MockLocationService.instance.calculateDistance(
      driverStart,
      state!.pickup.latLng,
    );

    state = state!.copyWith(
      status: RideStatus.driverEnRoute,
      driver: driver,
      driverLocation: driverStart,
      driverDistanceToPickup: distToPickup * 1000,
      driverEtaToPickup:
          MockLocationService.instance.calculateETA(distToPickup),
      acceptedAt: DateTime.now(),
    );

    // Start simulating driver movement & alarm monitoring
    _startDriverMovement();
    _startAlarmMonitoring();
  }

  void _startDriverMovement() {
    _driverMovementTimer?.cancel();
    const intervalMs = (AppConfig.driverUpdateIntervalMs ~/
        AppConfig.simulationSpeedMultiplier);

    _driverMovementTimer = Timer.periodic(
      const Duration(milliseconds: intervalMs),
      (timer) {
        if (state == null ||
            _driverRouteIndex >= _driverApproachRoute.length - 1) {
          timer.cancel();
          if (state != null && state!.status == RideStatus.driverEnRoute) {
            _onDriverArrived();
          }
          return;
        }

        _driverRouteIndex++;
        final newPos = _driverApproachRoute[_driverRouteIndex];
        final distToPickup = MockLocationService.instance.calculateDistance(
          newPos,
          state!.pickup.latLng,
        );

        state = state!.copyWith(
          driverLocation: newPos,
          driverDistanceToPickup: distToPickup * 1000,
          driverEtaToPickup:
              MockLocationService.instance.calculateETA(distToPickup),
        );
      },
    );
  }

  void _startAlarmMonitoring() {
    _alarmCheckTimer?.cancel();
    _alarmCheckTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (timer) {
        if (state == null || _alarmTriggered) {
          timer.cancel();
          return;
        }

        final alarmConfig = ref.read(alarmConfigProvider);
        if (!alarmConfig.enabled) return;

        bool shouldTrigger = false;

        if (alarmConfig.triggerType == AlarmTriggerType.distance) {
          final dist = state!.driverDistanceToPickup ?? double.infinity;
          shouldTrigger = dist <= alarmConfig.distanceThresholdMeters;
        } else {
          final eta = state!.driverEtaToPickup ?? double.infinity;
          shouldTrigger = eta <= alarmConfig.timeThresholdMinutes;
        }

        if (shouldTrigger && !_alarmTriggered) {
          _alarmTriggered = true;
          ref.read(alarmFiredProvider.notifier).state = true;
          _triggerAlarm();
          timer.cancel();
        }
      },
    );
  }

  Future<void> _triggerAlarm() async {
    final alarmConfig = ref.read(alarmConfigProvider);

    // Show local notification
    await NotificationService.instance.showArrivalAlarm(
      title: '🚗 Driver Approaching!',
      body:
          'Your ${state!.vehicleTier.displayName} driver is almost at the pickup point!',
    );

    // Vibrate
    if (alarmConfig.vibrate && !kIsWeb) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          Vibration.vibrate(
            pattern: [0, 500, 200, 500, 200, 500, 200, 500],
            repeat: 0,
          );
        }
      } catch (_) {}
    }

    // Play alarm sound loop
    if (alarmConfig.playSound) {
      try {
        await _audioPlayer.setReleaseMode(ReleaseMode.loop);
        await _audioPlayer.play(
          AssetSource('sounds/alarm.mp3'),
          volume: 1.0,
        );
      } catch (_) {}
    }
  }

  /// Dismiss the alarm
  Future<void> dismissAlarm() async {
    _alarmTriggered = true;
    ref.read(alarmFiredProvider.notifier).state = false;
    await _audioPlayer.stop();
    if (!kIsWeb) {
      try {
        Vibration.cancel();
      } catch (_) {}
    }
    await NotificationService.instance.cancelArrivalAlarm();
  }

  void _onDriverArrived() {
    state = state?.copyWith(
      status: RideStatus.driverArrived,
      driverDistanceToPickup: 0,
      driverEtaToPickup: 0,
    );

    NotificationService.instance.showNotification(
      id: 1002,
      title: '✅ Driver Arrived',
      body:
          'Your driver ${state!.driver!.name} has arrived at the pickup point.',
    );
  }

  /// Start the ride
  void startRide() {
    if (state == null) return;
    state = state!.copyWith(
      status: RideStatus.rideInProgress,
      startedAt: DateTime.now(),
    );

    // Simulate completing ride after 8 seconds in mock mode
    if (AppConfig.isMockMode) {
      Future.delayed(const Duration(seconds: 8), () {
        completeRide();
      });
    }
  }

  /// Complete the ride
  void completeRide() {
    if (state == null) return;
    _stopAllTimers();
    state = state!.copyWith(
      status: RideStatus.completed,
      completedAt: DateTime.now(),
    );
  }

  /// Cancel the ride
  void cancelRide() {
    _stopAllTimers();
    dismissAlarm();
    state = state?.copyWith(status: RideStatus.cancelled);
    state = null;
  }

  void _stopAllTimers() {
    _driverMovementTimer?.cancel();
    _alarmCheckTimer?.cancel();
  }

  /// Reset for a new ride
  void reset() {
    _stopAllTimers();
    dismissAlarm();
    state = null;
    ref.read(dropoffLocationProvider.notifier).state = null;
    ref.read(routePolylineProvider.notifier).state = [];
    ref.read(fareEstimatesProvider.notifier).state = {};
    _alarmTriggered = false;
    ref.read(alarmFiredProvider.notifier).state = false;
  }

  // ============================================================
  // DRIVER MODE methods
  // ============================================================

  /// Accept ride as driver (for demo)
  void acceptRideAsDriver() {
    if (state == null) return;
    if (state!.status == RideStatus.searching) {
      _assignMockDriver();
    }
  }

  /// Manually advance driver position (for driver demo testing)
  void advanceDriverPosition() {
    if (_driverRouteIndex < _driverApproachRoute.length - 1) {
      _driverRouteIndex += 3;
      if (_driverRouteIndex >= _driverApproachRoute.length) {
        _driverRouteIndex = _driverApproachRoute.length - 1;
      }
      final newPos = _driverApproachRoute[_driverRouteIndex];
      final distToPickup = MockLocationService.instance.calculateDistance(
        newPos,
        state!.pickup.latLng,
      );

      state = state!.copyWith(
        driverLocation: newPos,
        driverDistanceToPickup: distToPickup * 1000,
        driverEtaToPickup:
            MockLocationService.instance.calculateETA(distToPickup),
      );

      if (_driverRouteIndex >= _driverApproachRoute.length - 1) {
        _onDriverArrived();
      }
    }
  }

  @override
  void dispose() {
    _stopAllTimers();
    _audioPlayer.dispose();
    super.dispose();
  }
}

final rideProvider = StateNotifierProvider<RideNotifier, RideModel?>((ref) {
  return RideNotifier(ref);
});

// ============================================================
// Route & Fare Calculator
// ============================================================
final routeCalculatorProvider = Provider((ref) => RouteCalculator(ref));

class RouteCalculator {
  final Ref ref;
  RouteCalculator(this.ref);

  /// Calculate route and fares between pickup and dropoff
  Future<void> calculateRoute() async {
    final pickup = ref.read(pickupLocationProvider);
    final dropoff = ref.read(dropoffLocationProvider);

    if (pickup == null || dropoff == null) return;

    final routeResult = await LocationAndRoutesService.instance
        .computeRoute(pickup.latLng, dropoff.latLng);

    ref.read(routePolylineProvider.notifier).state = routeResult.polyline;

    // Calculate fares for all vehicle tiers
    final fares = <VehicleTier, FareEstimate>{};
    for (final tier in VehicleTier.values) {
      fares[tier] = FareEstimate.calculate(
        tier: tier,
        distanceKm: routeResult.distanceKm,
        durationMinutes: routeResult.durationMinutes,
      );
    }
    ref.read(fareEstimatesProvider.notifier).state = fares;
  }
}

// ============================================================
// Place Search Providers
// ============================================================
final searchQueryProvider = StateProvider<String>((ref) => '');

final placeSuggestionsProvider =
    FutureProvider.autoDispose<List<PlaceSuggestion>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  if (query.trim().length < 2) return [];

  return LocationAndRoutesService.instance.searchPlaces(query);
});
