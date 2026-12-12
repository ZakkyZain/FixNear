import '../../../core/api/api_client.dart';
import '../domain/models/work_hours.dart';

/// Jam kerja dan hari libur teknisi. Semua fungsi melempar [ApiException] bila gagal.
class WorkHoursApi {
  static Future<WorkHoursData> load() async => WorkHoursData.fromJson(await ApiClient.get('/work-hours'));

  static Future<WorkHoursData> save(List<WorkDayRow> rows) async => WorkHoursData.fromJson(
        await ApiClient.put('/work-hours', body: {'hours': [for (final r in rows) r.toJson()]}),
      );

  static Future<WorkHoursData> addDayOff(DateTime day, {String? note}) async {
    String two(int n) => n.toString().padLeft(2, '0');
    return WorkHoursData.fromJson(
      await ApiClient.post('/days-off', body: {'date': '${day.year}-${two(day.month)}-${two(day.day)}', if (note != null) 'note': note}),
    );
  }

  static Future<WorkHoursData> removeDayOff(String date) async =>
      WorkHoursData.fromJson(await ApiClient.delete('/days-off/$date'));
}
