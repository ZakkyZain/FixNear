import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

const _distance = Distance();

double distanceBetween(LatLng a, LatLng b) => _distance.as(LengthUnit.Meter, a, b);

String formatDistance(int meters) {
  if (meters < 1000) return '$meters m';
  final km = (meters / 1000).toStringAsFixed(1).replaceAll('.', ',');
  return '$km km';
}

int minutesFromSeconds(int seconds) => math.max(1, (seconds / 60).ceil());

List<double> cumulativeDistances(List<LatLng> points) {
  if (points.isEmpty) return const [0.0];
  final out = <double>[0.0];
  for (var i = 1; i < points.length; i++) {
    out.add(out.last + distanceBetween(points[i - 1], points[i]));
  }
  return out;
}

LatLng pointAtDistance(List<LatLng> points, List<double> cum, double target) {
  if (points.isEmpty) return const LatLng(-7.2575, 112.7521);
  if (target <= 0 || points.length == 1) return points.first;
  if (target >= cum.last) return points.last;
  for (var i = 1; i < cum.length; i++) {
    if (cum[i] >= target) {
      final segLen = math.max(cum[i] - cum[i - 1], 0.0001);
      final t = ((target - cum[i - 1]) / segLen).clamp(0.0, 1.0);
      final lat = points[i - 1].latitude + (points[i].latitude - points[i - 1].latitude) * t;
      final lng = points[i - 1].longitude + (points[i].longitude - points[i - 1].longitude) * t;
      return LatLng(lat, lng);
    }
  }
  return points.last;
}
