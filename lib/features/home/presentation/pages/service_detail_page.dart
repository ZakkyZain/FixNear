import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../booking/presentation/pages/booking_flow.dart';
import '../../../catalog/domain/models/catalog_models.dart';
import '../../../catalog/data/catalog_queries.dart';
import '../../../catalog/data/catalog_store.dart';

class ServiceDetailPage extends StatefulWidget {
  const ServiceDetailPage({super.key, required this.service});

  final ServiceEntry service;

  @override
  State<ServiceDetailPage> createState() => _ServiceDetailPageState();
}

class _ServiceDetailPageState extends State<ServiceDetailPage> {
  int _package = 0;
  List<ReviewEntry> _reviews = const [];

  @override
  void initState() {
    super.initState();
    CatalogStore.serviceReviews(widget.service.slug).then((r) {
      if (mounted) setState(() => _reviews = r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    final packages = packagesFor(s);
    final total = s.price + packages[_package].addOn;

    return Scaffold(
      bottomNavigationBar: FixedBottomBar(
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total', style: AppText.body(12, color: AppColors.mute)),
                Text(
                  rupiah(total),
                  style: AppText.display(18, weight: FontWeight.w700, color: AppColors.tealDark),
                ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: PrimaryButton(
                label: 'Pesan sekarang',
                onPressed: () => startBooking(context, s, packageIndex: _package),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Detail layanan'),
            const SizedBox(height: 16),
            ServiceImage(url: s.imageUrl, height: 180),
            const SizedBox(height: 16),
            Text(s.name, style: AppText.display(22, spacing: -0.4)),
            const SizedBox(height: 4),
            MetaLine(
              rating: s.rating.toStringAsFixed(1),
              rest: '${s.orders} pesanan · estimasi ${s.minutes} menit',
            ),
            const SizedBox(height: 8),
            Text(s.description, style: AppText.body(13, color: AppColors.mute, height: 1.5)),
            const SizedBox(height: 24),
            Text('Pilih paket', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            for (var i = 0; i < packages.length; i++) ...[
              _PackageTile(
                package: packages[i],
                price: s.price + packages[i].addOn,
                selected: i == _package,
                onTap: () => setState(() => _package = i),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 16),
            Text('Yang termasuk', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            for (final item in s.includes)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(Icons.check_rounded, size: 18, color: AppColors.teal),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(item, style: AppText.body(13, height: 1.4))),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            AppCard(
              color: AppColors.tealSoft,
              borderColor: AppColors.tealSoftLine,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.verified_user_outlined, color: AppColors.tealDark),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Garansi pengerjaan', style: AppText.body(13, weight: FontWeight.w700)),
                        Text(
                          'Klaim langsung dari menu Pesanan',
                          style: AppText.body(12, color: const Color(0xFF3F5654)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: 'Ulasan', action: 'Lihat semua', onAction: () {}),
            const SizedBox(height: 8),
            if (_reviews.isEmpty)
              Text('Belum ada ulasan untuk layanan ini.', style: AppText.body(13, color: AppColors.mute)),
            for (final r in _reviews) ...[
              ReviewTile(name: r.name, rating: r.rating, text: r.text),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}

class _PackageTile extends StatelessWidget {
  const _PackageTile({
    required this.package,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final ServicePackage package;
  final int price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: AppCard(
        onTap: onTap,
        borderColor: selected ? AppColors.teal : AppColors.line,
        color: selected ? AppColors.tealSoft : Colors.white,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.teal : AppColors.lineStrong,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(package.label, style: AppText.body(14, weight: FontWeight.w700)),
                  Text(package.note, style: AppText.body(12, color: AppColors.mute)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(rupiah(price), style: AppText.body(13, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
