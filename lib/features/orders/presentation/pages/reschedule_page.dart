import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/schedule.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../domain/models/order.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/ui/messenger.dart';
import '../../data/order_api.dart';
import '../../../booking/data/schedule_api.dart';
import '../../../catalog/data/catalog_store.dart';

class ReschedulePage extends StatefulWidget {
  const ReschedulePage({super.key, required this.orderId});

  final String orderId;

  @override
  State<ReschedulePage> createState() => _ReschedulePageState();
}

class _ReschedulePageState extends State<ReschedulePage> {
  int _day = 1;
  TimeOfDay? _time;

  bool _busy = false;

  /// Jam terisi teknisi pesanan ini (tanpa pesanan ini sendiri); null selama belum termuat atau belum ada teknisi.
  TechSchedule? _schedule;

  @override
  void initState() {
    super.initState();
    final order = OrderStore.find(widget.orderId);
    if (order != null && order.technician.id.isNotEmpty) {
      ScheduleApi.of(order.technician.id, ignoreOrder: order.id).then((s) {
        if (mounted) setState(() => _schedule = s);
      }).catchError((_) {});
    }
  }

  /// Lama pengerjaan pesanan (estimasi layanan x unit), dengan cadangan 60 menit per unit.
  int _minutes(OrderRecord o) {
    final match = CatalogStore.services.value.where((s) => s.name == o.serviceName);
    final per = match.isEmpty ? 60 : (match.first.minutes < 15 ? 15 : match.first.minutes);
    return per * o.units;
  }

  bool _busyAt(OrderRecord o, DateTime start) => _schedule?.conflicts(start, _minutes(o)) ?? false;

  /// Alasan jam [start] tidak bisa dipakai teknisi (libur, di luar jam kerja, atau bentrok), atau null bila aman.
  String? _problemAt(OrderRecord o, DateTime start) {
    final s = _schedule;
    if (s == null) return null;
    return s.hoursProblem(start, _minutes(o)) ??
        (s.conflicts(start, _minutes(o)) ? 'Jam ${timeText(TimeOfDay.fromDateTime(start))} bentrok dengan pesanan teknisi. Pilih jam lain.' : null);
  }

  Future<void> _save(OrderRecord order) async {
    final time = _time;
    if (time == null) {
      showToast('Pilih jam kedatangan yang baru');
      return;
    }
    if (!timeAllowed(_day, time)) {
      showToast('Jam yang dipilih sudah lewat atau kurang dari 30 menit lagi. Pilih jam lain.');
      return;
    }
    final problem = _problemAt(order, timeOn(_day, time));
    if (problem != null) {
      showToast(problem);
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    final when = timeOn(_day, time);
    try {
      await OrderApi.reschedule(order.id, when);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showToast(e.message);
      return;
    }
    if (!mounted) return;
    showToast('Jadwal diubah.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final order = OrderStore.find(widget.orderId);
    if (order == null) return const Scaffold(body: SizedBox.shrink());
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(
        child: Row(
          children: [
            Expanded(child: OutlineAppButton(label: 'Batal', onPressed: () => Navigator.of(context).pop())),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: PrimaryButton(label: _busy ? 'Memproses…' : 'Simpan perubahan', onPressed: _busy ? null : () => _save(order))),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Ubah jadwal'),
            const SizedBox(height: 20),
            AppCard(
              color: AppColors.bg,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Jadwal saat ini', style: AppText.body(12, color: AppColors.mute)),
                  const SizedBox(height: 2),
                  Text(order.scheduleLabel, style: AppText.body(14, weight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Pilih tanggal dan jam baru', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            SchedulePicker(
              dayIndex: _day,
              time: _time,
              isBusy: (start) => _busyAt(order, start),
              problemOf: (start) => _problemAt(order, start),
              hoursOf: _schedule == null ? null : (i) => _schedule?.hoursOn(dayDate(i)),
              minutes: _minutes(order),
              busyLabels: _schedule?.busyOn(dayDate(_day)) ?? const [],
              onDay: (i) => setState(() {
                _day = i;
                final t = _time;
                if (t != null && (!timeAllowed(i, t) || _busyAt(order, timeOn(i, t)))) _time = null;
              }),
              onTime: (t) => setState(() => _time = t),
            ),
            const SizedBox(height: 16),
            Text(
              'Jam yang tidak tersedia ditampilkan redup. Ketentuan perubahan jadwal (batas waktu dan jumlah perubahan) mengikuti kebijakan FixNear.',
              style: AppText.body(12, color: AppColors.mute, height: 1.45),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 20, color: AppColors.teal),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Teknisi akan menerima pemberitahuan dan perlu menyetujui jadwal baru.',
                      style: AppText.body(13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
