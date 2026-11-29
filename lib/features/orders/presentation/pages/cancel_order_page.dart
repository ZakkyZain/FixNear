import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../domain/models/order.dart';

class CancelOrderPage extends StatefulWidget {
  const CancelOrderPage({super.key, required this.orderId});

  final String orderId;

  @override
  State<CancelOrderPage> createState() => _CancelOrderPageState();
}

class _CancelOrderPageState extends State<CancelOrderPage> {
  static const _reasons = [
    'Salah memilih layanan',
    'Ingin mengubah jadwal',
    'Teknisi terlalu lama',
    'Sudah menemukan teknisi lain',
    'Lainnya',
  ];

  final _note = TextEditingController();
  int _reason = 0;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _confirm(OrderRecord order) {
    order.status = OrderStatus.cancelled;
    order.etaMinutes = null;
    OrderStore.changed();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pesanan dibatalkan')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final order = OrderStore.find(widget.orderId);
    if (order == null) return const Scaffold(body: SizedBox.shrink());
    final cash = order.payment == 'Bayar tunai ke teknisi';
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(
        child: Row(
          children: [
            Expanded(child: OutlineAppButton(label: 'Kembali', onPressed: () => Navigator.of(context).pop())),
            const SizedBox(width: 10),
            Expanded(
              child: PrimaryButton(
                label: 'Batalkan pesanan',
                background: AppColors.danger,
                onPressed: () => _confirm(order),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Batalkan pesanan'),
            const SizedBox(height: 20),
            AppCard(
              borderColor: AppColors.ink,
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sebelum membatalkan', style: AppText.body(13, weight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                          'Pembatalan setelah teknisi menuju lokasi dapat dikenai biaya sesuai kebijakan FixNear.',
                          style: AppText.body(12, color: AppColors.mute, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Alasan pembatalan', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            for (var i = 0; i < _reasons.length; i++) ...[
              ChoiceTile(label: _reasons[i], selected: _reason == i, onTap: () => setState(() => _reason = i)),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
            AppField(
              label: 'Catatan tambahan (opsional)',
              hint: 'Ceritakan alasan anda',
              controller: _note,
              lines: 3,
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.all(12),
              child: cash
                  ? Text('Pembayaran tunai: tidak ada dana yang perlu dikembalikan.', style: AppText.body(13, height: 1.4))
                  : Column(
                      children: [
                        SummaryRow(label: 'Dana dikembalikan', value: rupiah(order.price)),
                        const SizedBox(height: 6),
                        SummaryRow(label: 'Ke', value: order.payment),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
