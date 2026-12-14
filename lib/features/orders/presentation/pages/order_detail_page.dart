import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/map_preview.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../../shared/widgets/payment_widgets.dart';
import '../../../booking/presentation/pages/booking_flow.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../catalog/data/catalog_queries.dart';
import '../../../tracking/presentation/pages/tracking_page.dart';
import '../../data/order_api.dart';
import '../../domain/models/order.dart';
import 'cancel_order_page.dart';
import 'reschedule_page.dart';
import 'review_page.dart';
import 'warranty_page.dart';
import '../../../../shared/widgets/user_avatar.dart';

Future<void> _payOrder(String code) async {
  try {
    await OrderApi.pay(code);
    showToast('Pembayaran berhasil');
  } on ApiException catch (e) {
    showToast(e.message);
  }
}

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<OrderRecord>>(
      valueListenable: OrderStore.orders,
      builder: (context, _, __) {
        final o = OrderStore.find(orderId);
        if (o == null) {
          return Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const SubPageBar(title: 'Detail pesanan'),
                    const SizedBox(height: 40),
                    Text('Pesanan tidak ditemukan.', style: AppText.body(13, color: AppColors.mute)),
                  ],
                ),
              ),
            ),
          );
        }
        return Scaffold(
          bottomNavigationBar: _Actions(order: o),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                SubPageBar(
                  title: 'Detail pesanan',
                  trailing: StatusLabel(
                    text: o.statusLabel,
                    color: o.status == OrderStatus.cancelled
                        ? AppColors.danger
                        : (o.status == OrderStatus.onTheWay ? AppColors.orange : AppColors.teal),
                  ),
                ),
                const SizedBox(height: 8),
                Text('#${o.id} · ${o.scheduleLabel}', style: AppText.body(12, color: AppColors.mute)),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      UserAvatar(size: 48, url: o.technician.photoUrl, technician: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o.technician.name, style: AppText.body(14, weight: FontWeight.w700)),
                            MetaLine(rating: o.technician.rating, rest: 'Teknisi ${o.technician.skill}'),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SquareIconButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        tooltip: 'Chat teknisi',
                        onPressed: () => openChat(context, o.technician, orderId: o.id),
                      ),
                      const SizedBox(width: 8),
                      SquareIconButton(
                        icon: Icons.call_outlined,
                        tooltip: 'Telepon teknisi',
                        onPressed: () => _toast(context, 'Telepon teknisi belum dihubungkan'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ServiceMiniCard(title: o.serviceName, subtitle: '${o.packageLabel} · ${o.units} unit'),
                const SizedBox(height: 24),
                Text('Jadwal & lokasi', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(o.scheduleLabel, style: AppText.body(14, weight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(o.address.address, style: AppText.body(12, color: AppColors.mute, height: 1.4)),
                      const SizedBox(height: 12),
                      MapPreview(position: o.address.position, height: 96),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text('Catatan & foto kerusakan', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(o.notes.isEmpty ? 'Tidak ada catatan.' : o.notes, style: AppText.body(13, height: 1.45)),
                      if (o.photos.isNotEmpty || o.photoUrls.isNotEmpty || o.samplePhotoSlots > 0) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final f in o.photos) _ReadOnlyThumb(file: f),
                            if (o.photos.isEmpty)
                              for (final u in o.photoUrls)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    u,
                                    width: 72,
                                    height: 72,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const ImageSlot(width: 72, height: 72, radius: 8),
                                  ),
                                ),
                            for (var i = 0; i < o.samplePhotoSlots; i++)
                              const ImageSlot(width: 72, height: 72, radius: 8),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text('Rincian pembayaran', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    children: [
                      SummaryRow(label: 'Paket', value: o.packageLabel),
                      const SizedBox(height: 8),
                      SummaryRow(label: 'Metode', value: o.payment),
                      const SizedBox(height: 8),
                      SummaryRow(
                        label: 'Status',
                        value: o.paid
                            ? 'Lunas'
                            : (o.payment == 'Bayar tunai ke teknisi' ? 'Bayar ke teknisi' : 'Belum dibayar'),
                      ),
                      const Divider(height: 24, color: AppColors.line),
                      SummaryRow(label: 'Total', value: rupiah(o.price), bold: true),
                    ],
                  ),
                ),
                if (o.status != OrderStatus.cancelled && (o.status != OrderStatus.done || !o.paid)) ...[
                  const SizedBox(height: 12),
                  PaymentInstructions(
                    method: o.payment,
                    orderCode: o.id,
                    total: o.price,
                    paid: o.paid,
                    onPay: () => _payOrder(o.id),
                  ),
                ],
                if (o.status == OrderStatus.done && o.warrantyUntil != null) ...[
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
                            o.warrantyClaimed
                                ? 'Klaim garansi sudah diajukan.'
                                : 'Garansi berlaku sampai ${o.warrantyUntil}.',
                            style: AppText.body(13, weight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  static void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.order});

  final OrderRecord order;

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final o = order;
    Widget child;
    switch (o.status) {
      case OrderStatus.scheduled:
        child = Row(children: [
          Expanded(
            child: OutlineAppButton(
              label: 'Batalkan',
              foreground: AppColors.danger,
              onPressed: () => _push(context, CancelOrderPage(orderId: o.id)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PrimaryButton(
              label: 'Ubah jadwal',
              onPressed: () => _push(context, ReschedulePage(orderId: o.id)),
            ),
          ),
        ]);
      case OrderStatus.onTheWay:
        child = Row(children: [
          Expanded(
            child: OutlineAppButton(
              label: 'Batalkan',
              foreground: AppColors.danger,
              onPressed: () => _push(context, CancelOrderPage(orderId: o.id)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PrimaryButton(
              label: 'Lacak teknisi',
              onPressed: () => _push(
                context,
                TrackingPage(
                  customer: o.address,
                  technicianStart: o.technicianStart,
                  orderId: o.id,
                  technicianName: o.technician.name,
                ),
              ),
            ),
          ),
        ]);
      case OrderStatus.working:
      case OrderStatus.searching:
        child = OutlineAppButton(
          label: 'Batalkan',
          foreground: AppColors.danger,
          onPressed: () => _push(context, CancelOrderPage(orderId: o.id)),
        );
      case OrderStatus.done:
        child = Row(children: [
          Expanded(
            child: OutlineAppButton(
              label: o.warrantyClaimed ? 'Klaim diajukan' : 'Klaim garansi',
              onPressed: o.warrantyClaimed ? null : () => _push(context, WarrantyPage(orderId: o.id)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: o.reviewed
                ? PrimaryButton(label: 'Pesan lagi', onPressed: () => startBooking(context, serviceByName(o.serviceName)))
                : PrimaryButton(label: 'Beri ulasan', onPressed: () => _push(context, ReviewPage(orderId: o.id))),
          ),
        ]);
      case OrderStatus.cancelled:
        child = PrimaryButton(label: 'Pesan lagi', onPressed: () => startBooking(context, serviceByName(o.serviceName)));
    }
    return FixedBottomBar(child: child);
  }
}

class _ReadOnlyThumb extends StatefulWidget {
  const _ReadOnlyThumb({required this.file});

  final XFile file;

  @override
  State<_ReadOnlyThumb> createState() => _ReadOnlyThumbState();
}

class _ReadOnlyThumbState extends State<_ReadOnlyThumb> {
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
              : const ImageSlot(width: 72, height: 72, radius: 8),
        ),
      ),
    );
  }
}