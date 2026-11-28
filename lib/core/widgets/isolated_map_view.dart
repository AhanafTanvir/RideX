import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridex/core/config/app_config.dart';
import 'package:ridex/core/constants/map_constants.dart';
import 'package:ridex/core/services/location_and_routes_service.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/data/models/ride_models.dart';

/// Full-screen hardware-accelerated isolated Google Map widget
/// Encapsulates its own state and animation controller to prevent unnecessary parent rebuilds.
class IsolatedMapView extends StatefulWidget {
  final LatLng initialCenter;
  final double initialZoom;
  final LocationPoint? pickup;
  final LocationPoint? dropoff;
  final LatLng? driverLocation;
  final DriverInfo? driverInfo;
  final List<LatLng> routePolyline;
  final void Function(GoogleMapController controller)? onMapCreated;
  final bool showTraffic;

  const IsolatedMapView({
    super.key,
    required this.initialCenter,
    this.initialZoom = AppConfig.defaultZoom,
    this.pickup,
    this.dropoff,
    this.driverLocation,
    this.driverInfo,
    this.routePolyline = const [],
    this.onMapCreated,
    this.showTraffic = false,
  });

  @override
  State<IsolatedMapView> createState() => IsolatedMapViewState();
}

class IsolatedMapViewState extends State<IsolatedMapView>
    with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  late AnimationController _animationController;
  LatLng? _previousDriverPos;
  LatLng? _targetDriverPos;
  double _driverBearing = 0.0;

  @override
  void initState() {
    super.initState();
    _targetDriverPos = widget.driverLocation;
    _previousDriverPos = widget.driverLocation;

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
  }

  @override
  void didUpdateWidget(covariant IsolatedMapView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.driverLocation != null &&
        widget.driverLocation != _targetDriverPos) {
      _previousDriverPos = _targetDriverPos ?? widget.driverLocation;
      _targetDriverPos = widget.driverLocation;

      if (_previousDriverPos != null && _targetDriverPos != null) {
        _driverBearing = LocationAndRoutesService.calculateBearing(
          _previousDriverPos!,
          _targetDriverPos!,
        );
      }

      _animationController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void animateTo(LatLng position, {double? zoom}) {
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(position, zoom ?? AppConfig.defaultZoom),
    );
  }

  void fitBounds(List<LatLng> points, {double padding = 80.0}) {
    if (points.isEmpty || _mapController == null) return;
    if (points.length == 1) {
      animateTo(points.first);
      return;
    }

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat - 0.006, minLng - 0.006),
          northeast: LatLng(maxLat + 0.006, maxLng + 0.006),
        ),
        padding,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, _) {
        final currentDriverPos = _computeInterpolatedPosition();
        final markers = _buildMarkers(currentDriverPos);
        final polylines = _buildPolylines();

        return GoogleMap(
          initialCameraPosition: CameraPosition(
            target: widget.initialCenter,
            zoom: widget.initialZoom,
          ),
          style: MapConstants.cleanMapStyle,
          onMapCreated: (controller) {
            _mapController = controller;
            widget.onMapCreated?.call(controller);
          },
          markers: markers,
          polylines: polylines,
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
          compassEnabled: false,
          trafficEnabled: widget.showTraffic,
        );
      },
    );
  }

  LatLng? _computeInterpolatedPosition() {
    if (_previousDriverPos == null) return _targetDriverPos;
    if (_targetDriverPos == null) return _previousDriverPos;

    final progress = _animationController.value;
    final lat = _previousDriverPos!.latitude +
        (_targetDriverPos!.latitude - _previousDriverPos!.latitude) * progress;
    final lng = _previousDriverPos!.longitude +
        (_targetDriverPos!.longitude - _previousDriverPos!.longitude) * progress;

    return LatLng(lat, lng);
  }

  Set<Marker> _buildMarkers(LatLng? driverPos) {
    final markers = <Marker>{};

    if (widget.pickup != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('pickup_marker'),
          position: widget.pickup!.latLng,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: InfoWindow(
            title: 'Pickup Point',
            snippet: widget.pickup!.address,
          ),
        ),
      );
    }

    if (widget.dropoff != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('dropoff_marker'),
          position: widget.dropoff!.latLng,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: 'Destination',
            snippet: widget.dropoff!.address,
          ),
        ),
      );
    }

    if (driverPos != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('driver_marker'),
          position: driverPos,
          rotation: _driverBearing,
          flat: true,
          anchor: const Offset(0.5, 0.5),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(
            title: widget.driverInfo?.name ?? 'Driver',
            snippet: widget.driverInfo?.vehiclePlate ?? '',
          ),
        ),
      );
    }

    return markers;
  }

  Set<Polyline> _buildPolylines() {
    if (widget.routePolyline.isEmpty) return {};

    return {
      Polyline(
        polylineId: const PolylineId('primary_route'),
        points: widget.routePolyline,
        color: AppColors.routePolyline,
        width: 5,
        geodesic: true,
        jointType: JointType.round,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
      ),
    };
  }
}
