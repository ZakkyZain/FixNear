import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../data/catalog_store.dart';
import '../../data/mock_data.dart';
import '../../data/subpage_data.dart';
import 'service_list_page.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<CategoryGroup>>(
      valueListenable: CatalogStore.categoryGroups,
      builder: (context, groupData, _) => _page(context, groupData),
    );
  }

  Widget _page(BuildContext context, List<CategoryGroup> groupData) {
    final groups = <Widget>[];
    for (final g in groupData) {
      final items = g.items.where((c) => c.label.toLowerCase().contains(_query)).toList();
      if (items.isEmpty) continue;
      groups.add(Text(g.title, style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)));
      groups.add(const SizedBox(height: 12));
      groups.add(_Grid(items: items));
      groups.add(const SizedBox(height: 24));
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Semua kategori'),
            const SizedBox(height: 20),
            TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              style: AppText.body(14),
              decoration: InputDecoration(
                hintText: 'Cari kategori atau layanan',
                hintStyle: AppText.body(14, color: AppColors.mute),
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.mute),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.lineStrong),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.teal, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('Kategori tidak ditemukan.', style: AppText.body(13, color: AppColors.mute)),
                ),
              )
            else
              ...groups,
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tidak menemukan layanan?', style: AppText.body(14, weight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                          'Ceritakan kerusakannya, kami carikan teknisi',
                          style: AppText.body(12, color: AppColors.mute, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  PrimaryButton(
                    label: 'Ajukan',
                    height: 44,
                    expand: false,
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Pengajuan layanan belum dihubungkan')),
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

class _Grid extends StatelessWidget {
  const _Grid({required this.items});

  final List<CategoryItem> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final w = ((constraints.maxWidth - gap * 2) / 3).floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: 14,
          children: [
            for (final c in items)
              SizedBox(
                width: w,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ServiceListPage(title: c.label)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 64,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Icon(c.icon, size: 28, color: AppColors.teal),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        c.label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(11, weight: FontWeight.w600, height: 1.25),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
