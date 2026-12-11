import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../../tracking/domain/models/place.dart';
import '../domain/models/saved_address.dart';

class AddressStore {
  /// Null selama belum berhasil dimuat dari server.
  static final ValueNotifier<List<SavedAddress>?> addresses = ValueNotifier<List<SavedAddress>?>(null);

  static void clear() => addresses.value = null;

  /// Muat alamat. Melempar [ApiException] bila server tidak terjangkau.
  static Future<void> refresh() async {
    final data = await ApiClient.get('/addresses');
    addresses.value = [for (final a in data['addresses'] as List) SavedAddress.fromJson(a as Map<String, dynamic>)];
  }

  /// Tambah ([id] kosong) atau ubah alamat, lalu muat ulang daftar.
  static Future<void> save({
    int? id,
    required String label,
    required PickedPlace place,
    required String landmark,
    required bool isDefault,
  }) async {
    final body = {
      'label': label,
      'address': place.address,
      'landmark': landmark,
      'latitude': place.position.latitude,
      'longitude': place.position.longitude,
      'is_default': isDefault,
    };
    id == null ? await ApiClient.post('/addresses', body: body) : await ApiClient.put('/addresses/$id', body: body);
    await refresh();
  }

  static Future<void> makeDefault(SavedAddress a) =>
      save(id: a.id, label: a.label, place: a.toPlace(), landmark: a.landmark, isDefault: true);

  static Future<void> remove(int id) async {
    await ApiClient.delete('/addresses/$id');
    await refresh();
  }
}
