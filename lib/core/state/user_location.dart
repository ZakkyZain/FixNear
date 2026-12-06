import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../features/tracking/domain/models/place.dart';

final ValueNotifier<PickedPlace> userLocation = ValueNotifier<PickedPlace>(
  const PickedPlace(
    position: LatLng(-7.2756, 112.7416),
    address: 'Jl. Diponegoro No. 45, Wonokromo, Surabaya',
    area: 'Surabaya Selatan',
  ),
);
