import 'package:latlong2/latlong.dart';

class PickedPlace {
  const PickedPlace({
    required this.position,
    required this.address,
    this.area,
  });

  final LatLng position;
  final String address;
  final String? area;
}
