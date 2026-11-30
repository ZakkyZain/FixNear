class AppConfig {
  static const packageName = 'id.fixnear.app';
  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const nominatimHost = 'nominatim.openstreetmap.org';

  /// Alamat backend. Ganti saat menjalankan, misalnya emulator Android:
  ///   flutter run --dart-define=API_URL=http://10.0.2.2:8000
  static const apiBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:8000',
  );
  static const osrmHost = 'router.project-osrm.org';
  static const headers = <String, String>{
    'User-Agent': '$packageName (contact@fixnear.id)',
  };
}
