class AppConfig {
  static const packageName = 'id.fixnear.app';
  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const nominatimHost = 'nominatim.openstreetmap.org';
  static const headers = <String, String>{
    'User-Agent': '$packageName (contact@fixnear.id)',
  };
}
