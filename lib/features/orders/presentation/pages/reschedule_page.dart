import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/schedule.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../domain/models/order.dart';

class ReschedulePage extends StatefulWidget {
  const ReschedulePage({super.key, required this.orderId});

  final String orderId;

  @override
  State<ReschedulePage> createState() => _ReschedulePageState();
}

class _ReschedulePageState extends State<ReschedulePage> {
  int _day = 1;
  int? _slot;

  void _save(OrderRecord order) {
    final slot = _slot;
    if (slot == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih jam kedatangan yang baru')));
      return;
    }
    order.scheduleLabel = scheduleText(_day, slot);
    OrderStore.changed();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Jadwal diubah. Menunggu persetujuan teknisi.')),
    );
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
            Expanded(flex: 2, child: PrimaryButton(label: 'Simpan perubahan', onPressed: () => _save(order))),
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
              slotIndex: _slot,
              onDay: (i) => setState(() {
                _day = i;
                final s = _slot;
                if (s != null && slotDisabled(i, s)) _slot = null;
              }),
              onSlot: (i) => setState(() => _slot = i),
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
