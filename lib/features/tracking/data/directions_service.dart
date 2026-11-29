import 'package:latlong2/latlong.dart';

import '../../../core/utils/geo.dart';

class RouteInfo {
  const RouteInfo({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    this.estimated = true,
  });

  final List<LatLng> points;
  final int distanceMeters;
  final int durationSeconds;
  final bool estimated;
}

class DirectionsService {
  static Future<RouteInfo> route(LatLng start, LatLng end) async {
    final pts = <LatLng>[start, end];
    final dist = distanceBetween(start, end).round();
    final seconds = ((dist / 1000.0) / 25.0 * 3600).round();
    return RouteInfo(points: pts, distanceMeters: dist, durationSeconds: seconds, estimated: true);
  }
}
