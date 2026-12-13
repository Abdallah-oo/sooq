import 'package:latlong2/latlong.dart';

abstract final class MapConfig {
  static const LatLng defaultCenter = LatLng(30.0444, 31.2357);
  static const double defaultZoom = 15;
  static const double locatedZoom = 17;
  static const double minZoom = 4;
  static const double maxZoom = 19;
  static const String tileUrlTemplate = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String userAgentPackageName = 'com.abdallah.sooq';
  static const String nominatimBaseUrl = 'https://nominatim.openstreetmap.org';
  static const String userAgent = 'Sooq/1.0 ($userAgentPackageName)';
  static const Duration reverseGeocodeDebounce = Duration(milliseconds: 700);
}
