import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Central configuration for Ridex app
class AppConfig {
  AppConfig._();

  /// Whether the app is running in mock/simulation mode
  static bool get isMockMode =>
      dotenv.env['APP_MODE']?.toLowerCase() == 'mock';

  /// Google Maps API Key
  static String get googleMapsApiKey =>
      dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  /// Google Routes API Key
  static String get googleRoutesApiKey =>
      dotenv.env['GOOGLE_ROUTES_API_KEY'] ?? '';

  /// Google Places API Key
  static String get googlePlacesApiKey =>
      dotenv.env['GOOGLE_PLACES_API_KEY'] ?? '';

  /// Default map location (Dhaka, Bangladesh)
  static const double defaultLat = 23.8103;
  static const double defaultLng = 90.4125;

  /// Map zoom levels
  static const double defaultZoom = 15.0;
  static const double routeZoom = 13.0;

  /// Simulation speed multiplier (1.0 = normal, 2.0 = 2x speed)
  static const double simulationSpeedMultiplier = 2.0;

  /// Driver update interval in milliseconds
  static const int driverUpdateIntervalMs = 1500;
}
