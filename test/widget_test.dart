import 'package:flutter_test/flutter_test.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/data/models/ride_models.dart';

void main() {
  test('App theme colors and typography verify', () {
    expect(AppColors.primary, isNotNull);
    expect(AppColors.accent, isNotNull);
    expect(AppColors.bikeTier, isNotNull);
    expect(AppColors.cngTier, isNotNull);
    expect(AppColors.carMiniTier, isNotNull);
    expect(AppColors.carPlusTier, isNotNull);
  });

  test('Vehicle tiers contain all 4 mandatory ride types', () {
    expect(VehicleTier.values.length, 4);
    expect(VehicleTier.values.contains(VehicleTier.bike), true);
    expect(VehicleTier.values.contains(VehicleTier.cng), true);
    expect(VehicleTier.values.contains(VehicleTier.carMini), true);
    expect(VehicleTier.values.contains(VehicleTier.carPlus), true);
  });
}
