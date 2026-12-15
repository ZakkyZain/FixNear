import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../domain/models/order.dart';
import 'warranty_page.dart';

/// Daftar pesanan selesai yang bergaransi; dari sini pelanggan memilih pesanan yang ingin diklaim.
class WarrantyListPage extends StatelessWidget {
  const WarrantyListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<List<OrderRecord>>(
          valueListenable: OrderStore.orders,
          builder: (context, orders, _) {
            final eligible = [for (final o in orders) if (o.status == OrderStatus.done && o.warrantyUntil != null) o];
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const SubPageBar(title: 'Klaim garansi'),
                const SizedBox(height: 20),
                if (eligible.isEmpty)
                  Text(
                    'Belum ada pesanan selesai yang bergaransi. Klaim bisa diajukan dari pesanan yang sudah selesai selama masa garansi.',
                    style: AppText.body(13, color: AppColors.mute, height: 1.45),
                  ),
                for (final o in eligible) ...[
                  _ClaimRow(order: o),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ClaimRow extends StatelessWidget {
  const _ClaimRow({required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final claimable = !order.warrantyClaimed && order.warrantyActive;
    final status = order.warrantyClaimed
        ? order.warrantyClaimLabel
        : order.warrantyActive
            ? 'Garansi berlaku sampai ${order.warrantyUntil}'
            : 'Masa garansi berakhir';
    return AppCard(
      onTap: order.warrantyClaimed
          ? null
          : () {
              if (!order.warrantyActive) return showToast('Masa garansi sudah berakhir');
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => WarrantyPage(orderId: order.id)));
            },
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.serviceName, style: AppText.body(14, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${order.scheduleLabel} · ${order.technician.name}', style: AppText.body(12, color: AppColors.mute)),
                const SizedBox(height: 6),
                Text(
                  status,
                  style: AppText.body(12, weight: FontWeight.w700, color: claimable ? AppColors.tealDark : AppColors.mute),
                ),
              ],
            ),
          ),
          if (claimable) const Icon(Icons.chevron_right_rounded, color: AppColors.mute),
        ],
      ),
    );
  }
}
