import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../../shared/widgets/payment_widgets.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../orders/data/order_api.dart';
import '../../../orders/domain/models/order.dart';
import '../../../orders/presentation/pages/order_detail_page.dart';
import '../../../tracking/presentation/pages/tracking_page.dart';
import '../../../../shared/widgets/user_avatar.dart';

class BookingSuccessPage extends StatelessWidget {
  const BookingSuccessPage({super.key, required this.orderId});

  final String orderId;

  Future<void> _pay(String code) async {
    try {
      await OrderApi.pay(code);
      showToast('Pembayaran berhasil');
    } on ApiException catch (e) {
      showToast(e.message);
    }
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final order = OrderStore.find(orderId);
    if (order == null) return const Scaffold(body: SizedBox.shrink());
    final tech = order.technician;
    final searching = order.status == OrderStatus.searching;
    final found = order.asap && !searching && order.isActive;
    final live = order.status == OrderStatus.onTheWay || order.status == OrderStatus.working;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.of(context).popUntil((r) => r.isFirst);
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: const BoxDecoration(color: AppColors.tealSoft, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, size: 44, color: AppColors.teal),
                ),
              ),
              const SizedBox(height: 16),
              Text('Pesanan berhasil!', textAlign: TextAlign.center, style: AppText.display(24, spacing: -0.5)),
              const SizedBox(height: 6),
              Text(
                searching
                    ? '#${order.id} · menunggu teknisi menerima pesanan'
                    : found
                        ? '#${order.id} · teknisi sudah ditemukan'
                        : '#${order.id} · menunggu hari kedatangan teknisi',
                textAlign: TextAlign.center,
                style: AppText.body(13, color: AppColors.mute),
              ),
              const SizedBox(height: 24),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        UserAvatar(size: 48, url: tech.photoUrl, technician: true),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tech.name, style: AppText.body(14, weight: FontWeight.w700)),
                              MetaLine(rating: tech.rating, rest: tech.skill),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        SquareIconButton(
                          icon: Icons.chat_bubble_outline_rounded,
                          tooltip: 'Chat teknisi',
                          onPressed: () => openChat(context, tech, orderId: order.id),
                        ),
                        const SizedBox(width: 8),
                        SquareIconButton(
                          icon: Icons.call_outlined,
                          tooltip: 'Telepon teknisi',
                          onPressed: () => _toast(context, 'Telepon teknisi belum dihubungkan'),
                        ),
                      ],
                    ),
                    const Divider(height: 24, color: AppColors.line),
                    SummaryRow(
                      label: found && order.etaMinutes != null ? 'Perkiraan tiba' : 'Jadwal',
                      value: found && order.etaMinutes != null ? '${order.etaMinutes} menit' : order.scheduleLabel,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ServiceMiniCard(title: order.serviceName, subtitle: '${order.packageLabel} · ${order.units} unit'),
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    SummaryRow(label: 'Jadwal', value: order.scheduleLabel),
                    const SizedBox(height: 6),
                    SummaryRow(label: 'Pembayaran', value: order.payment),
                    const SizedBox(height: 6),
                    SummaryRow(label: 'Total', value: rupiah(order.price), bold: true),
                  ],
                ),
              ),
              if (order.status != OrderStatus.cancelled) ...[
                const SizedBox(height: 12),
                // Dengar OrderStore supaya kartu berubah jadi "berhasil" setelah dibayar.
                ValueListenableBuilder<List<OrderRecord>>(
                  valueListenable: OrderStore.orders,
                  builder: (context, _, __) {
                    final o = OrderStore.find(order.id) ?? order;
                    return PaymentInstructions(
                      method: o.payment,
                      orderCode: o.id,
                      total: o.price,
                      paid: o.paid,
                      onPay: () => _pay(o.id),
                    );
                  },
                ),
              ],
              const SizedBox(height: 24),
              if (live) ...[
                PrimaryButton(
                  label: 'Lacak teknisi',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TrackingPage(
                        customer: order.address,
                        orderId: order.id,
                        technicianName: tech.name,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                OutlineAppButton(
                  label: 'Lihat detail pesanan',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => OrderDetailPage(orderId: order.id)),
                  ),
                ),
              ] else
                PrimaryButton(
                  label: 'Lihat detail pesanan',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => OrderDetailPage(orderId: order.id)),
                  ),
                ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.tealDark,
                  minimumSize: const Size.fromHeight(44),
                  textStyle: AppText.body(13, weight: FontWeight.w700),
                ),
                child: const Text('Kembali ke beranda'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
