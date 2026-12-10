import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../catalog/data/catalog_store.dart';
import '../../../catalog/domain/models/catalog_models.dart';
import 'service_detail_page.dart';
import 'technician_profile_page.dart';

/// Cari layanan dan teknisi terdekat dari data katalog yang sudah dimuat dari server.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final _controller = TextEditingController(text: widget.initialQuery);
  late String _query = widget.initialQuery.trim().toLowerCase();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Semua kata pencarian harus muncul di teks yang dicari ("ac bocor" cocok dengan "Servis AC ... bocor").
  bool _matches(String haystack) {
    final h = haystack.toLowerCase();
    return _query.split(RegExp(r'\s+')).every(h.contains);
  }

  @override
  Widget build(BuildContext context) {
    final services = _query.isEmpty
        ? <ServiceEntry>[]
        : CatalogStore.services.value
            .where((s) => _matches('${s.name} ${s.category} ${s.tab} ${s.description}'))
            .toList();
    final techs = _query.isEmpty
        ? <NearbyTechnician>[]
        : CatalogStore.nearby.value.where((n) => _matches('${n.tech.name} ${n.tech.skill}')).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Cari'),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: widget.initialQuery.isEmpty,
              textInputAction: TextInputAction.search,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              style: AppText.body(14),
              decoration: InputDecoration(
                hintText: 'AC tidak dingin, listrik korslet…',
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
            const SizedBox(height: 20),
            if (_query.isEmpty)
              _hint('Ketik nama layanan, jenis kerusakan, atau nama teknisi.')
            else if (services.isEmpty && techs.isEmpty)
              _hint(CatalogStore.isEmpty
                  ? 'Data belum dimuat dari server. Periksa koneksi lalu coba lagi.'
                  : 'Tidak ada hasil untuk "${_controller.text.trim()}".'),
            if (services.isNotEmpty) ...[
              Text('Layanan', style: AppText.display(16, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final s in services)
                _Row(
                  title: s.name,
                  subtitle: '${s.category} · mulai ${rupiah(s.price)}',
                  icon: Icons.handyman_outlined,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ServiceDetailPage(service: s)),
                  ),
                ),
              const SizedBox(height: 16),
            ],
            if (techs.isNotEmpty) ...[
              Text('Teknisi terdekat', style: AppText.display(16, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final n in techs)
                _Row(
                  title: n.tech.name,
                  subtitle: '${n.tech.skill} · ★ ${n.tech.rating} · ${n.tech.distance}',
                  icon: Icons.person_outline_rounded,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => TechnicianProfilePage(tech: n.tech)),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _hint(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text(text, textAlign: TextAlign.center, style: AppText.body(13, color: AppColors.mute))),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.subtitle, required this.icon, required this.onTap});

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: ListTile(
          onTap: onTap,
          leading: Icon(icon, color: AppColors.tealDark),
          title: Text(title, style: AppText.body(14, weight: FontWeight.w700)),
          subtitle: Text(subtitle, style: AppText.body(12, color: AppColors.mute)),
          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.mute),
        ),
      ),
    );
  }
}
