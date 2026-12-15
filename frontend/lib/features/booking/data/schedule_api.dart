import 'package:flutter/material.dart' show TimeOfDay;

import '../../../core/api/api_client.dart';
import '../../../core/utils/schedule.dart';

/// Satu rentang jam yang sudah terisi pesanan teknisi.
class BusyWindow {
  const BusyWindow(this.start, this.end);

  final DateTime start;
  final DateTime end;
}

/// Jam kerja seorang teknisi pada satu hari dalam seminggu (1 = Senin ... 7 = Minggu).
class WorkDay {
  const WorkDay(this.weekday, this.open, this.opensAt, this.closesAt);

  final int weekday;
  final bool open;
  final TimeOfDay opensAt;
  final TimeOfDay closesAt;
}

TimeOfDay parseClock(String hhmm) {
  final p = hhmm.split(':');
  return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
}

/// Jam kerja, hari libur, dan jam terisi seorang teknisi (`GET /technicians/{id}/schedule`).
class TechSchedule {
  const TechSchedule({required this.gapMinutes, required this.busy, this.workDays = const [], this.daysOff = const {}});

  factory TechSchedule.fromJson(Map<String, dynamic> j) => TechSchedule(
        gapMinutes: (j['gap_minutes'] as num).toInt(),
        workDays: [
          for (final w in (j['work_hours'] as List? ?? const []))
            WorkDay(
              (w['weekday'] as num).toInt(),
              w['open'] as bool,
              parseClock(w['opens_at'] as String),
              parseClock(w['closes_at'] as String),
            ),
        ],
        daysOff: {for (final d in (j['days_off'] as List? ?? const [])) '$d'},
        busy: [
          for (final w in j['busy'] as List) BusyWindow(fromServerClock(w['start'] as String), fromServerClock(w['end'] as String)),
        ],
      );

  /// Jeda minimal antar pesanan (perjalanan ke lokasi berikutnya).
  final int gapMinutes;
  final List<BusyWindow> busy;

  /// Jam kerja mingguan; kosong bila server tidak mengirimnya (dianggap buka terus).
  final List<WorkDay> workDays;

  /// Tanggal libur khusus, format "2026-12-25".
  final Set<String> daysOff;

  /// Jam buka-tutup pada tanggal [day], atau null bila teknisi libur (hari mingguan tutup atau libur khusus).
  DayHours? hoursOn(DateTime day) {
    final key = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    if (daysOff.contains(key)) return null;
    if (workDays.isEmpty) return const DayHours(TimeOfDay(hour: 0, minute: 0), TimeOfDay(hour: 23, minute: 59));
    final w = workDays.where((d) => d.weekday == day.weekday).firstOrNull;
    return (w == null || !w.open) ? null : DayHours(w.opensAt, w.closesAt);
  }

  /// Alasan pekerjaan yang mulai di [start] selama [minutes] menit di luar jam kerja, atau null bila aman.
  String? hoursProblem(DateTime start, int minutes) {
    final h = hoursOn(start);
    if (h == null) return 'Teknisi libur pada tanggal itu. Pilih tanggal lain.';
    final open = DateTime(start.year, start.month, start.day, h.open.hour, h.open.minute);
    final close = DateTime(start.year, start.month, start.day, h.close.hour, h.close.minute);
    if (start.isBefore(open) || start.add(Duration(minutes: minutes)).isAfter(close)) {
      return 'Di luar jam kerja teknisi (${timeText(h.open)}–${timeText(h.close)}). Pilih jam lain.';
    }
    return null;
  }

  /// Pekerjaan yang mulai di [start] dan berlangsung [minutes] menit bertabrakan dengan jam terisi (termasuk jeda).
  bool conflicts(DateTime start, int minutes) {
    final end = start.add(Duration(minutes: minutes));
    final gap = Duration(minutes: gapMinutes);
    return busy.any((w) => start.isBefore(w.end.add(gap)) && w.start.isBefore(end.add(gap)));
  }

  /// Jam terisi pada tanggal [day], mis. ["10.00–11.30"]. Rentang yang melewati tengah malam dipotong di batas hari.
  List<String> busyOn(DateTime day) {
    final from = DateTime(day.year, day.month, day.day);
    final to = from.add(const Duration(days: 1));
    String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';
    return [
      for (final w in busy)
        if (w.start.isBefore(to) && w.end.isAfter(from))
          '${w.start.isBefore(from) ? '00.00' : hm(w.start)}–${w.end.isAfter(to) ? '24.00' : hm(w.end)}',
    ];
  }
}

class ScheduleApi {
  /// Melempar [ApiException] bila server tidak terjangkau.
  /// [ignoreOrder]: kode pesanan yang diabaikan (saat pelanggan mengubah jadwal pesanannya sendiri).
  static Future<TechSchedule> of(String techId, {String? ignoreOrder}) async => TechSchedule.fromJson(
        await ApiClient.get('/technicians/$techId/schedule', query: {if (ignoreOrder != null) 'ignore': ignoreOrder}),
      );
}
