import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/schedule.dart';

class StatusLabel extends StatelessWidget {
  const StatusLabel({super.key, required this.text, this.color = AppColors.teal});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.body(12, weight: FontWeight.w700, color: color),
    );
  }
}

class StepBar extends StatelessWidget {
  const StepBar({
    super.key,
    required this.step,
    required this.total,
    required this.name,
  });

  final int step;
  final int total;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 1; i <= total; i++) ...[
              if (i > 1) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= step ? AppColors.teal : AppColors.line,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Langkah $step dari $total · $name',
          style: AppText.body(12, weight: FontWeight.w600, color: AppColors.mute),
        ),
      ],
    );
  }
}

class ServiceMiniCard extends StatelessWidget {
  const ServiceMiniCard({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.body(14, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(subtitle, style: AppText.body(12, color: AppColors.mute)),
        ],
      ),
    );
  }
}

class SummaryRow extends StatelessWidget {
  const SummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.bold = false,
    this.color,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    // Label panjang (mis. "Isi Freon & Cek Kebocoran AC · Nama") turun baris dan dibatasi 60% lebar,
    // supaya nilai di kanan (mis. "Rp 250.000") selalu punya ruang dan tidak terpotong atau overflow.
    return LayoutBuilder(
      builder: (context, c) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: c.maxWidth * 0.6),
            child: Text(
              label,
              style: AppText.body(
                bold ? 14 : 13,
                weight: bold ? FontWeight.w700 : FontWeight.w500,
                color: bold ? AppColors.ink : AppColors.mute,
              ),
            ),
          ),
          // Nilai panjang (mis. alamat) turun baris dan rata kanan, tidak melebihi lebar kartu.
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppText.body(
                bold ? 15 : 13,
                weight: bold ? FontWeight.w800 : FontWeight.w700,
                color: color ?? AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.note,
  });

  final String label;
  final String? note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.tealSoft : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? AppColors.teal : AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                color: selected ? AppColors.teal : AppColors.lineStrong,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.body(14, weight: FontWeight.w700)),
                    if (note != null)
                      Text(note!, style: AppText.body(12, color: AppColors.mute)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MetaLine extends StatelessWidget {
  const MetaLine({super.key, required this.rating, required this.rest});

  final String rating;
  final String rest;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star_rounded, size: 15, color: AppColors.orange),
        const SizedBox(width: 3),
        Text(rating, style: AppText.body(12, weight: FontWeight.w700)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '· $rest',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(12, color: AppColors.mute),
          ),
        ),
      ],
    );
  }
}

class ReviewTile extends StatelessWidget {
  const ReviewTile({
    super.key,
    required this.name,
    required this.rating,
    required this.text,
  });

  final String name;
  final String rating;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(name, style: AppText.body(14, weight: FontWeight.w700))),
            const Icon(Icons.star_rounded, size: 15, color: AppColors.orange),
            const SizedBox(width: 3),
            Text(rating, style: AppText.body(12, weight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 4),
        Text(text, style: AppText.body(13, color: AppColors.mute, height: 1.45)),
      ],
    );
  }
}

/// Pilih tanggal lewat kalender (hari ini sampai 7 hari ke depan). Nilainya selisih hari dari hari ini.
class ScheduleDateField extends StatelessWidget {
  const ScheduleDateField({super.key, required this.dayIndex, required this.onChanged, this.enabled});

  final int dayIndex;
  final ValueChanged<int> onChanged;

  /// Tanggal yang bisa dipilih (mis. bukan hari libur dan masih ada jam kosong). Null = semua tanggal.
  final bool Function(int dayIndex)? enabled;

  static int _indexOf(DateTime d) => (DateTime(d.year, d.month, d.day).difference(dayDate(0)).inHours / 24).round();

  Future<void> _pick(BuildContext context) async {
    final ok = enabled ?? (int _) => true;
    var initial = dayIndex;
    if (!ok(initial)) {
      final firstOk = [for (var i = 0; i <= scheduleMaxDays; i++) i].where(ok);
      if (firstOk.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak ada tanggal tersedia dalam 7 hari ke depan')),
        );
        return;
      }
      initial = firstOk.first;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: dayDate(initial),
      firstDate: dayDate(0),
      lastDate: dayDate(scheduleMaxDays),
      selectableDayPredicate: (d) => ok(_indexOf(d)),
      helpText: 'Pilih tanggal kedatangan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null) return;
    onChanged(_indexOf(picked));
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _pick(context),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.lineStrong),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_month_outlined, color: AppColors.teal),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tanggal', style: AppText.body(11.5, color: AppColors.mute)),
                  Text(
                    dayIndex < 2 ? '${dayLabel(dayIndex)} · ${dateLabel(dayIndex)}' : dateLabel(dayIndex),
                    style: AppText.body(14, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const Icon(Icons.expand_more_rounded, color: AppColors.mute),
          ],
        ),
      ),
    );
  }
}

/// Pilih jam kedatangan bebas lewat jam putar. Hari ini hanya jam yang masih bisa dipesan (mengikuti jam sekarang).
class ScheduleTimeField extends StatelessWidget {
  const ScheduleTimeField({
    super.key,
    required this.dayIndex,
    required this.time,
    required this.onChanged,
    this.problemOf,
  });

  final int dayIndex;
  final TimeOfDay? time;
  final ValueChanged<TimeOfDay> onChanged;

  /// Alasan jam [start] tidak bisa dipakai (di luar jam kerja, libur, atau bentrok), atau null bila aman.
  final String? Function(DateTime start)? problemOf;

  Future<void> _pick(BuildContext context) async {
    final earliest = earliestTime(dayIndex);
    final picked = await showTimePicker(
      context: context,
      initialTime: time ?? earliest ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Pilih jam kedatangan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null || !context.mounted) return;
    String? problem;
    if (!timeAllowed(dayIndex, picked)) {
      problem = dayIndex == 0 && earliest != null
          ? 'Jam paling cepat hari ini ${timeText(earliest)}'
          : 'Pilih jam dalam 7 hari ke depan, minimal 30 menit dari sekarang';
    } else {
      problem = problemOf?.call(timeOn(dayIndex, picked));
    }
    if (problem != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
    onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _pick(context),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.lineStrong),
        ),
        child: Row(
          children: [
            const Icon(Icons.schedule_rounded, color: AppColors.teal),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Jam kedatangan', style: AppText.body(11.5, color: AppColors.mute)),
                  Text(
                    time == null ? 'Pilih jam' : timeText(time!),
                    style: AppText.body(14, weight: FontWeight.w700, color: time == null ? AppColors.mute : AppColors.ink),
                  ),
                ],
              ),
            ),
            const Icon(Icons.expand_more_rounded, color: AppColors.mute),
          ],
        ),
      ),
    );
  }
}

/// Tanggal dan jam kedatangan. Mengikuti jam perangkat: jam yang sudah lewat tidak bisa dipilih, usulan jam
/// kosong diperbarui tiap beberapa detik, dan jam terpilih yang sudah tidak berlaku dikosongkan.
class SchedulePicker extends StatefulWidget {
  const SchedulePicker({
    super.key,
    required this.dayIndex,
    required this.time,
    required this.onDay,
    required this.onTime,
    this.isBusy,
    this.problemOf,
    this.hoursOf,
    this.minutes = 60,
    this.busyLabels = const [],
  });

  final int dayIndex;
  final TimeOfDay? time;
  final ValueChanged<int> onDay;

  /// Null bila jam terpilih sudah tidak berlaku (mis. lewat karena waktu berjalan).
  final ValueChanged<TimeOfDay?> onTime;

  /// Jam yang bentrok dengan pesanan teknisi (dipakai untuk usulan jam kosong).
  final bool Function(DateTime start)? isBusy;

  /// Alasan jam [start] tidak bisa dipakai (di luar jam kerja, libur, atau bentrok), atau null bila aman.
  final String? Function(DateTime start)? problemOf;

  /// Jam kerja teknisi pada hari ke-[dayIndex]; mengembalikan null bila libur. Null = jam kerja tidak diketahui.
  final DayHours? Function(int dayIndex)? hoursOf;

  /// Lama pengerjaan (menit), dipakai agar usulan jam selesai sebelum tutup.
  final int minutes;

  /// Jam terisi teknisi pada hari terpilih, mis. "10.00–11.30".
  final List<String> busyLabels;

  @override
  State<SchedulePicker> createState() => _SchedulePickerState();
}

class _SchedulePickerState extends State<SchedulePicker> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted) return;
      final t = widget.time;
      if (t != null && !timeAllowed(widget.dayIndex, t)) widget.onTime(null);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = TimeOfDay.fromDateTime(DateTime.now());
    final earliest = earliestTime(widget.dayIndex);
    final busy = widget.isBusy ?? (DateTime _) => false;
    final hoursOf = widget.hoursOf;
    final hours = hoursOf?.call(widget.dayIndex);
    final closed = hoursOf != null && hours == null;
    final suggestions = closed ? const <TimeOfDay>[] : suggestTimes(widget.dayIndex, busy, hours: hours, minutes: widget.minutes);
    // Tanggal bisa dipilih bila teknisi buka dan masih ada jam kosong.
    bool dayOk(int i) {
      if (hoursOf == null) return true;
      final h = hoursOf(i);
      return h != null && suggestTimes(i, busy, hours: h, minutes: widget.minutes, count: 1).isNotEmpty;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScheduleDateField(dayIndex: widget.dayIndex, onChanged: widget.onDay, enabled: dayOk),
        const SizedBox(height: 10),
        ScheduleTimeField(
          dayIndex: widget.dayIndex,
          time: widget.time,
          problemOf: widget.problemOf,
          onChanged: (t) => widget.onTime(t),
        ),
        const SizedBox(height: 8),
        if (closed)
          Text(
            'Teknisi libur pada tanggal ini. Pilih tanggal lain di kalender.',
            style: AppText.body(12, color: AppColors.danger, height: 1.4),
          )
        else if (hours != null)
          Text(
            'Jam kerja teknisi ${timeText(hours.open)}–${timeText(hours.close)}.',
            style: AppText.body(12, color: AppColors.mute, height: 1.4),
          ),
        Text(
          widget.dayIndex == 0
              ? 'Sekarang ${timeText(now)}. ${earliest == null ? 'Hari ini sudah tidak ada jam tersisa, pilih tanggal lain.' : 'Pesanan hari ini paling cepat ${timeText(earliest)}.'}'
              : 'Pilih jam sesuai waktu setempat di perangkatmu.',
          style: AppText.body(12, color: AppColors.mute, height: 1.4),
        ),
        const SizedBox(height: 12),
        Text('Jam kosong terdekat', style: AppText.body(12, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (suggestions.isEmpty)
          Text('Tidak ada jam kosong di tanggal ini.', style: AppText.body(12.5, color: AppColors.mute))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in suggestions)
                ChoiceChip(
                  label: Text(timeText(t)),
                  selected: widget.time == t,
                  onSelected: (_) => widget.onTime(t),
                ),
            ],
          ),
        if (widget.busyLabels.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            'Jam terisi: ${widget.busyLabels.join(', ')}. Pilih jam lain agar tidak bertabrakan.',
            style: AppText.body(12, color: AppColors.mute, height: 1.4),
          ),
        ],
      ],
    );
  }
}

class PhotoPicker extends StatelessWidget {
  const PhotoPicker({super.key, required this.photos, required this.onChanged});

  final List<XFile> photos;
  final ValueChanged<List<XFile>> onChanged;

  Future<void> _pick(BuildContext context) async {
    try {
      final picked = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 80);
      if (picked.isEmpty) return;
      onChanged([...photos, ...picked]);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Galeri tidak bisa dibuka')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < photos.length; i++)
          Stack(
            children: [
              _Thumb(file: photos[i]),
              Positioned(
                top: 2,
                right: 2,
                child: GestureDetector(
                  onTap: () {
                    final next = [...photos]..removeAt(i);
                    onChanged(next);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                    child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        InkWell(
          onTap: () => _pick(context),
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.lineStrong),
            ),
            child: const Icon(Icons.add_a_photo_outlined, color: AppColors.teal),
          ),
        ),
      ],
    );
  }
}

class _Thumb extends StatefulWidget {
  const _Thumb({required this.file});

  final XFile file;

  @override
  State<_Thumb> createState() => _ThumbState();
}

class _ThumbState extends State<_Thumb> {
  late final Future<Uint8List> _bytes = widget.file.readAsBytes();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 72,
        height: 72,
        child: FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snap) => snap.hasData
              ? Image.memory(snap.data!, fit: BoxFit.cover)
              : Container(color: AppColors.slot),
        ),
      ),
    );
  }
}
