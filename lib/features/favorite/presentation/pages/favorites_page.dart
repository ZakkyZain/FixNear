import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/retry_message.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../catalog/domain/models/catalog_models.dart';
import '../../../home/presentation/pages/technician_profile_page.dart';
import '../../data/favorite_store.dart';

/// Daftar teknisi favorit. Ketuk untuk membuka profil, ketuk hati untuk menghapus.
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await FavoriteStore.refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<List<Technician>?>(
          valueListenable: FavoriteStore.technicians,
          builder: (context, list, _) => RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const SubPageBar(title: 'Teknisi favorit'),
                const SizedBox(height: 16),
                if (list == null && _error != null)
                  RetryMessage(message: _error!, onRetry: _load)
                else if (list == null)
                  const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: CircularProgressIndicator()))
                else if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: Text(
                      'Belum ada teknisi favorit.\nKetuk ikon hati di profil teknisi untuk menyimpannya.',
                      textAlign: TextAlign.center,
                      style: AppText.body(13, color: AppColors.mute, height: 1.4),
                    ),
                  )
                else
                  for (final t in list) ...[
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => TechnicianProfilePage(tech: t)),
                      ),
                      child: Row(
                        children: [
                          UserAvatar(size: 56, url: t.photoUrl, technician: true),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.name, style: AppText.body(14, weight: FontWeight.w700)),
                                Text(t.skill, style: AppText.body(12.5, color: AppColors.mute)),
                                const SizedBox(height: 4),
                                Text('★ ${t.rating} · ${t.price}', style: AppText.body(12.5, weight: FontWeight.w600)),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus dari favorit',
                            onPressed: () => FavoriteStore.toggle(t),
                            icon: const Icon(Icons.favorite_rounded, color: AppColors.danger),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
