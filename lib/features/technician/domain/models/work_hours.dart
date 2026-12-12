import 'package:flutter/material.dart' show TimeOfDay;

const weekdayNames = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

TimeOfDay _parse(String hhmm) {
  final p = hhmm.split(':');
  return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
}

String clockText(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Jam kerja teknisi pada satu hari dalam seminggu (1 = Senin ... 7 = Minggu).
class WorkDayRow {
  WorkDayRow({required this.weekday, required this.open, required this.opensAt, required this.closesAt});

  factory WorkDayRow.fromJson(Map<String, dynamic> j) => WorkDayRow(
        weekday: (j['weekday'] as num).toInt(),
        open: j['is_open'] as bool,
        opensAt: _parse(j['opens_at'] as String),
        closesAt: _parse(j['closes_at'] as String),
      );

  final int weekday;
  bool open;
  TimeOfDay opensAt;
  TimeOfDay closesAt;

  String get name => weekdayNames[weekday - 1];

  /// Jam tutup harus setelah jam buka bila hari itu buka.
  bool get valid => !open || (closesAt.hour * 60 + closesAt.minute) > (opensAt.hour * 60 + opensAt.minute);

  Map<String, dynamic> toJson() => {
        'weekday': weekday,
        'is_open': open,
        'opens_at': clockText(opensAt),
        'closes_at': clockText(closesAt),
      };
}

/// Hari libur khusus teknisi (cuti, hari raya).
class DayOffRow {
  const DayOffRow(this.date, this.note);

  final String date; // "2026-12-25"
  final String? note;

  DateTime get day {
    final p = date.split('-');
    return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }
}

class WorkHoursData {
  const WorkHoursData({required this.hours, required this.daysOff});

  factory WorkHoursData.fromJson(Map<String, dynamic> j) => WorkHoursData(
        hours: [for (final h in j['hours'] as List) WorkDayRow.fromJson(h as Map<String, dynamic>)],
        daysOff: [for (final d in j['days_off'] as List) DayOffRow(d['date'] as String, d['note'] as String?)],
      );

  final List<WorkDayRow> hours;
  final List<DayOffRow> daysOff;
}
