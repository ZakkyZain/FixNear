import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../../../core/ui/messenger.dart';
import '../../catalog/data/catalog_store.dart';
import '../../catalog/domain/models/catalog_models.dart';

/// Teknisi favorit pelanggan. Data ada di server; aplikasi hanya menyimpan salinan untuk ditampilkan.
class FavoriteStore {
  /// Id teknisi favorit (untuk menandai ikon hati).
  static final ValueNotifier<Set<String>> ids = ValueNotifier<Set<String>>({});

  /// Null selama belum berhasil dimuat dari server.
  static final ValueNotifier<List<Technician>?> technicians = ValueNotifier<List<Technician>?>(null);

  static bool _loaded = false;

  static void clear() {
    ids.value = {};
    technicians.value = null;
    _loaded = false;
  }

  /// Muat dari server. Melempar [ApiException] bila server tidak terjangkau.
  static Future<void> refresh() async {
    final data = await ApiClient.get('/favorites');
    technicians.value = [
      for (final t in data['technicians'] as List) CatalogStore.technicianFromJson(t as Map<String, dynamic>),
    ];
    ids.value = {for (final id in data['ids'] as List) '$id'};
    _loaded = true;
  }

  /// Muat sekali supaya ikon hati benar; gagal dimuat tidak mengganggu halaman.
  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      await refresh();
    } on ApiException {
      // dicoba lagi saat halaman dibuka berikutnya
    }
  }

  /// Tambah atau hapus favorit. Ikon berubah langsung dan dikembalikan bila server menolak.
  static Future<void> toggle(Technician t) async {
    final was = ids.value.contains(t.id);
    ids.value = was ? ({...ids.value}..remove(t.id)) : {...ids.value, t.id};
    try {
      if (was) {
        await ApiClient.delete('/favorites/${t.id}');
      } else {
        await ApiClient.post('/favorites/${t.id}');
      }
    } on ApiException catch (e) {
      ids.value = was ? {...ids.value, t.id} : ({...ids.value}..remove(t.id));
      showToast(e.message);
      return;
    }
    try {
      await refresh();
    } on ApiException {
      // ikon sudah benar; daftar diperbarui lain kali
    }
  }
}
