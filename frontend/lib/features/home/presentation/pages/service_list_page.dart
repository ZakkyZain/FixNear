import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../../shared/widgets/retry_message.dart';
import '../../../catalog/data/catalog_queries.dart';
import '../../../catalog/data/catalog_store.dart';
import '../../../catalog/domain/models/catalog_models.dart';
import 'technician_profile_page.dart';

/// Daftar layanan milik teknisi di satu kategori (atau semua kategori untuk "Layanan populer").
/// Mengetuk layanan membuka profil teknisinya; pemesanan dimulai dari sana.
class ServiceListPage extends StatefulWidget {
  const ServiceListPage({super.key, required this.title});

  final String title;

  @override
  State<ServiceListPage> createState() => _ServiceListPageState();
}

class _ServiceListPageState extends State<ServiceListPage> {
  static const _sortLabels = ['Rekomendasi', 'Terlaris', 'Harga terendah', 'Rating tertinggi'];

  List<ServiceEntry>? _all;
  String? _error;
  List<String> _tabs = ['Semua'];
  int _tab = 0;
  int _sort = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final list = await CatalogStore.serviceOffers(widget.title == 'Layanan populer' ? null : widget.title);
      if (!mounted) return;
      setState(() {
        _all = list;
        _tabs = ['Semua', ...{for (final s in list) s.tab}];
        _tab = 0;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  List<ServiceEntry> get _visible {
    final all = _all ?? const <ServiceEntry>[];
    final list = _tab == 0 ? [...all] : all.where((s) => s.tab == _tabs[_tab]).toList();
    switch (_sort) {
      case 1:
        list.sort((a, b) => b.orders.compareTo(a.orders));
      case 2:
        list.sort((a, b) => a.price.compareTo(b.price));
      case 3:
        list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              SubPageBar(title: widget.title),
              const SizedBox(height: 16),
              if (_all == null && _error != null)
                RetryMessage(message: _error ?? '', onRetry: _load)
              else if (_all == null)
                const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: CircularProgressIndicator()))
              else ...[
                UnderlineTabs(labels: _tabs, index: _tab, onChanged: (i) => setState(() => _tab = i)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text('${items.length} layanan dari teknisi', style: AppText.body(12, color: AppColors.mute)),
                    ),
                    PopupMenuButton<int>(
                      tooltip: 'Urutkan',
                      initialValue: _sort,
                      onSelected: (v) => setState(() => _sort = v),
                      itemBuilder: (_) => [
                        for (var i = 0; i < _sortLabels.length; i++) PopupMenuItem<int>(value: i, child: Text(_sortLabels[i])),
                      ],
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_sortLabels[_sort], style: AppText.body(12, weight: FontWeight.w700, color: AppColors.tealDark)),
                            const Icon(Icons.arrow_drop_down_rounded, color: AppColors.tealDark),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Text(
                      'Belum ada teknisi yang menawarkan layanan di sini.',
                      textAlign: TextAlign.center,
                      style: AppText.body(13, color: AppColors.mute),
                    ),
                  ),
                for (final s in items) ...[
                  _ServiceCard(service: s),
                  const SizedBox(height: 12),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service});

  final ServiceEntry service;

  @override
  Widget build(BuildContext context) {
    final s = service;
    final techId = s.technicianId;
    final techName = s.technicianName;
    return AppCard(
      onTap: techId == null ? null : () => openTechnicianService(context, techId, s.slug),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ServiceImage(url: s.imageUrl, width: 72, height: 72),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: AppText.body(14, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  [
                    if (techName != null) 'oleh ${shortName(techName)}',
                    if (!s.online) 'Offline',
                  ].join(' · '),
                  style: AppText.body(12, color: s.online ? AppColors.mute : AppColors.danger),
                ),
                const SizedBox(height: 4),
                MetaLine(
                  rating: s.rating > 0 ? s.rating.toStringAsFixed(1) : '-',
                  rest: '${s.orders}x dipesan · ${s.minutes} menit',
                ),
                const SizedBox(height: 4),
                Text(rupiah(s.price), style: AppText.body(13, weight: FontWeight.w700, color: AppColors.tealDark)),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 24, left: 4),
            child: Icon(Icons.chevron_right_rounded, color: AppColors.mute),
          ),
        ],
      ),
    );
  }
}
