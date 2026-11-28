import 'dart:async';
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
import 'package:ridex/features/home/presentation/widgets/location_card.dart';
import 'package:ridex/features/home/presentation/widgets/quick_actions.dart';
import 'package:ridex/features/home/presentation/widgets/role_switcher.dart';
import 'package:flutter_animate/flutter_animate.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  GoogleMapController? _mapController;
  final Completer<GoogleMapController> _controllerCompleter = Completer();

  @override
  Widget build(BuildContext context) {
    final currentLocation = ref.watch(currentLocationProvider);
    final appRole = ref.watch(appRoleProvider);
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Stack(
        children: [
          // Map background (top portion)
          SizedBox(
            height: screenHeight * 0.55,
            child: _buildMap(currentLocation),
          ),

          // Gradient overlay
          Positioned(
            top: screenHeight * 0.4,
            left: 0,
            right: 0,
            height: screenHeight * 0.15,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background.withValues(alpha: 0.0),
                    AppColors.background,
                  ],
                ),
              ),
            ),
          ),

          // Top bar with role switcher
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  // Menu button
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.card,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.menu_rounded),
                      onPressed: () => context.push(AppRoutes.profile),
                    ),
                  ),
                  const Spacer(),
                  // Role switcher
                  const RoleSwitcher(),
                  const Spacer(),
                  // Alarm settings
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.card,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.notifications_active_outlined),
                      onPressed: () =>
                          context.push(AppRoutes.alarmSettings),
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 500.ms).slideY(begin: -0.3, end: 0),
            ),
          ),

          // Bottom sheet content
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: AppRadius.bottomSheetRadius,
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xxl,
                    AppSpacing.xl,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Greeting
                      Text(
                        appRole == AppRole.rider
                            ? 'Where to? 👋'
                            : 'Ready to drive? 🚗',
                        style: AppTypography.headlineLarge,
                      ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
                      const SizedBox(height: AppSpacing.lg),

                      // Location card
                      if (appRole == AppRole.rider) ...[
                        const LocationCard()
                            .animate()
                            .fadeIn(delay: 300.ms, duration: 400.ms)
                            .slideY(begin: 0.2, end: 0),
                        const SizedBox(height: AppSpacing.xl),

                        // Quick actions
                        const QuickActions()
                            .animate()
                            .fadeIn(delay: 400.ms, duration: 400.ms)
                            .slideY(begin: 0.2, end: 0),
                      ] else ...[
                        // Driver mode: show go online button
                        _buildDriverPanel(),
                      ],

                      const SizedBox(height: AppSpacing.lg),

                      // Mock mode indicator
                      if (AppConfig.isMockMode)
                        const Center(
                          child: StatusBadge(
                            label: 'Simulation Mode',
                            color: AppColors.accent,
                            icon: Icons.science_outlined,
                          ),
                        ).animate().fadeIn(delay: 500.ms),
                    ],
                  ),
                ),
              ),
            ).animate().slideY(begin: 0.3, end: 0, duration: 500.ms, curve: Curves.easeOutCubic),
          ),

          // My location button
          Positioned(
            right: AppSpacing.lg,
            top: screenHeight * 0.42,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppShadows.card,
              ),
              child: IconButton(
                icon: const Icon(Icons.my_location_rounded,
                    color: AppColors.primary),
                onPressed: _animateToCurrentLocation,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(LocationPoint? currentLocation) {
    final initialPos = currentLocation != null
        ? LatLng(currentLocation.lat, currentLocation.lng)
        : const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: initialPos,
        zoom: AppConfig.defaultZoom,
      ),
      style: MapConstants.cleanMapStyle,
      onMapCreated: (controller) {
        _mapController = controller;
        if (!_controllerCompleter.isCompleted) {
          _controllerCompleter.complete(controller);
        }
      },
      myLocationEnabled: !AppConfig.isMockMode,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      compassEnabled: false,
      markers: currentLocation != null && AppConfig.isMockMode
          ? {
              Marker(
                markerId: const MarkerId('current'),
                position: LatLng(currentLocation.lat, currentLocation.lng),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure),
                infoWindow: const InfoWindow(title: 'You are here'),
              ),
            }
          : {},
    );
  }



  void _animateToCurrentLocation() {
    final location = ref.read(currentLocationProvider);
    if (location != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(location.lat, location.lng),
          AppConfig.defaultZoom,
        ),
      );
    }
  }

  Widget _buildDriverPanel() {
    return Column(
      children: [
        RidexCard(
          child: Column(
            children: [
              const Icon(
                Icons.local_taxi_rounded,
                size: 48,
                color: AppColors.primary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'You\'re offline',
                style: AppTypography.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Go online to receive ride requests',
                style: AppTypography.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.xl),
              RidexButton(
                label: 'Go Online',
                icon: Icons.power_settings_new_rounded,
                onPressed: () => context.push(AppRoutes.driverHome),
              ),
            ],
          ),
        ),
      ],
    ).animate().fadeIn(delay: 300.ms, duration: 400.ms);
  }
}
