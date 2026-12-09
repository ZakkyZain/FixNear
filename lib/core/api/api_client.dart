import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../features/auth/data/auth_service.dart';
import '../config/app_config.dart';

/// Galat dari server atau jaringan, dengan pesan yang siap ditampilkan.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.errors = const {}});

  final String message;
  final int? statusCode;
  final Map<String, String> errors;

  @override
  String toString() => message;
}

/// Klien HTTP tipis untuk backend FixNear. Token login diambil dari [AuthSession].
class ApiClient {
  static Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  static Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) =>
      _send('POST', path, body: body ?? const {});

  static Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? body}) =>
      _send('PUT', path, body: body ?? const {});

  static Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  /// Unggah beberapa foto sebagai `photos[]` (maks. 2 MB per foto, dicek server).
  static Future<Map<String, dynamic>> postPhotos(String path, List<XFile> files) async {
    final parts = <http.MultipartFile>[];
    for (final f in files) {
      parts.add(http.MultipartFile.fromBytes('photos[]', await f.readAsBytes(), filename: f.name));
    }
    return _send('POST', path, files: parts);
  }

  /// Gagal jaringan sesaat (server lokal sibuk/lambat) dicoba sekali lagi, khusus GET yang aman diulang.
  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    List<http.MultipartFile>? files,
  }) async {
    try {
      return await _sendOnce(method, path, body: body, query: query, files: files);
    } on ApiException catch (e) {
      if (method != 'GET' || e.statusCode != null) rethrow;
      return _sendOnce(method, path, body: body, query: query, files: files);
    }
  }

  static Future<Map<String, dynamic>> _sendOnce(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    List<http.MultipartFile>? files,
  }) async {
    final http.Response res;
    try {
      var uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
      if (query != null && query.isNotEmpty) uri = uri.replace(queryParameters: query);

      final http.BaseRequest req;
      if (files != null) {
        req = http.MultipartRequest(method, uri)..files.addAll(files);
      } else {
        final r = http.Request(method, uri);
        if (body != null) {
          r.headers['Content-Type'] = 'application/json';
          r.body = jsonEncode(body);
        }
        req = r;
      }
      final token = AuthSession.token;
      if (token != null) req.headers['Authorization'] = 'Bearer $token';

      final streamed = await req.send().timeout(Duration(seconds: files != null ? 40 : 20));
      res = await http.Response.fromStream(streamed);
    } catch (_) {
      throw const ApiException('Tidak dapat terhubung ke server. Periksa alamat server dan koneksi.');
    }

    final Map<String, dynamic> data;
    try {
      data = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Respons server tidak valid (HTTP ${res.statusCode})', statusCode: res.statusCode);
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    final raw = data['errors'];
    final errors = raw is Map ? raw.map((k, v) => MapEntry('$k', '$v')) : <String, String>{};
    // Pesan umum "Data belum valid" diganti alasan pertama yang sebenarnya dari server.
    final message = errors.isNotEmpty ? errors.values.first : (data['message'] as String? ?? 'Terjadi kesalahan');
    throw ApiException(message, statusCode: res.statusCode, errors: errors);
  }
}
