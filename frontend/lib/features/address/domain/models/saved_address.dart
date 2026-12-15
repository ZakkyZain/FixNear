import 'package:latlong2/latlong.dart';

import '../../../tracking/domain/models/place.dart';

/// Alamat tersimpan pelanggan (`GET /addresses`).
class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.address,
    required this.landmark,
    required this.latitude,
    required this.longitude,
    required this.isDefault,
  });

  factory SavedAddress.fromJson(Map<String, dynamic> j) => SavedAddress(
        id: (j['id'] as num).toInt(),
        label: j['label'] as String,
        address: j['address'] as String,
        landmark: j['landmark'] as String? ?? '',
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        isDefault: j['is_default'] as bool? ?? false,
      );

  final int id;
  final String label;
  final String address;
  final String landmark;
  final double latitude;
  final double longitude;
  final bool isDefault;

  PickedPlace toPlace() => PickedPlace(position: LatLng(latitude, longitude), address: address);
}
