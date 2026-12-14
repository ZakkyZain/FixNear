import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../home/presentation/pages/categories_page.dart';
import '../../../tracking/presentation/pages/tracking_page.dart';
import '../../domain/models/order.dart';
import 'cancel_order_page.dart';
import 'order_detail_page.dart';
import 'reschedule_page.dart';
import 'review_page.dart';
import 'warranty_page.dart';
import '../../../../shared/widgets/user_avatar.dart';

void _push(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
}

void _openTracking(BuildContext context, OrderRecord o) {
  _push(
    context,
    TrackingPage(
      customer: o.address,
      technicianStart: o.technicianStart,
      orderId: o.id,
      technicianName: o.technician.name,
    ),
  );
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ValueListenableBuilder<List<OrderRecord>>(
        valueListenable: OrderStore.orders,
        builder: (context, orders, _) {
          final active = orders.where((o) => o.isActive).toList();
          final past = orders.where((o) => !o.isActive).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Text('Pesanan', style: AppText.display(28, height: 1.1, spacing: -0.6)),
              const SizedBox(height: 20),
              UnderlineTabs(
                labels: ['Aktif (${active.length})', 'Riwayat'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 20),
              if (_tab == 0) ..._activeTab(context, active, past) else ..._historyTab(context, past),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _activeTab(BuildContext context, List<OrderRecord> active, List<OrderRecord> past) {
    final recentDone = past.where((o) => o.status == OrderStatus.done).toList();
    return [
      if (active.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              Text('Belum ada pesanan aktif.', style: AppText.body(13, color: AppColors.mute)),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Pesan layanan',
                expand: false,
                onPressed: () => _push(context, const CategoriesPage()),
              ),
            ],
          ),
        ),
      for (final o in active) ...[
        if (o.status == OrderStatus.onTheWay || o.status == OrderStatus.working)
          _ActiveOrderCard(order: o)
        else
          _ScheduledCard(order: o),
        const SizedBox(height: 16),
      ],
      if (recentDone.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text('Selesai baru-baru ini', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
        const SizedBox(height: 8),
        _RecentDone(order: recentDone.first),
      ],
    ];
  }

  List<Widget> _historyTab(BuildContext context, List<OrderRecord> past) {
    if (past.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Center(child: Text('Belum ada riwayat pesanan.', style: AppText.body(13, color: AppColors.mute))),
        ),
      ];
    }
    return [
      for (final o in past)
        InkWell(
          onTap: () => _push(context, OrderDetailPage(orderId: o.id)),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
            child: Row(
              children: [
                const ImageSlot(width: 48, height: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.serviceName, style: AppText.body(14, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('${o.scheduleLabel} · ${rupiah(o.price)}', style: AppText.body(12, color: AppColors.mute)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  o.statusLabel,
                  style: AppText.body(
                    12,
                    weight: FontWeight.w700,
                    color: o.status == OrderStatus.cancelled ? AppColors.danger : AppColors.tealDark,
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }
}

class _ActiveOrderCard extends StatelessWidget {
  const _ActiveOrderCard({required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final working = o.status == OrderStatus.working;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.serviceName, style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
                    const SizedBox(height: 2),
                    Text('#${o.id} · ${o.scheduleLabel}', style: AppText.body(12, color: AppColors.mute)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (working)
                Text('Dikerjakan', style: AppText.body(13, weight: FontWeight.w700, color: AppColors.tealDark))
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${o.etaMinutes ?? 0}', style: AppText.display(26, color: AppColors.tealDark, height: 1)),
                    const SizedBox(height: 2),
                    Text('menit lagi', style: AppText.body(12, color: AppColors.mute)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          _OrderStepper(labels: const ['Dipesan', 'Menuju lokasi', 'Dikerjakan', 'Selesai'], current: working ? 2 : 1),
          const SizedBox(height: 16),
          _MapTeaser(onTap: () => _openTracking(context, o)),
          const SizedBox(height: 16),
          Row(
            children: [
              UserAvatar(size: 48, url: o.technician.photoUrl, technician: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.technician.name, style: AppText.body(14, weight: FontWeight.w700)),
                    Text(
                      working
                          ? 'Teknisi ${o.technician.skill} · sedang bekerja'
                          : 'Teknisi ${o.technician.skill} · tiba sekitar ${o.etaMinutes ?? 0} menit',
                      style: AppText.body(12, color: AppColors.mute),
                    ),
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
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Telepon teknisi belum dihubungkan')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: OutlineAppButton(label: 'Detail', height: 44, onPressed: () => _push(context, OrderDetailPage(orderId: o.id)))),
              const SizedBox(width: 8),
              Expanded(child: PrimaryButton(label: 'Lacak', height: 44, onPressed: () => _openTracking(context, o))),
            ],
          ),
        ],
      ),
    );
  }
}

class _MapTeaser extends StatelessWidget {
  const _MapTeaser({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.slot,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 104,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.map_outlined, size: 20, color: AppColors.tealDark),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Lihat posisi teknisi di peta',
                      textAlign: TextAlign.center,
                      style: AppText.body(13, weight: FontWeight.w700, color: AppColors.tealDark),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderStepper extends StatelessWidget {
  const _OrderStepper({required this.labels, required this.current});

  final List<String> labels;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Column(
              children: [
                SizedBox(
                  height: 28,
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 2,
                          color: i == 0 ? Colors.transparent : (i <= current ? AppColors.teal : AppColors.line),
                        ),
                      ),
                      _node(i),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: i == labels.length - 1 ? Colors.transparent : (i < current ? AppColors.teal : AppColors.line),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: AppText.body(
                      10,
                      weight: i == current ? FontWeight.w800 : FontWeight.w600,
                      color: i > current ? AppColors.mute : AppColors.ink,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _node(int i) {
    if (i < current) {
      return Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(color: AppColors.teal, shape: BoxShape.circle),
        child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
      );
    }
    if (i == current) {
      return Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: Color(0xFFFFE3D0), shape: BoxShape.circle),
        child: Container(
          width: 18,
          height: 18,
          decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
        ),
      );
    }
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: AppColors.bg,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.lineStrong, width: 2),
      ),
    );
  }
}

class _ScheduledCard extends StatelessWidget {
  const _ScheduledCard({required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    return AppCard(
      onTap: () => _push(context, OrderDetailPage(orderId: o.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(o.serviceName, style: AppText.display(16, weight: FontWeight.w700))),
              const SizedBox(width: 8),
              StatusLabel(text: o.statusLabel),
            ],
          ),
          const SizedBox(height: 8),
          Text('${o.scheduleLabel} · ${o.technician.name}', style: AppText.body(12, color: AppColors.mute)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: OutlineAppButton(label: 'Ubah jadwal', height: 44, onPressed: () => _push(context, ReschedulePage(orderId: o.id)))),
              const SizedBox(width: 8),
              Expanded(
                child: OutlineAppButton(
                  label: 'Batalkan',
                  height: 44,
                  foreground: AppColors.danger,
                  onPressed: () => _push(context, CancelOrderPage(orderId: o.id)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentDone extends StatelessWidget {
  const _RecentDone({required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => _push(context, OrderDetailPage(orderId: o.id)),
            child: Row(
              children: [
                const ImageSlot(width: 48, height: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.serviceName, style: AppText.body(14, weight: FontWeight.w700)),
                      Text('${o.scheduleLabel} · ${rupiah(o.price)}', style: AppText.body(12, color: AppColors.mute)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              TextButton(
                onPressed: o.warrantyClaimed ? null : () => _push(context, WarrantyPage(orderId: o.id)),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.tealDark,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  textStyle: AppText.body(13, weight: FontWeight.w700),
                ),
                child: Text(
                  o.warrantyClaimed ? 'Klaim diajukan' : 'Klaim garansi',
                  style: TextStyle(decoration: o.warrantyClaimed ? null : TextDecoration.underline),
                ),
              ),
              if (o.reviewed)
                Text('Sudah diulas', style: AppText.body(12, weight: FontWeight.w600, color: AppColors.mute))
              else
                PrimaryButton(
                  label: 'Beri ulasan',
                  height: 44,
                  expand: false,
                  onPressed: () => _push(context, ReviewPage(orderId: o.id)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}