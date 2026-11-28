/// Shared Map styling constants
class MapConstants {
  MapConstants._();

  static const String cleanMapStyle = '''[
    {"featureType": "poi", "stylers": [{"visibility": "off"}]},
    {"featureType": "poi.park", "stylers": [{"visibility": "simplified"}]},
    {"featureType": "transit", "stylers": [{"visibility": "off"}]}
  ]''';
}
