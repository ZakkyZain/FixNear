import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../data/order_api.dart';
import '../../domain/models/order.dart';

class WarrantyPage extends StatefulWidget {
  const WarrantyPage({super.key, required this.orderId});

  final String orderId;

  @override
  State<WarrantyPage> createState() => _WarrantyPageState();
}

class _WarrantyPageState extends State<WarrantyPage> {
  static const _reasons = [
    'Kerusakan yang sama muncul lagi',
    'Hasil pekerjaan kurang rapi',
    'Ada bagian yang belum dikerjakan',
    'Lainnya',
  ];
  // (label, hari dari sekarang, jam)
  static const _visits = [('Besok, 09.00', 1, 9), ('Besok, 13.00', 1, 13), ('Lusa, 09.00', 2, 9)];

  final _text = TextEditingController();
  List<XFile> _photos = [];
  int _reason = 0;
  int _visit = 0;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit(OrderRecord order) async {
    if (_sending) return;
    if (_text.text.trim().isEmpty) {
      showToast('Jelaskan masalahnya terlebih dahulu');
      return;
    }
    final now = DateTime.now();
    final (_, days, hour) = _visits[_visit];
    setState(() => _sending = true);
    try {
      await OrderApi.claimWarranty(
        order.id,
        reason: _reasons[_reason],
        description: _text.text.trim(),
        visitAt: DateTime(now.year, now.month, now.day + days, hour),
        photos: _photos,
      );
      order.warrantyClaimed = true;
      OrderStore.changed();
      showToast('Klaim garansi diajukan');
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      showToast(e.message);
      if (e.message.contains('sudah diajukan')) {
        order.warrantyClaimed = true;
        OrderStore.changed();
        if (mounted) Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = OrderStore.find(widget.orderId);
    if (order == null) return const Scaffold(body: SizedBox.shrink());
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(child: PrimaryButton(label: _sending ? 'Mengirim...' : 'Ajukan klaim', onPressed: () => _submit(order))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Klaim garansi'),
            const SizedBox(height: 20),
            ServiceMiniCard(title: order.serviceName, subtitle: '${order.scheduleLabel} · ${order.technician.name}'),
            const SizedBox(height: 12),
            AppCard(
              color: AppColors.tealSoft,
              borderColor: AppColors.tealSoftLine,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.verified_user_outlined, color: AppColors.tealDark),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      order.warrantyUntil == null
                          ? 'Garansi pengerjaan'
                          : 'Garansi berlaku sampai ${order.warrantyUntil}',
                      style: AppText.body(13, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Masalah yang dialami', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            for (var i = 0; i < _reasons.length; i++) ...[
              ChoiceTile(label: _reasons[i], selected: _reason == i, onTap: () => setState(() => _reason = i)),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
            AppField(
              label: 'Jelaskan masalahnya',
              hint: 'Ceritakan apa yang terjadi',
              controller: _text,
              lines: 4,
              maxLength: 500,
            ),
            const SizedBox(height: 16),
            Text('Foto bukti', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            PhotoPicker(photos: _photos, onChanged: (l) => setState(() => _photos = l)),
            const SizedBox(height: 24),
            Text('Jadwal kunjungan ulang', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _visits.length; i++)
                  ChoiceChip(
                    label: Text(_visits[i].$1),
                    selected: _visit == i,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _visit = i),
                    selectedColor: AppColors.teal,
                    backgroundColor: Colors.white,
                    side: BorderSide(color: _visit == i ? AppColors.teal : AppColors.lineStrong),
                    shape: const StadiumBorder(),
                    labelStyle: AppText.body(
                      12,
                      weight: FontWeight.w600,
                      color: _visit == i ? Colors.white : AppColors.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Klaim diproses dalam beberapa jam. Teknisi akan mengonfirmasi lewat chat.',
              style: AppText.body(12, color: AppColors.mute, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
