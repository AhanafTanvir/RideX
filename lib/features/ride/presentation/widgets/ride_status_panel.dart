import 'package:flutter/material.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/core/widgets/common_widgets.dart';
import 'package:ridex/data/models/ride_models.dart';

class RideStatusPanel extends StatelessWidget {
  final RideModel ride;

  const RideStatusPanel({super.key, required this.ride});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            _buildStatusBadge(),
            const Spacer(),
            if (ride.driverDistanceToPickup != null &&
                ride.status == RideStatus.driverEnRoute)
              Text(
                '${(ride.driverDistanceToPickup! / 1000).toStringAsFixed(1)} km away',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          _statusMessage,
          style: AppTypography.headlineMedium,
        ),
        if (_statusSubtitle != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _statusSubtitle!,
            style: AppTypography.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _buildStatusBadge() {
    switch (ride.status) {
      case RideStatus.searching:
        return const StatusBadge(
          label: 'Searching',
          color: AppColors.warning,
          icon: Icons.search_rounded,
        );
      case RideStatus.driverEnRoute:
        return const StatusBadge(
          label: 'Driver en route',
          color: AppColors.info,
          icon: Icons.navigation_rounded,
        );
      case RideStatus.driverArrived:
        return const StatusBadge(
          label: 'Driver arrived',
          color: AppColors.success,
          icon: Icons.check_circle_rounded,
        );
      case RideStatus.rideInProgress:
        return const StatusBadge(
          label: 'In progress',
          color: AppColors.primary,
          icon: Icons.directions_car_rounded,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  String get _statusMessage {
    switch (ride.status) {
      case RideStatus.searching:
        return 'Finding your driver...';
      case RideStatus.driverEnRoute:
        return '${ride.driver?.name ?? "Driver"} is on the way';
      case RideStatus.driverArrived:
        return 'Your driver has arrived!';
      case RideStatus.rideInProgress:
        return 'Heading to destination';
      case RideStatus.completed:
        return 'Ride completed! 🎉';
      default:
        return '';
    }
  }

  String? get _statusSubtitle {
    switch (ride.status) {
      case RideStatus.searching:
        return 'This usually takes a few seconds';
      case RideStatus.driverEnRoute:
        return '${ride.vehicleTier.displayName} • ${ride.driver?.vehiclePlate ?? ""}';
      case RideStatus.driverArrived:
        return 'Meet at your pickup point';
      case RideStatus.rideInProgress:
        return ride.dropoff.address;
      default:
        return null;
    }
  }
}
