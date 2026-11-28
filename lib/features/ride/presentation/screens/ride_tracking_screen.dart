import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/core/router/app_router.dart';
import 'package:ridex/core/widgets/common_widgets.dart';
import 'package:ridex/core/widgets/isolated_map_view.dart';
import 'package:ridex/data/models/ride_models.dart';
import 'package:ridex/data/providers/ride_providers.dart';
import 'package:ridex/features/ride/presentation/widgets/driver_info_card.dart';
import 'package:ridex/features/ride/presentation/widgets/ride_status_panel.dart';
import 'package:ridex/features/alarm/presentation/widgets/alarm_overlay.dart';
import 'package:flutter_animate/flutter_animate.dart';

class RideTrackingScreen extends ConsumerStatefulWidget {
  const RideTrackingScreen({super.key});

  @override
  ConsumerState<RideTrackingScreen> createState() => _RideTrackingScreenState();
}

class _RideTrackingScreenState extends ConsumerState<RideTrackingScreen> {
  final GlobalKey<IsolatedMapViewState> _mapKey = GlobalKey<IsolatedMapViewState>();

  void _handleRideCompleted() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.go(AppRoutes.receipt);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ride = ref.watch(rideProvider);
    final alarmFired = ref.watch(alarmFiredProvider);

    // Listen for ride completion
    ref.listen<RideModel?>(rideProvider, (prev, next) {
      if (next?.status == RideStatus.completed) {
        _handleRideCompleted();
      }
    });

    if (ride == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // Isolated hardware-accelerated map with animated driver marker
          Positioned.fill(
            child: IsolatedMapView(
              key: _mapKey,
              initialCenter: ride.driverLocation ?? ride.pickup.latLng,
              initialZoom: 14,
              pickup: ride.pickup,
              dropoff: ride.dropoff,
              driverLocation: ride.driverLocation,
              driverInfo: ride.driver,
              routePolyline: ride.routePolyline,
              onMapCreated: (_) {
                _fitToAllMarkers(ride);
              },
            ),
          ),

          // Top bar
          _buildTopBar(context, ride),

          // Bottom panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.bottomSheetRadius,
                boxShadow: AppShadows.bottomSheet,
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.lg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.divider,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      RideStatusPanel(ride: ride),
                      const SizedBox(height: AppSpacing.lg),

                      if (ride.driver != null) ...[
                        DriverInfoCard(
                          driver: ride.driver!,
                          tier: ride.vehicleTier,
                        ).animate().fadeIn(duration: 400.ms),
                        const SizedBox(height: AppSpacing.lg),
                      ],

                      _buildActionButtons(ride),
                    ],
                  ),
                ),
              ),
            ).animate().slideY(begin: 0.3, end: 0, duration: 500.ms, curve: Curves.easeOutCubic),
          ),

          // Alarm overlay
          if (alarmFired) const AlarmOverlay(),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, RideModel ride) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            if (ride.driverEtaToPickup != null &&
                ride.status == RideStatus.driverEnRoute)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.chipRadius,
                  boxShadow: AppShadows.elevated,
                ),
                child: Row(
                  children: [
                    const PulsingDot(color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      '${ride.driverEtaToPickup!.toStringAsFixed(0)} min away',
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 300.ms),

            const Spacer(),

            if (ride.driverLocation != null)
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: AppShadows.card,
                ),
                child: IconButton(
                  icon: const Icon(Icons.my_location_rounded,
                      color: AppColors.primary),
                  onPressed: () {
                    if (ride.driverLocation != null) {
                      _mapKey.currentState?.animateTo(ride.driverLocation!, zoom: 15);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(RideModel ride) {
    switch (ride.status) {
      case RideStatus.searching:
        return RidexButton(
          label: 'Cancel Search',
          backgroundColor: AppColors.error,
          onPressed: () {
            ref.read(rideProvider.notifier).cancelRide();
            if (context.mounted) {
              context.go(AppRoutes.home);
            }
          },
        );

      case RideStatus.driverEnRoute:
        return Row(
          children: [
            Expanded(
              child: RidexButton(
                label: 'Cancel Ride',
                isOutlined: true,
                backgroundColor: AppColors.error,
                onPressed: () {
                  ref.read(rideProvider.notifier).cancelRide();
                  if (context.mounted) {
                    context.go(AppRoutes.home);
                  }
                },
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: RidexButton(
                label: 'Call Driver',
                icon: Icons.phone_rounded,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          'Calling ${ride.driver?.name ?? "driver"}...'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ),
          ],
        );

      case RideStatus.driverArrived:
        return RidexButton(
          label: 'Start Ride',
          icon: Icons.play_arrow_rounded,
          onPressed: () {
            ref.read(rideProvider.notifier).startRide();
          },
        );

      case RideStatus.rideInProgress:
        return Column(
          children: [
            const LinearProgressIndicator(
              backgroundColor: AppColors.surfaceVariant,
              valueColor:
                  AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Ride in progress...', style: AppTypography.bodyMedium),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  void _fitToAllMarkers(RideModel ride) {
    final points = <LatLng>[ride.pickup.latLng, ride.dropoff.latLng];
    if (ride.driverLocation != null) points.add(ride.driverLocation!);

    _mapKey.currentState?.fitBounds(points, padding: 80.0);
  }
}
