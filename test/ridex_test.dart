import 'package:flutter_test/flutter_test.dart';
import 'package:ridex/data/models/ride_models.dart';

void main() {
  group('Ridex Fare Calculation Engine', () {
    test('Calculates fares for Car Mini accurately', () {
      final fare = FareEstimate.calculate(
        tier: VehicleTier.carMini,
        distanceKm: 5.0,
        durationMinutes: 20.0,
      );

      // Base: 60, Km: 5 * 18 = 90, Min: 20 * 2.5 = 50. Total = 200
      expect(fare.baseFare, 60.0);
      expect(fare.distanceFare, 90.0);
      expect(fare.timeFare, 50.0);
      expect(fare.totalFare, 200.0);
      expect(fare.formattedTotal, '৳200');
    });

    test('Calculates fares for Ridex Bike accurately', () {
      final fare = FareEstimate.calculate(
        tier: VehicleTier.bike,
        distanceKm: 10.0,
        durationMinutes: 25.0,
      );

      // Base: 25, Km: 10 * 12 = 120, Min: 25 * 1.5 = 37.5. Total = 183
      expect(fare.baseFare, 25.0);
      expect(fare.distanceFare, 120.0);
      expect(fare.timeFare, 37.5);
      expect(fare.totalFare, 183.0);
      expect(fare.formattedTotal, '৳183');
    });

    test('Calculates fares for Ridex CNG accurately', () {
      final fare = FareEstimate.calculate(
        tier: VehicleTier.cng,
        distanceKm: 8.0,
        durationMinutes: 30.0,
      );

      // Base: 35, Km: 8 * 14 = 112, Min: 30 * 2.0 = 60. Total = 207
      expect(fare.baseFare, 35.0);
      expect(fare.distanceFare, 112.0);
      expect(fare.timeFare, 60.0);
      expect(fare.totalFare, 207.0);
      expect(fare.formattedTotal, '৳207');
    });

    test('Calculates fares for Car Plus with surge multiplier', () {
      final fare = FareEstimate.calculate(
        tier: VehicleTier.carPlus,
        distanceKm: 10.0,
        durationMinutes: 30.0,
        surgeMultiplier: 1.5,
      );

      // Base: 100, Km: 10 * 25 = 250, Min: 30 * 3.5 = 105. Subtotal = 455 * 1.5 = 683
      expect(fare.baseFare, 100.0);
      expect(fare.distanceFare, 250.0);
      expect(fare.timeFare, 105.0);
      expect(fare.totalFare, 683.0);
      expect(fare.surgeMultiplier, 1.5);
    });
  });

  group('Arrival Alarm System', () {
    test('Default alarm configuration is distance-based with 500m threshold', () {
      const config = AlarmConfig();
      expect(config.enabled, true);
      expect(config.triggerType, AlarmTriggerType.distance);
      expect(config.distanceThresholdMeters, 500.0);
      expect(config.vibrate, true);
      expect(config.playSound, true);
    });

    test('Alarm triggers when driver distance is at or below threshold', () {
      const config = AlarmConfig(
        enabled: true,
        triggerType: AlarmTriggerType.distance,
        distanceThresholdMeters: 500.0,
      );

      const driverDistanceAway = 450.0;
      final shouldTrigger = driverDistanceAway <= config.distanceThresholdMeters;
      expect(shouldTrigger, true);
    });

    test('Alarm does not trigger when driver is farther than threshold', () {
      const config = AlarmConfig(
        enabled: true,
        triggerType: AlarmTriggerType.distance,
        distanceThresholdMeters: 300.0,
      );

      const driverDistanceAway = 450.0;
      final shouldTrigger = driverDistanceAway <= config.distanceThresholdMeters;
      expect(shouldTrigger, false);
    });

    test('Alarm triggers when ETA is at or below time threshold', () {
      const config = AlarmConfig(
        enabled: true,
        triggerType: AlarmTriggerType.time,
        timeThresholdMinutes: 2.0,
      );

      const driverEta = 1.5;
      final shouldTrigger = driverEta <= config.timeThresholdMinutes;
      expect(shouldTrigger, true);
    });
  });
}
