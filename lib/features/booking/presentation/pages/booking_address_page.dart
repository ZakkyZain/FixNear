import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/utils/schedule.dart';
import '../../data/schedule_api.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/map_preview.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../address/data/address_store.dart';
import '../../../address/domain/models/saved_address.dart';
import '../../../tracking/domain/models/place.dart';
import '../../../tracking/presentation/pages/location_picker_page.dart';
import '../../domain/models/booking_draft.dart';
import 'booking_problem_page.dart';

class BookingAddressPage extends StatefulWidget {
  const BookingAddressPage({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingAddressPage> createState() => _BookingAddressPageState();
}

class _BookingAddressPageState extends State<BookingAddressPage> {
  late final _landmark = TextEditingController(text: widget.draft.landmark);

  BookingDraft get d => widget.draft;

  /// Jam terisi teknisi pilihan; null selama belum termuat (server tetap memeriksa saat pesanan dikirim).
  TechSchedule? _schedule;

  @override
  void initState() {
    super.initState();
    final t = d.chosenTech;
    if (t != null) {
      ScheduleApi.of(t.id).then((s) {
        if (!mounted) return;
        setState(() {
          _schedule = s;
          _jumpToOpenDay();
        });
      }).catchError((_) {});
    }
  }

  int get _minutes => (d.service.minutes < 15 ? 15 : d.service.minutes) * d.units;

  bool _busyAt(DateTime start) => _schedule?.conflicts(start, _minutes) ?? false;

  /// Alasan jam [start] tidak bisa dipakai teknisi (libur, di luar jam kerja, atau bentrok), atau null bila aman.
  String? _problemAt(DateTime start) {
    final s = _schedule;
    if (s == null) return null;
    return s.hoursProblem(start, _minutes) ??
        (s.conflicts(start, _minutes) ? 'Jam ${timeText(TimeOfDay.fromDateTime(start))} bentrok dengan pesanan teknisi. Pilih jam lain.' : null);
  }

  /// Bila hari yang terpilih libur atau penuh, pindah ke tanggal terdekat yang masih ada jam kosong.
  void _jumpToOpenDay() {
    final s = _schedule;
    if (s == null || d.time != null) return;
    bool open(int i) {
      final h = s.hoursOn(dayDate(i));
      return h != null && suggestTimes(i, _busyAt, hours: h, minutes: _minutes, count: 1).isNotEmpty;
    }

    if (open(d.dayIndex)) return;
    for (var i = 0; i <= scheduleMaxDays; i++) {
      if (open(i)) {
        d.dayIndex = i;
        return;
      }
    }
  }

  @override
  void dispose() {
    _landmark.dispose();
    super.dispose();
  }

  Future<void> _pickAddress() async {
    final place = await Navigator.of(context).push<PickedPlace>(
      MaterialPageRoute(
        builder: (_) => LocationPickerPage(title: 'Teknisi datang ke', initial: d.address.position),
      ),
    );
    if (place != null && mounted) setState(() => d.address = place);
  }

  /// Isi alamat dan patokan dari alamat tersimpan di menu Akun.
  Future<void> _pickSaved() async {
    if (AddressStore.addresses.value == null) {
      try {
        await AddressStore.refresh();
      } on ApiException catch (e) {
        showToast(e.message);
        return;
      }
    }
    final list = AddressStore.addresses.value ?? const <SavedAddress>[];
    if (!mounted) return;
    if (list.isEmpty) {
      showToast('Belum ada alamat tersimpan. Tambahkan dari menu Akun.');
      return;
    }
    final picked = await showModalBottomSheet<SavedAddress>(
      context: context,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            for (final a in list)
              ListTile(
                leading: const Icon(Icons.location_on_outlined, color: AppColors.teal),
                title: Text(a.isDefault ? '${a.label} · Utama' : a.label, style: AppText.body(14, weight: FontWeight.w700)),
                subtitle: Text(a.address, maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () => Navigator.pop(ctx, a),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        d.address = picked.toPlace();
        _landmark.text = picked.landmark;
      });
    }
  }

  void _next() {
    final time = d.time;
    if (!d.asap && time == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih jam kedatangan teknisi')),
      );
      return;
    }
    // Peringatan lebih awal; server tetap memeriksa lagi saat pesanan dikirim.
    final String? warning;
    if (d.asap) {
      warning = _problemAt(DateTime.now()) == null
          ? null
          : 'Teknisi belum bisa menerima pesanan sekarang (libur, di luar jam kerja, atau sedang ada pesanan). Pilih "Jadwalkan".';
    } else if (!timeAllowed(d.dayIndex, time!)) {
      warning = 'Jam yang dipilih sudah lewat atau kurang dari 30 menit lagi. Pilih jam lain.';
    } else {
      warning = _problemAt(timeOn(d.dayIndex, time));
    }
    if (warning != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(warning)));
      return;
    }
    d.landmark = _landmark.text.trim();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookingProblemPage(draft: d)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(child: PrimaryButton(label: 'Lanjut', onPressed: _next)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Pesan layanan'),
            const SizedBox(height: 16),
            const StepBar(step: 1, total: 3, name: 'Alamat & jadwal'),
            const SizedBox(height: 16),
            ServiceMiniCard(
              title: d.service.name,
              subtitle: '${d.package.label} · ${rupiah(d.unitPrice)}',
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: Text('Alamat layanan', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2))),
                TextButton(
                  onPressed: _pickSaved,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.tealDark,
                    textStyle: AppText.body(13, weight: FontWeight.w700),
                  ),
                  child: const Text('Alamat tersimpan'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, color: AppColors.teal),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      d.address.address,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(13, weight: FontWeight.w600, height: 1.4),
                    ),
                  ),
                  TextButton(
                    onPressed: _pickAddress,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.tealDark,
                      minimumSize: const Size(44, 44),
                      textStyle: AppText.body(13, weight: FontWeight.w700),
                    ),
                    child: const Text('Ubah'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            MapPreview(position: d.address.position, height: 112, onTap: _pickAddress),
            const SizedBox(height: 16),
            AppField(
              label: 'Patokan atau catatan alamat',
              hint: 'Contoh: pagar hijau, lantai 2',
              icon: Icons.sticky_note_2_outlined,
              controller: _landmark,
            ),
            const SizedBox(height: 24),
            Text('Kapan teknisi datang?', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: d.asap
                      ? PrimaryButton(label: 'Secepatnya', height: 44, onPressed: () {})
                      : OutlineAppButton(
                          label: 'Secepatnya',
                          height: 44,
                          onPressed: () => setState(() => d.asap = true),
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: !d.asap
                      ? PrimaryButton(label: 'Jadwalkan', height: 44, onPressed: () {})
                      : OutlineAppButton(
                          label: 'Jadwalkan',
                          height: 44,
                          onPressed: () => setState(() => d.asap = false),
                        ),
                ),
              ],
            ),
            if (!d.asap) ...[
              const SizedBox(height: 16),
              SchedulePicker(
                dayIndex: d.dayIndex,
                time: d.time,
                isBusy: _busyAt,
                problemOf: _problemAt,
                hoursOf: _schedule == null ? null : (i) => _schedule?.hoursOn(dayDate(i)),
                minutes: _minutes,
                busyLabels: _schedule?.busyOn(dayDate(d.dayIndex)) ?? const [],
                onDay: (i) => setState(() {
                  d.dayIndex = i;
                  final t = d.time;
                  if (t != null && (!timeAllowed(i, t) || _busyAt(timeOn(i, t)))) d.time = null;
                }),
                onTime: (t) => setState(() => d.time = t),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
