import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridex/core/config/app_config.dart';
import 'package:ridex/core/constants/map_constants.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/core/router/app_router.dart';
import 'package:ridex/core/widgets/common_widgets.dart';
import 'package:ridex/data/models/ride_models.dart';
import 'package:ridex/data/providers/ride_providers.dart';
import 'package:ridex/features/booking/presentation/widgets/vehicle_tier_card.dart';
import 'package:flutter_animate/flutter_animate.dart';

class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  GoogleMapController? _mapController;
  bool _isRequesting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fitMapToRoute();
    });
  }

  void _fitMapToRoute() {
    final polyline = ref.read(routePolylineProvider);
    if (polyline.isEmpty || _mapController == null) return;

    double minLat = polyline.first.latitude;
    double maxLat = polyline.first.latitude;
    double minLng = polyline.first.longitude;
    double maxLng = polyline.first.longitude;

    for (final point in polyline) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat - 0.005, minLng - 0.005),
          northeast: LatLng(maxLat + 0.005, maxLng + 0.005),
        ),
        80,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pickup = ref.watch(pickupLocationProvider);
    final dropoff = ref.watch(dropoffLocationProvider);
    final polyline = ref.watch(routePolylineProvider);
    final fares = ref.watch(fareEstimatesProvider);
    final selectedTier = ref.watch(selectedVehicleTierProvider);
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Stack(
        children: [
          // Map with route
          SizedBox(
            height: screenHeight * 0.45,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: pickup?.latLng ??
                    const LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
                zoom: AppConfig.routeZoom,
              ),
              style: MapConstants.cleanMapStyle,
              onMapCreated: (controller) {
                _mapController = controller;
                Future.delayed(const Duration(milliseconds: 500), _fitMapToRoute);
              },
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              compassEnabled: false,
              markers: _buildMarkers(pickup, dropoff),
              polylines: _buildPolylines(polyline),
            ),
          ),

          // Back button
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: AppSpacing.lg,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppShadows.card,
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => context.go(AppRoutes.home),
              ),
            ),
          ),

          // Bottom booking panel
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
                    AppSpacing.xl, AppSpacing.xxl, AppSpacing.xl, AppSpacing.lg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                      const SizedBox(height: AppSpacing.xl),

                      _buildRouteSummary(pickup, dropoff, fares, selectedTier),
                      const SizedBox(height: AppSpacing.xl),

                      Text('Choose your ride',
                          style: AppTypography.titleMedium),
                      const SizedBox(height: AppSpacing.md),

                      SizedBox(
                        height: 110,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: VehicleTier.values.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: AppSpacing.md),
                          itemBuilder: (context, index) {
                            final tier = VehicleTier.values[index];
                            final fare = fares[tier];
                            return VehicleTierCard(
                              tier: tier,
                              fare: fare,
                              isSelected: tier == selectedTier,
                              onTap: () => ref
                                  .read(selectedVehicleTierProvider.notifier)
                                  .state = tier,
                            );
                          },
                        ),
                      ).animate().fadeIn(delay: 200.ms, duration: 400.ms),

                      const SizedBox(height: AppSpacing.xl),

                      RidexButton(
                        label: _isRequesting
                            ? 'Finding driver...'
                            : 'Confirm ${selectedTier.displayName} • ${fares[selectedTier]?.formattedTotal ?? ''}',
                        isLoading: _isRequesting,
                        onPressed: fares.isNotEmpty ? _requestRide : null,
                      ).animate().fadeIn(delay: 300.ms, duration: 400.ms),
                    ],
                  ),
                ),
              ),
            ).animate().slideY(begin: 0.3, end: 0, duration: 500.ms, curve: Curves.easeOutCubic),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteSummary(
    LocationPoint? pickup,
    LocationPoint? dropoff,
    Map<VehicleTier, FareEstimate> fares,
    VehicleTier selectedTier,
  ) {
    final fare = fares[selectedTier];
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.pickupMarker,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pickup?.address ?? 'Pickup',
                      style: AppTypography.bodySmall
                          .copyWith(color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 3),
                child: Container(width: 2, height: 16, color: AppColors.divider),
              ),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.dropoffMarker,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      dropoff?.address ?? 'Destination',
                      style: AppTypography.bodySmall
                          .copyWith(color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        if (fare != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(fare.formattedDistance, style: AppTypography.labelMedium),
              Text(fare.formattedDuration, style: AppTypography.bodySmall),
            ],
          ),
      ],
    ).animate().fadeIn(duration: 300.ms);
  }

  Set<Marker> _buildMarkers(LocationPoint? pickup, LocationPoint? dropoff) {
    final markers = <Marker>{};

    if (pickup != null) {
      markers.add(Marker(
        markerId: const MarkerId('pickup'),
        position: pickup.latLng,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: InfoWindow(title: 'Pickup', snippet: pickup.address),
      ));
    }

    if (dropoff != null) {
      markers.add(Marker(
        markerId: const MarkerId('dropoff'),
        position: dropoff.latLng,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: InfoWindow(title: 'Drop-off', snippet: dropoff.address),
      ));
    }

    return markers;
  }

  Set<Polyline> _buildPolylines(List<LatLng> polyline) {
    if (polyline.isEmpty) return {};

    return {
      Polyline(
        polylineId: const PolylineId('route'),
        points: polyline,
        color: AppColors.routePolyline,
        width: 5,
        geodesic: true,
      ),
    };
  }

  Future<void> _requestRide() async {
    setState(() => _isRequesting = true);

    await ref.read(rideProvider.notifier).requestRide();

    if (mounted) {
      setState(() => _isRequesting = false);
      context.go(AppRoutes.rideTracking);
    }
  }
}
