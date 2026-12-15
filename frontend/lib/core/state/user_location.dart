import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../features/tracking/domain/models/place.dart';

/// Lokasi awal sebelum pelanggan memilih/menyimpan alamat.
const defaultUserLocation = PickedPlace(
  position: LatLng(-7.2756, 112.7416),
  address: 'Jl. Diponegoro No. 45, Wonokromo, Surabaya',
  area: 'Surabaya Selatan',
);

final ValueNotifier<PickedPlace> userLocation = ValueNotifier<PickedPlace>(defaultUserLocation);
