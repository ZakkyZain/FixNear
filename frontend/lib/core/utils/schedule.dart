import 'package:flutter/material.dart' show TimeOfDay;

/// Batas hari ke depan yang boleh dipilih (sama dengan aturan server: maksimal 7 hari).
const scheduleMaxDays = 7;

/// Jadwal paling cepat dari sekarang (menit), sama dengan aturan server.
const scheduleLeadMinutes = 30;

/// Server memakai jam WIB (UTC+7). Jam yang dipilih mengikuti jam perangkat, lalu diubah ke WIB saat dikirim.
const _serverOffset = Duration(hours: 7);

const _dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// Jam perangkat -> teks untuk server, mis. "2026-12-12 15:00" (WIB).
String scheduleParam(DateTime local) {
  final t = local.toUtc().add(_serverOffset);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
}

/// Teks jam dari server (WIB) -> jam perangkat.
DateTime fromServerClock(String s) => DateTime.parse('${s.replaceFirst(' ', 'T')}:00+07:00').toLocal();

/// Tanggal (tanpa jam) hari ke-[dayIndex] dari hari ini, menurut jam perangkat.
DateTime dayDate(int dayIndex) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + dayIndex);
}

/// Waktu lengkap untuk jam [t] pada hari ke-[dayIndex].
DateTime timeOn(int dayIndex, TimeOfDay t) {
  final d = dayDate(dayIndex);
  return DateTime(d.year, d.month, d.day, t.hour, t.minute);
}

/// Jam [t] boleh dipilih: minimal 30 menit dari sekarang dan maksimal 7 hari ke depan (aturan server).
bool timeAllowed(int dayIndex, TimeOfDay t) {
  final at = timeOn(dayIndex, t);
  final now = DateTime.now();
  return !at.isBefore(now.add(const Duration(minutes: scheduleLeadMinutes))) &&
      !at.isAfter(now.add(const Duration(days: scheduleMaxDays)));
}

/// Jam paling awal yang bisa dipilih pada hari itu, dibulatkan ke atas per 5 menit.
/// Hari ini mengikuti jam sekarang; hari lain mulai 09.00. Null bila hari ini sudah tidak ada jam tersisa.
TimeOfDay? earliestTime(int dayIndex) {
  if (dayIndex > 0) return const TimeOfDay(hour: 9, minute: 0);
  final now = DateTime.now().add(const Duration(minutes: scheduleLeadMinutes));
  final extra = (5 - now.minute % 5) % 5;
  final t = DateTime(now.year, now.month, now.day, now.hour, now.minute).add(Duration(minutes: extra));
  if (t.day != DateTime.now().day) return null;
  return TimeOfDay(hour: t.hour, minute: t.minute);
}

/// Jam buka dan tutup seorang teknisi pada satu hari.
class DayHours {
  const DayHours(this.open, this.close);

  final TimeOfDay open;
  final TimeOfDay close;
}

int _minutesOf(TimeOfDay t) => t.hour * 60 + t.minute;

/// Usulan jam kosong pada hari itu (kelipatan 30 menit) yang tidak bentrok menurut [busy].
/// Bila [hours] ada, hanya jam kerja yang dipakai dan pekerjaan sepanjang [minutes] harus selesai sebelum tutup.
List<TimeOfDay> suggestTimes(
  int dayIndex,
  bool Function(DateTime start) busy, {
  DayHours? hours,
  int minutes = 60,
  int count = 6,
}) {
  final first = earliestTime(dayIndex);
  if (first == null) return const [];
  var from = _minutesOf(first);
  var last = 21 * 60;
  if (hours != null) {
    if (_minutesOf(hours.open) > from) from = _minutesOf(hours.open);
    last = _minutesOf(hours.close) - minutes;
  }
  from = (from + 29) ~/ 30 * 30; // naik ke kelipatan 30 menit berikutnya
  final out = <TimeOfDay>[];
  for (var m = from; m <= last && out.length < count; m += 30) {
    final t = TimeOfDay(hour: m ~/ 60, minute: m % 60);
    if (timeAllowed(dayIndex, t) && !busy(timeOn(dayIndex, t))) out.add(t);
  }
  return out;
}

/// "14.30"
String timeText(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

/// "Sen, 14 Des 2026"
String dateText(DateTime d) => '${_dayNames[d.weekday - 1]}, ${d.day} ${_monthNames[d.month - 1]} ${d.year}';

/// "Sen, 14 Des"
String dateLabel(int dayIndex) {
  final d = dayDate(dayIndex);
  return '${_dayNames[d.weekday - 1]}, ${d.day} ${_monthNames[d.month - 1]}';
}

/// "Hari ini", "Besok", atau "Sen, 14 Des".
String dayLabel(int dayIndex) => switch (dayIndex) {
      0 => 'Hari ini',
      1 => 'Besok',
      _ => dateLabel(dayIndex),
    };

String scheduleText(int dayIndex, TimeOfDay t) => '${dayLabel(dayIndex)}, ${timeText(t)}';
