import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  static const packageName = 'id.fixnear.app';
  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const nominatimHost = 'nominatim.openstreetmap.org';

  /// Alamat awal bila belum pernah diatur di aplikasi (backend Laravel: semua rute berawalan /api).
  /// Bisa diganti saat build:
  ///   flutter run --dart-define=API_URL=http://10.0.2.2:8000/api
  static const defaultApiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:8000/api',
  );

  static const _prefsKey = 'api_base_url';

  /// Alamat backend yang dipakai. Tersimpan di perangkat dan bisa diubah dari layar login
  /// (ketuk logo 5 kali), jadi tidak tertanam di APK.
  static String apiBaseUrl = defaultApiUrl;

  static Future<void> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_prefsKey);
      if (saved != null && saved.isNotEmpty) apiBaseUrl = saved;
    } catch (_) {
      // pakai alamat bawaan
    }
  }

  /// Rapikan input pengguna: tambah http:// bila lupa, buang garis miring di ujung, dan tambah
  /// /api bila alamat tidak punya path (mis. "192.168.1.10:8000" -> "http://192.168.1.10:8000/api").
  static String normalizeUrl(String input) {
    var v = input.trim();
    if (v.isEmpty) return v;
    if (!v.startsWith('http://') && !v.startsWith('https://')) v = 'http://$v';
    while (v.endsWith('/')) {
      v = v.substring(0, v.length - 1);
    }
    final uri = Uri.tryParse(v);
    if (uri != null && uri.path.isEmpty) v = '$v/api';
    return v;
  }

  static Future<void> saveApiBaseUrl(String url) async {
    apiBaseUrl = normalizeUrl(url);
    try {
      await (await SharedPreferences.getInstance()).setString(_prefsKey, apiBaseUrl);
    } catch (_) {
      // tetap dipakai selama aplikasi berjalan
    }
  }

  static const osrmHost = 'router.project-osrm.org';
  static const headers = <String, String>{
    'User-Agent': '$packageName (contact@fixnear.id)',
  };
}
