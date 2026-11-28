import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridex/core/constants/map_constants.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/core/router/app_router.dart';
import 'package:ridex/core/widgets/common_widgets.dart';
import 'package:ridex/data/models/ride_models.dart';
import 'package:ridex/data/providers/ride_providers.dart';
import 'package:flutter_animate/flutter_animate.dart';

class DriverRideScreen extends ConsumerStatefulWidget {
  const DriverRideScreen({super.key});

  @override
  ConsumerState<DriverRideScreen> createState() => _DriverRideScreenState();
}

class _DriverRideScreenState extends ConsumerState<DriverRideScreen> {
  void _handleRideCompleted() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(rideProvider.notifier).reset();
      context.go(AppRoutes.home);
    });
  }
  @override
  Widget build(BuildContext context) {
    final ride = ref.watch(rideProvider);
    final screenHeight = MediaQuery.of(context).size.height;

    if (ride == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('No active ride'),
              const SizedBox(height: 16),
              RidexButton(
                label: 'Back to Home',
                width: 200,
                onPressed: () {
                  if (context.mounted) {
                    context.go(AppRoutes.home);
                  }
                },
              ),
            ],
          ),
        ),
      );
    }

    // Listen for completion
    ref.listen<RideModel?>(rideProvider, (prev, next) {
      if (next?.status == RideStatus.completed) {
        _handleRideCompleted();
      }
    });

    return Scaffold(
      body: Stack(
        children: [
          // Map
          SizedBox(
            height: screenHeight * 0.5,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: ride.driverLocation ?? ride.pickup.latLng,
                zoom: 14,
              ),
              style: MapConstants.cleanMapStyle,
              markers: _buildMarkers(ride),
              polylines: ride.routePolyline.isNotEmpty
                  ? {
                      Polyline(
                        polylineId: const PolylineId('route'),
                        points: ride.routePolyline,
                        color: AppColors.routePolyline,
                        width: 5,
                      ),
                    }
                  : {},
              myLocationEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
            ),
          ),

          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.card,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => context.go(AppRoutes.driverHome),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.chipRadius,
                      boxShadow: AppShadows.card,
                    ),
                    child: Text(
                      'Driver Mode',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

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
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Status
                      _buildDriverStatus(ride),
                      const SizedBox(height: AppSpacing.lg),

                      // Rider info
                      RidexCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Rider', style: AppTypography.labelMedium),
                            const SizedBox(height: AppSpacing.sm),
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
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    ride.pickup.address,
                                    style: AppTypography.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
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
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    ride.dropoff.address,
                                    style: AppTypography.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Fare: ${ride.fare.formattedTotal}',
                              style: AppTypography.titleSmall.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      // Action buttons
                      _buildDriverActions(ride),
                    ],
                  ),
                ),
              ),
            ).animate().slideY(begin: 0.3, end: 0, duration: 500.ms),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverStatus(RideModel ride) {
    String statusText;
    IconData statusIcon;
    Color statusColor;

    switch (ride.status) {
      case RideStatus.driverEnRoute:
        statusText =
            'Heading to pickup • ${ride.driverEtaToPickup?.toStringAsFixed(0) ?? "?"} min';
        statusIcon = Icons.navigation_rounded;
        statusColor = AppColors.info;
      case RideStatus.driverArrived:
        statusText = 'Arrived at pickup point';
        statusIcon = Icons.check_circle_rounded;
        statusColor = AppColors.success;
      case RideStatus.rideInProgress:
        statusText = 'Ride in progress';
        statusIcon = Icons.directions_car_rounded;
        statusColor = AppColors.primary;
      default:
        statusText = 'Waiting...';
        statusIcon = Icons.hourglass_empty;
        statusColor = AppColors.textTertiary;
    }

    return Row(
      children: [
        StatusBadge(
          label: statusText,
          color: statusColor,
          icon: statusIcon,
        ),
        const Spacer(),
        if (ride.driverDistanceToPickup != null &&
            ride.status == RideStatus.driverEnRoute)
          Text(
            '${(ride.driverDistanceToPickup! / 1000).toStringAsFixed(1)} km',
            style: AppTypography.titleSmall,
          ),
      ],
    );
  }

  Widget _buildDriverActions(RideModel ride) {
    switch (ride.status) {
      case RideStatus.driverEnRoute:
        return Column(
          children: [
            RidexButton(
              label: 'Advance Position →',
              icon: Icons.fast_forward_rounded,
              onPressed: () {
                ref.read(rideProvider.notifier).advanceDriverPosition();
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Tap to simulate driving toward pickup',
              style: AppTypography.bodySmall,
            ),
          ],
        );

      case RideStatus.driverArrived:
        return Column(
          children: [
            Text(
              'Waiting for rider to start the ride...',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            RidexButton(
              label: 'Start Ride',
              icon: Icons.play_arrow_rounded,
              onPressed: () {
                ref.read(rideProvider.notifier).startRide();
              },
            ),
          ],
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
            RidexButton(
              label: 'Complete Ride',
              icon: Icons.check_circle_rounded,
              onPressed: () {
                ref.read(rideProvider.notifier).completeRide();
              },
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Set<Marker> _buildMarkers(RideModel ride) {
    final markers = <Marker>{};

    markers.add(Marker(
      markerId: const MarkerId('pickup'),
      position: ride.pickup.latLng,
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      infoWindow: InfoWindow(title: 'Pickup', snippet: ride.pickup.address),
    ));

    markers.add(Marker(
      markerId: const MarkerId('dropoff'),
      position: ride.dropoff.latLng,
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
    ));

    if (ride.driverLocation != null) {
      markers.add(Marker(
        markerId: const MarkerId('driver'),
        position: ride.driverLocation!,
        icon:
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: const InfoWindow(title: 'You (Driver)'),
      ));
    }

    return markers;
  }
}
