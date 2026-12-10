import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../catalog/domain/models/catalog_models.dart';
import '../../../catalog/data/catalog_queries.dart';
import 'service_detail_page.dart';

class ServiceListPage extends StatefulWidget {
  const ServiceListPage({super.key, required this.title});

  final String title;

  @override
  State<ServiceListPage> createState() => _ServiceListPageState();
}

class _ServiceListPageState extends State<ServiceListPage> {
  static const _sortLabels = ['Terpopuler', 'Harga terendah', 'Rating tertinggi'];

  late final List<ServiceEntry> _all = servicesFor(widget.title);
  late final List<String> _tabs = [
    'Semua',
    ...{for (final s in _all) s.tab},
  ];
  int _tab = 0;
  int _sort = 0;

  List<ServiceEntry> get _visible {
    final list = _tab == 0 ? [..._all] : _all.where((s) => s.tab == _tabs[_tab]).toList();
    switch (_sort) {
      case 1:
        list.sort((a, b) => a.price.compareTo(b.price));
      case 2:
        list.sort((a, b) => b.rating.compareTo(a.rating));
      default:
        list.sort((a, b) => b.orders.compareTo(a.orders));
    }
    return list;
  }

  void _open(ServiceEntry s) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ServiceDetailPage(service: s)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            SubPageBar(title: widget.title),
            const SizedBox(height: 16),
            UnderlineTabs(labels: _tabs, index: _tab, onChanged: (i) => setState(() => _tab = i)),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text('${items.length} layanan tersedia', style: AppText.body(12, color: AppColors.mute)),
                ),
                PopupMenuButton<int>(
                  tooltip: 'Urutkan',
                  initialValue: _sort,
                  onSelected: (v) => setState(() => _sort = v),
                  itemBuilder: (_) => [
                    for (var i = 0; i < _sortLabels.length; i++)
                      PopupMenuItem<int>(value: i, child: Text(_sortLabels[i])),
                  ],
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _sortLabels[_sort],
                          style: AppText.body(12, weight: FontWeight.w700, color: AppColors.tealDark),
                        ),
                        const Icon(Icons.arrow_drop_down_rounded, color: AppColors.tealDark),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            for (final s in items) ...[
              _ServiceCard(service: s, onOpen: () => _open(s)),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, required this.onOpen});

  final ServiceEntry service;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ServiceImage(url: service.imageUrl, width: 72, height: 72),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(service.name, style: AppText.body(14, weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      service.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(12, color: AppColors.mute, height: 1.4),
                    ),
                    const SizedBox(height: 4),
                    MetaLine(
                      rating: service.rating.toStringAsFixed(1),
                      rest: '${service.orders} pesanan · ${service.minutes} menit',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Mulai ${rupiah(service.price)}',
                      style: AppText.body(13, weight: FontWeight.w700, color: AppColors.tealDark),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: OutlineAppButton(label: 'Detail', height: 44, onPressed: onOpen)),
              const SizedBox(width: 8),
              Expanded(child: PrimaryButton(label: 'Pesan', height: 44, onPressed: onOpen)),
            ],
          ),
        ],
      ),
    );
  }
}
