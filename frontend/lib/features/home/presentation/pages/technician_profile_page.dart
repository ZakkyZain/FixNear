import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/utils/schedule.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../booking/data/schedule_api.dart';
import '../../../booking/presentation/pages/booking_flow.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../catalog/domain/models/catalog_models.dart';
import '../../../catalog/data/catalog_queries.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../catalog/data/catalog_store.dart';
import '../../../favorite/data/favorite_store.dart';

class TechnicianProfilePage extends StatefulWidget {
  const TechnicianProfilePage({super.key, required this.tech, this.initialServiceSlug});

  final Technician tech;

  /// Layanan yang sudah tersorot saat halaman dibuka (mis. dari layanan populer).
  final String? initialServiceSlug;

  @override
  State<TechnicianProfilePage> createState() => _TechnicianProfilePageState();
}

class _TechnicianProfilePageState extends State<TechnicianProfilePage> {
  int _day = 0;
  TechSchedule? _schedule; // jam terisi teknisi; null selama belum termuat
  List<ReviewEntry> _reviews = const [];
  List<ServiceEntry> _own = const [];
  late String? _picked = widget.initialServiceSlug; // slug layanan yang dipilih pelanggan

  @override
  void initState() {
    super.initState();
    FavoriteStore.ensureLoaded();
    ScheduleApi.of(widget.tech.id).then((s) {
      if (mounted) setState(() => _schedule = s);
    }).catchError((_) {});
    CatalogStore.technicianServices(widget.tech.id).then((r) {
      if (mounted) setState(() => _own = r);
    });
    CatalogStore.technicianReviews(widget.tech.id).then((r) {
      if (mounted) setState(() => _reviews = r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tech;
    final skills = [t.skill];
    final list = _own.isNotEmpty ? _own : servicesInCategory(t.skill);

    return Scaffold(
      bottomNavigationBar: FixedBottomBar(
        child: Row(
          children: [
            Expanded(child: OutlineAppButton(label: 'Chat', onPressed: () => openChat(context, t))),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: PrimaryButton(
                label: 'Pesan teknisi ini',
                onPressed: () {
                  if (list.isEmpty) {
                    showToast('Layanan untuk teknisi ini belum tersedia');
                    return;
                  }
                  final picked = list.where((s) => s.slug == _picked).firstOrNull;
                  if (picked == null) {
                    showToast('Pilih layanan dulu');
                    return;
                  }
                  startBooking(context, picked, tech: t);
                },
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            SubPageBar(
              title: 'Profil teknisi',
              trailing: ValueListenableBuilder<Set<String>>(
                valueListenable: FavoriteStore.ids,
                builder: (context, ids, _) {
                  final fav = ids.contains(t.id);
                  return IconButton(
                    tooltip: fav ? 'Hapus dari favorit' : 'Tambah ke favorit',
                    onPressed: () => FavoriteStore.toggle(t),
                    icon: Icon(
                      fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: fav ? AppColors.danger : AppColors.mute,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                UserAvatar(size: 80, radius: 40, url: t.photoUrl, technician: true),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.name, style: AppText.display(20, spacing: -0.3)),
                      if (t.businessName != null && t.businessName!.isNotEmpty)
                        Text(t.businessName!, style: AppText.body(14, weight: FontWeight.w700, color: AppColors.tealDark)),
                      Text('Teknisi ${t.skill}', style: AppText.body(13, color: AppColors.mute)),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded, size: 16, color: AppColors.teal),
                          const SizedBox(width: 4),
                          Text(
                            'Terverifikasi',
                            style: AppText.body(12, weight: FontWeight.w700, color: AppColors.tealDark),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _Stat(value: t.rating, label: 'Rating', star: true),
                    const VerticalDivider(width: 1, color: AppColors.line),
                    _Stat(value: '${t.reviewsCount}', label: 'Ulasan'),
                    const VerticalDivider(width: 1, color: AppColors.line),
                    _Stat(value: rupiahShort(t.rateFrom), label: 'Tarif mulai'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Keahlian', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in skills)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.tealSoft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      s,
                      style: AppText.body(12, weight: FontWeight.w700, color: AppColors.tealDark),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Layanan & harga', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 4),
            // Ketuk untuk memilih layanan; pemesanan baru jalan lewat tombol "Pesan teknisi ini".
            for (final s in list)
              InkWell(
                onTap: () => setState(() => _picked = s.slug),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  decoration: BoxDecoration(
                    color: _picked == s.slug ? AppColors.tealSoft : null,
                    border: const Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(s.name, style: AppText.body(14)),
                            if (s.minutes > 0) Text('${s.minutes} menit', style: AppText.body(12, color: AppColors.mute)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(rupiah(s.price), style: AppText.body(13, weight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      Icon(
                        _picked == s.slug ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                        color: _picked == s.slug ? AppColors.teal : AppColors.mute,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),
            Text('Jadwal tersedia', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            ScheduleDateField(
              dayIndex: _day,
              onChanged: (i) => setState(() => _day = i),
              enabled: (i) => _schedule == null || _schedule?.hoursOn(dayDate(i)) != null,
            ),
            if (_schedule case final schedule?) ...[
              const SizedBox(height: 12),
              Builder(
                builder: (_) {
                  final hours = schedule.hoursOn(dayDate(_day));
                  final busy = schedule.busyOn(dayDate(_day));
                  final text = hours == null
                      ? 'Teknisi libur pada tanggal ini.'
                      : 'Jam kerja ${timeText(hours.open)}–${timeText(hours.close)}. ${busy.isEmpty ? 'Belum ada pesanan, jam masih kosong.' : 'Jam terisi: ${busy.join(', ')}.'}';
                  return Text(text, style: AppText.body(12.5, color: AppColors.mute, height: 1.4));
                },
              ),
            ],
            const SizedBox(height: 24),
            SectionHeader(title: 'Ulasan', action: 'Lihat semua', onAction: () {}),
            const SizedBox(height: 8),
            if (_reviews.isEmpty)
              Text('Belum ada ulasan.', style: AppText.body(13, color: AppColors.mute)),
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

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.star = false});

  final String value;
  final String label;
  final bool star;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (star) ...[const Icon(Icons.star_rounded, size: 18), const SizedBox(width: 2)],
              Text(value, style: AppText.display(18, weight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 2),
          Text(label, style: AppText.body(12, color: AppColors.mute)),
        ],
      ),
    );
  }
}

/// Buka profil teknisi dengan layanannya sudah tersorot (layanan populer dan banner promo).
Future<void> openTechnicianService(BuildContext context, String techId, String slug) async {
  // Teknisi sudah ada di daftar terdekat: buka langsung tanpa menunggu jaringan.
  final cached = CatalogStore.cachedTechnician(techId);
  if (cached != null) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => TechnicianProfilePage(tech: cached, initialServiceSlug: slug)));
    return;
  }
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator()),
  );
  Technician? tech;
  String? error;
  try {
    tech = await CatalogStore.fetchTechnician(techId);
  } catch (e) {
    error = e is ApiException ? e.message : 'Gagal memuat teknisi';
  }
  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop();
  final loaded = tech;
  if (loaded == null) {
    showToast(error ?? 'Gagal memuat teknisi');
    return;
  }
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => TechnicianProfilePage(tech: loaded, initialServiceSlug: slug)));
}
