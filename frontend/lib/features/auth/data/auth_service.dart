import 'dart:convert';
import 'dart:typed_data';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/app_config.dart';
import '../../../core/state/live_sync.dart';
import '../../../core/state/user_location.dart';
import '../../tracking/domain/models/place.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    required this.whatsapp,
    required this.status,
    this.photoUrl,
    this.defaultPayment,
  });

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
        id: j['id'] as int,
        role: j['role'] as String,
        name: j['name'] as String,
        email: j['email'] as String,
        whatsapp: j['whatsapp'] as String,
        status: j['status'] as String,
        photoUrl: j['photo_url'] as String?,
        defaultPayment: j['default_payment'] as String?,
      );

  final int id;
  final String role;
  final String name;
  final String email;
  final String whatsapp;
  final String status;
  final String? photoUrl;

  /// Metode bayar bawaan yang dipilih di menu Akun (null = belum dipilih).
  final String? defaultPayment;

  bool get isTechnician => role == 'technician';
}

class TechnicianProfile {
  const TechnicianProfile({
    required this.businessName,
    required this.category,
    required this.description,
    required this.rateFrom,
    required this.address,
    required this.area,
    this.latitude,
    this.longitude,
    this.online = true,
  });

  factory TechnicianProfile.fromJson(Map<String, dynamic> j) => TechnicianProfile(
        businessName: j['business_name'] as String,
        category: j['category'] as String,
        description: j['description'] as String,
        rateFrom: j['rate_from'] as int,
        address: j['address'] as String,
        area: j['area'] as String,
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        online: j['online'] as bool? ?? true,
      );

  final String businessName;
  final String category;
  final String description;
  final int rateFrom;
  final String address;
  final String area;

  /// Titik lokasi usaha (null kalau belum tersimpan).
  final double? latitude;
  final double? longitude;
  final bool online;
}

/// Galat dari server atau jaringan, dengan pesan yang siap ditampilkan.
class AuthException implements Exception {
  const AuthException(this.message, [this.errors = const {}]);

  final String message;

  /// Pesan per field dari validasi server, misalnya {'email': 'Email sudah terdaftar'}.
  final Map<String, String> errors;

  @override
  String toString() => message;
}

/// Sesi login yang aktif. Disimpan di memori, hilang saat app ditutup.
/// Notifier dipakai supaya layar yang menampilkan nama/foto ikut berubah setelah edit profil.
class AuthSession {
  static final userNotifier = ValueNotifier<AuthUser?>(null);
  static final technicianNotifier = ValueNotifier<TechnicianProfile?>(null);
  static String? token;

  static AuthUser? get user => userNotifier.value;
  static set user(AuthUser? value) => userNotifier.value = value;

  static TechnicianProfile? get technician => technicianNotifier.value;
}

class AuthService {
  static const _tokenKey = 'auth_token';

  static Future<void> _saveToken(String? token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      token == null ? await prefs.remove(_tokenKey) : await prefs.setString(_tokenKey, token);
    } catch (_) {
      // sesi tetap jalan; hanya tidak bertahan setelah aplikasi dimuat ulang
    }
  }

  /// Pulihkan sesi dari token tersimpan (mis. setelah refresh). Null bila belum login, token
  /// sudah tidak berlaku, atau server tidak terjangkau (token dipertahankan untuk dicoba lagi).
  static Future<AuthUser?> restoreSession() async {
    String? saved;
    try {
      saved = (await SharedPreferences.getInstance()).getString(_tokenKey);
    } catch (_) {
      return null;
    }
    if (saved == null || saved.isEmpty) return null;
    AuthSession.token = saved;
    try {
      final user = _applyMe(await ApiClient.get('/me'));
      LiveSync.start(technician: user.isTechnician);
      return user;
    } on ApiException catch (e) {
      AuthSession.token = null;
      if (e.statusCode == 401) await _saveToken(null);
      return null;
    }
  }

  static Future<AuthUser> login(String email, String password) async {
    final data = await _send('POST', '/login', body: {'email': email, 'password': password}, attempts: 2);
    return _startSessionWithProfile(data);
  }

  // Client ID tipe Web. Diisi saat build: --dart-define=GOOGLE_CLIENT_ID=xxx.apps.googleusercontent.com
  static const _googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
  // Android mengenali aplikasi dari package + SHA-1, jadi clientId hanya untuk web.
  static final _google = GoogleSignIn(clientId: kIsWeb ? _googleClientId : null, scopes: const ['email', 'profile']);

  /// Null kalau pengguna menutup jendela pilihan akun.
  static Future<AuthUser?> loginWithGoogle() async {
    if (kIsWeb && _googleClientId.isEmpty) throw const AuthException('GOOGLE_CLIENT_ID belum diisi');
    final String? token;
    try {
      final account = await _google.signIn();
      if (account == null) return null;
      token = (await account.authentication).accessToken;
    } catch (e) {
      throw AuthException('Login Google gagal ($e)');
    }
    final data = await _send('POST', '/login/google', body: {'access_token': token});
    return _startSessionWithProfile(data);
  }

  static Future<AuthUser> registerCustomer({
    required String name,
    required String email,
    required String whatsapp,
    required String password,
  }) async {
    final data = await _send('POST', '/register/customer', body: {
      'name': name,
      'email': email,
      'whatsapp': whatsapp,
      'password': password,
    });
    return _startSession(data);
  }

  static Future<AuthUser> registerTechnician({
    required String name,
    required String email,
    required String whatsapp,
    required String password,
    required String businessName,
    required String category,
    required String description,
    required String rateFrom,
    required String address,
    required String area,
    required double latitude,
    required double longitude,
  }) async {
    final data = await _send('POST', '/register/technician', body: {
      'name': name,
      'email': email,
      'whatsapp': whatsapp,
      'password': password,
      'business_name': businessName,
      'category': category,
      'description': description,
      'rate_from': rateFrom,
      'address': address,
      'area': area,
      'latitude': latitude,
      'longitude': longitude,
    });
    return _startSessionWithProfile(data);
  }

  /// Keluar: hentikan sinkronisasi, kosongkan data sesi dan token.
  static void logout() {
    // Cabut token di server (hasil diabaikan); dipanggil sebelum token lokal dihapus.
    ApiClient.post('/logout').catchError((_) => <String, dynamic>{});
    LiveSync.stop();
    // Supaya login berikutnya bisa memilih akun Google lain.
    _google.signOut().then((_) {}, onError: (_) {});
    AuthSession.token = null;
    _saveToken(null);
    AuthSession.technicianNotifier.value = null;
    AuthSession.user = null;
    userLocation.value = defaultUserLocation;
  }

  /// Ambil data terbaru user yang login (dan profil usaha untuk teknisi).
  static Future<AuthUser> fetchMe() async {
    // Lewat ApiClient (GET tanpa body), sama seperti pemanggilan lain yang terbukti jalan di browser.
    try {
      return _applyMe(await ApiClient.get('/me'));
    } on ApiException catch (e) {
      throw AuthException(e.message);
    }
  }

  /// Simpan alamat "Teknisi datang ke" pelanggan di server supaya tidak hilang saat login ulang.
  static Future<void> saveLocation(PickedPlace place) async {
    try {
      await ApiClient.put('/me/location', body: {
        'address': place.address,
        'area': place.area,
        'latitude': place.position.latitude,
        'longitude': place.position.longitude,
      });
    } on ApiException {
      // alamat tetap dipakai di aplikasi; tersimpan saat dipilih lagi
    }
  }

  /// Ubah profil. Kolom usaha (businessName dst.) hanya dikirim untuk teknisi.
  static Future<AuthUser> updateProfile({
    required String name,
    required String whatsapp,
    String? businessName,
    String? category,
    String? description,
    String? rateFrom,
    String? address,
    String? area,
    double? latitude,
    double? longitude,
  }) async {
    final data = await _send('PUT', '/me', auth: true, body: {
      'name': name,
      'whatsapp': whatsapp,
      if (businessName != null) 'business_name': businessName,
      if (category != null) 'category': category,
      if (description != null) 'description': description,
      if (rateFrom != null) 'rate_from': rateFrom,
      if (address != null) 'address': address,
      if (area != null) 'area': area,
      if (latitude != null && longitude != null) ...{'latitude': latitude, 'longitude': longitude},
    });
    return _applyMe(data);
  }

  /// Simpan metode bayar bawaan pelanggan.
  static Future<AuthUser> setDefaultPayment(String method) async {
    final data = await _send('PUT', '/me/payment', auth: true, body: {'method': method});
    return _applyMe(data);
  }

  /// Unggah foto profil (JPG/PNG/WebP, maksimal 2 MB).
  static Future<AuthUser> uploadPhoto(Uint8List bytes, String filename) async {
    final data = await _send('POST', '/me/photo', auth: true, photo: bytes, photoName: filename);
    return _applyMe(data);
  }

  static Future<AuthUser> deletePhoto() async {
    final data = await _send('DELETE', '/me/photo', auth: true);
    return _applyMe(data);
  }

  /// Mulai sesi; untuk teknisi, profil usaha ikut dimuat karena dipakai di halaman akun.
  /// Gagal memuatnya tidak menghalangi masuk (dimuat ulang saat halaman edit profil dibuka).
  static Future<AuthUser> _startSessionWithProfile(Map<String, dynamic> data) async {
    final user = _startSession(data);
    try {
      await fetchMe();
    } on AuthException {
      // diabaikan
    }
    return user;
  }

  static AuthUser _startSession(Map<String, dynamic> data) {
    AuthSession.technicianNotifier.value = null;
    final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    AuthSession.user = user;
    AuthSession.token = data['token'] as String;
    _saveToken(AuthSession.token);
    LiveSync.start(technician: user.isTechnician);
    return user;
  }

  static AuthUser _applyMe(Map<String, dynamic> data) {
    final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    AuthSession.user = user;
    final loc = data['location'];
    if (loc is Map<String, dynamic>) {
      userLocation.value = PickedPlace(
        position: LatLng((loc['latitude'] as num).toDouble(), (loc['longitude'] as num).toDouble()),
        address: loc['address'] as String,
        area: loc['area'] as String?,
      );
    }
    final tech = data['technician'];
    if (tech is Map<String, dynamic>) {
      AuthSession.technicianNotifier.value = TechnicianProfile.fromJson(tech);
    }
    return user;
  }

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
    Uint8List? photo,
    String? photoName,
    int attempts = 1,
  }) async {
    http.Response? response;
    var attempt = 0;
    while (true) {
      attempt++;
    try {
      final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
      final http.BaseRequest req;
      if (photo != null) {
        req = http.MultipartRequest(method, uri)
          ..files.add(http.MultipartFile.fromBytes('photo', photo, filename: photoName ?? 'foto'));
      } else {
        req = http.Request(method, uri)
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode(body ?? const {});
      }
      if (auth) req.headers['Authorization'] = 'Bearer ${AuthSession.token}';
      final streamed = await req.send().timeout(Duration(seconds: photo != null ? 30 : 20));
      response = await http.Response.fromStream(streamed);
      break;
    } catch (_) {
      if (attempt < attempts) continue;
      throw const AuthException('Tidak dapat terhubung ke server. Pastikan backend sudah menyala.');
    }
    }
    final res = response;

    final Map<String, dynamic> data;
    try {
      data = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw AuthException('Respons server tidak valid (HTTP ${res.statusCode})');
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    final raw = data['errors'];
    throw AuthException(
      data['message'] as String? ?? 'Terjadi kesalahan',
      raw is Map ? raw.map((k, v) => MapEntry('$k', '$v')) : const {},
    );
  }
}
