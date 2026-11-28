import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/core/router/app_router.dart';
import 'package:ridex/core/widgets/common_widgets.dart';
import 'package:ridex/data/models/ride_models.dart';
import 'package:ridex/data/providers/ride_providers.dart';
import 'package:flutter_animate/flutter_animate.dart';

class DriverHomeScreen extends ConsumerStatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  ConsumerState<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends ConsumerState<DriverHomeScreen> {
  bool _isOnline = true;

  @override
  Widget build(BuildContext context) {
    final ride = ref.watch(rideProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: const Text('Driver Mode'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: StatusBadge(
              label: _isOnline ? 'Online' : 'Offline',
              color: _isOnline ? AppColors.success : AppColors.textTertiary,
              icon: _isOnline ? Icons.wifi : Icons.wifi_off,
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Online/Offline toggle
            RidexCard(
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _isOnline
                          ? AppColors.success.withValues(alpha: 0.1)
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      _isOnline
                          ? Icons.local_taxi_rounded
                          : Icons.taxi_alert_rounded,
                      color: _isOnline
                          ? AppColors.success
                          : AppColors.textTertiary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isOnline
                              ? 'You\'re Online'
                              : 'You\'re Offline',
                          style: AppTypography.titleLarge,
                        ),
                        Text(
                          _isOnline
                              ? 'Waiting for ride requests...'
                              : 'Go online to receive requests',
                          style: AppTypography.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _isOnline,
                    onChanged: (value) {
                      setState(() => _isOnline = value);
                    },
                    activeTrackColor: AppColors.success,
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 300.ms),

            const SizedBox(height: AppSpacing.xxl),

            // Ride request (if available)
            if (ride != null && ride.status == RideStatus.searching)
              _buildRideRequest(ride),

            if (ride != null &&
                (ride.status == RideStatus.driverEnRoute ||
                    ride.status == RideStatus.driverArrived))
              _buildActiveRide(ride),

            if (ride == null || ride.status == RideStatus.idle)
              _buildNoRequests(),

            const Spacer(),

            // Demo controls info
            if (ride == null || ride.status == RideStatus.idle)
              Center(
                child: Column(
                  children: [
                    Text(
                      'Demo Controls',
                      style: AppTypography.labelMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Switch to Rider mode, book a ride, then come back here to accept it.',
                      style: AppTypography.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 300.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildRideRequest(RideModel ride) {
    return RidexCard(
      borderColor: AppColors.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const StatusBadge(
                label: 'New Request',
                color: AppColors.accent,
                icon: Icons.notifications_active_rounded,
              ),
              const Spacer(),
              Text(
                ride.fare.formattedTotal,
                style: AppTypography.titleLarge.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.pickupMarker,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  ride.pickup.address,
                  style: AppTypography.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.dropoffMarker,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  ride.dropoff.address,
                  style: AppTypography.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          Row(
            children: [
              Text(
                '${ride.vehicleTier.displayName} • ${ride.fare.formattedDistance} • ${ride.fare.formattedDuration}',
                style: AppTypography.bodySmall,
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xl),

          Row(
            children: [
              Expanded(
                child: RidexButton(
                  label: 'Decline',
                  isOutlined: true,
                  backgroundColor: AppColors.error,
                  onPressed: () {
                    ref.read(rideProvider.notifier).cancelRide();
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: RidexButton(
                  label: 'Accept',
                  icon: Icons.check_rounded,
                  onPressed: () {
                    ref.read(rideProvider.notifier).acceptRideAsDriver();
                    context.go(AppRoutes.driverRide);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0).shake(
          delay: 500.ms,
          duration: 500.ms,
          hz: 3,
          offset: const Offset(2, 0),
        );
  }

  Widget _buildActiveRide(RideModel ride) {
    return RidexCard(
      child: Column(
        children: [
          Text('Active ride - heading to pickup',
              style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.md),
          RidexButton(
            label: 'View Ride',
            onPressed: () => context.go(AppRoutes.driverRide),
          ),
        ],
      ),
    );
  }

  Widget _buildNoRequests() {
    return Expanded(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.hourglass_empty_rounded,
              size: 64,
              color: AppColors.textTertiary.withValues(alpha: 0.4),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              _isOnline ? 'Waiting for requests...' : 'Go online first',
              style: AppTypography.bodyMedium,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 200.ms);
  }
}
