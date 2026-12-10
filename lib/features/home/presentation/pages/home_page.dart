import 'dart:async';

import 'package:flutter/material.dart';

import '../../../auth/data/auth_service.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/state/user_location.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../orders/domain/models/order.dart';
import '../../../tracking/domain/models/place.dart';
import '../../../tracking/presentation/pages/location_picker_page.dart';
import '../../../catalog/domain/models/catalog_models.dart';
import '../../../catalog/data/catalog_queries.dart';
import 'categories_page.dart';
import 'nearby_technicians_page.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import 'search_page.dart';
import 'service_detail_page.dart';
import 'service_list_page.dart';
import 'technician_profile_page.dart';
import '../../../catalog/data/catalog_store.dart';
import '../../../notifications/data/notification_store.dart';

void _open(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
}

/// Buka profil teknisi dengan layanannya sudah tersorot (layanan populer dan banner promo).
Future<void> _openTechnicianService(BuildContext context, String techId, String slug) async {
  // Teknisi sudah ada di daftar terdekat: buka langsung tanpa menunggu jaringan.
  final cached = CatalogStore.cachedTechnician(techId);
  if (cached != null) {
    _open(context, TechnicianProfilePage(tech: cached, initialServiceSlug: slug));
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
  if (tech == null) {
    showToast(error ?? 'Gagal memuat teknisi');
    return;
  }
  _open(context, TechnicianProfilePage(tech: tech, initialServiceSlug: slug));
}

Future<void> _openPopular(BuildContext context, ServiceEntry s) async {
  final id = s.technicianId;
  if (id != null) await _openTechnicianService(context, id, s.slug);
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onOpenOrders});

  final VoidCallback onOpenOrders;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const _TopBar(),
          const SizedBox(height: 20),
          Text(
            'Ada yang rusak?\nTeknisi datang ke rumah.',
            style: AppText.display(30, height: 1.08, spacing: -0.8),
          ),
          const SizedBox(height: 14),
          const _SearchBar(),
          const SizedBox(height: 20),
          ValueListenableBuilder<List<OrderRecord>>(
            valueListenable: OrderStore.orders,
            builder: (context, orders, _) {
              final live = orders.where((o) => o.status == OrderStatus.onTheWay).toList();
              if (live.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: _ActiveOrder(order: live.first, onTap: onOpenOrders),
              );
            },
          ),
          const _PromoCard(),
          SectionHeader(
            title: 'Kategori layanan',
            action: 'Semua',
            onAction: () => _open(context, const CategoriesPage()),
          ),
          const SizedBox(height: 8),
          const _CategoryGrid(),
          const SizedBox(height: 20),
          DarkCallout(
            title: 'Butuh teknisi sekarang?',
            message: 'Kami carikan teknisi terdekat yang sedang tersedia.',
            button: 'Panggil',
            onPressed: () => _open(context, const NearbyTechniciansPage()),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Teknisi terdekat',
            action: 'Lihat peta',
            onAction: () => _open(context, const NearbyTechniciansPage()),
          ),
          const SizedBox(height: 8),
          const _TechnicianRow(),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Layanan populer',
            action: 'Lihat semua',
            onAction: () => _open(context, const ServiceListPage(title: 'Layanan populer')),
          ),
          const SizedBox(height: 4),
          ValueListenableBuilder<List<ServiceEntry>>(
            valueListenable: CatalogStore.popular,
            builder: (context, list, __) {
              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Layanan belum tersedia. Periksa koneksi ke server.',
                    style: AppText.body(13, color: AppColors.mute),
                  ),
                );
              }
              return Column(children: [for (final s in list) _ServiceRow(service: s)]);
            },
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  Future<void> _pickLocation(BuildContext context) async {
    final place = await Navigator.of(context).push<PickedPlace>(
      MaterialPageRoute(
        builder: (_) => LocationPickerPage(
          title: 'Teknisi datang ke',
          initial: userLocation.value.position,
        ),
      ),
    );
    if (place != null) {
      userLocation.value = place;
      AuthService.saveLocation(place);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => _pickLocation(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Teknisi datang ke', style: AppText.body(12, color: AppColors.mute)),
                  ValueListenableBuilder<PickedPlace>(
                    valueListenable: userLocation,
                    builder: (context, place, _) => Row(
                      children: [
                        Flexible(
                          child: Text(
                            place.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(14, weight: FontWeight.w700),
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: 'Notifikasi',
          child: Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: AppColors.line),
            ),
            child: InkWell(
              onTap: () => _open(context, const NotificationsPage()),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(Icons.notifications_none_rounded, size: 22),
                    Positioned(
                      top: 10,
                      right: 11,
                      child: ValueListenableBuilder<List<NotificationItem>>(
                        valueListenable: NotificationStore.items,
                        builder: (context, _, __) => NotificationStore.unreadCount == 0
                            ? const SizedBox.shrink()
                            : Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.orange,
                                  shape: BoxShape.circle,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatefulWidget {
  const _SearchBar();

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SearchPage(initialQuery: _controller.text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.teal, width: 2),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                onSubmitted: (_) => _search(),
                textInputAction: TextInputAction.search,
                style: AppText.body(14),
                decoration: InputDecoration(
                  hintText: 'AC tidak dingin, listrik korslet…',
                  hintStyle: AppText.body(14, color: AppColors.mute),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'Cari',
              child: Material(
                color: AppColors.orange,
                child: InkWell(
                  onTap: _search,
                  child: const SizedBox(
                    width: 52,
                    child: Center(child: Icon(Icons.search_rounded, color: AppColors.ink)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveOrder extends StatelessWidget {
  const _ActiveOrder({required this.order, required this.onTap});

  final OrderRecord order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
      child: Row(
        children: [
          const ImageSlot(width: 48, height: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pesanan aktif · ${order.serviceName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(12, color: AppColors.mute),
                ),
                const SizedBox(height: 2),
                Text(
                  '${order.technician.name} menuju lokasi',
                  style: AppText.body(14, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${order.etaMinutes ?? 0}',
                style: AppText.display(24, color: AppColors.tealDark, height: 1),
              ),
              Text('menit', style: AppText.body(12, color: AppColors.mute)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Banner promo: bisa digeser dan berpindah sendiri tiap 5 detik (berhenti sebentar bila disentuh).
class _PromoCard extends StatefulWidget {
  const _PromoCard();

  @override
  State<_PromoCard> createState() => _PromoCardState();
}

class _PromoCardState extends State<_PromoCard> {
  /// Rasio gambar banner (1200 x 514), supaya teks di dalam gambar tidak terpotong.
  static const _ratio = 1200 / 514;

  final _controller = PageController();
  Timer? _timer;
  int _page = 0;
  bool _touching = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _next());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    final count = CatalogStore.promos.value.length;
    if (_touching || count < 2 || !_controller.hasClients) return;
    _controller.animateToPage((_page + 1) % count,
        duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
  }

  void _openPromo(PromoEntry promo) {
    final slug = promo.serviceSlug;
    if (slug == null) return;
    final techId = promo.technicianId;
    if (techId != null) {
      _openTechnicianService(context, techId, slug);
      return;
    }
    for (final s in CatalogStore.services.value) {
      if (s.slug == slug) {
        _open(context, ServiceDetailPage(service: s));
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<PromoEntry>>(
      valueListenable: CatalogStore.promos,
      builder: (context, promos, _) {
        if (promos.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            children: [
              LayoutBuilder(
                builder: (context, c) => SizedBox(
                  height: (c.maxWidth - 4) / _ratio,
                  child: Listener(
                    onPointerDown: (_) => _touching = true,
                    onPointerUp: (_) => _touching = false,
                    onPointerCancel: (_) => _touching = false,
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: promos.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (_, i) => _slide(promos[i]),
                    ),
                  ),
                ),
              ),
              if (promos.length > 1) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < promos.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _page ? AppColors.teal : AppColors.lineStrong,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Judul dan ajakan pesan sudah tertulis di gambar banner, jadi kartu hanya menampilkan gambarnya.
  Widget _slide(PromoEntry promo) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        label: promo.title,
        button: true,
        child: AppCard(
          padding: EdgeInsets.zero,
          onTap: () => _openPromo(promo),
          child: promo.imageUrl != null
              ? Image.network(
                  promo.imageUrl!,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _titleOnly(promo),
                )
              : _titleOnly(promo),
        ),
      ),
    );
  }

  /// Cadangan bila gambar banner belum ada atau gagal dimuat.
  Widget _titleOnly(PromoEntry promo) {
    return Container(
      color: AppColors.tealDark,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        promo.title,
        style: AppText.display(20, weight: FontWeight.w700, color: Colors.white, height: 1.25),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<CategoryGroup>>(
      valueListenable: CatalogStore.categoryGroups,
      builder: (context, _, __) => _grid(context),
    );
  }

  Widget _grid(BuildContext context) {
    final items = CatalogStore.categories;
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          'Kategori belum tersedia. Periksa koneksi ke server.',
          style: AppText.body(13, color: AppColors.mute),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final itemWidth = ((constraints.maxWidth - gap * 3) / 4).floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: 14,
          children: [
            for (final c in [...items, const CategoryItem('Lainnya', Icons.grid_view_rounded)])
              SizedBox(
                width: itemWidth,
                child: InkWell(
                  onTap: () => _open(context, ServiceListPage(title: c.label)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 58,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Icon(c.icon, size: 26, color: AppColors.teal),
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

class _TechnicianRow extends StatelessWidget {
  const _TechnicianRow();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<NearbyTechnician>>(
      valueListenable: CatalogStore.nearby,
      builder: (context, _, __) {
        final list = technicians;
        if (list.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Belum ada teknisi terdaftar di sekitar lokasimu.',
              style: AppText.body(13, color: AppColors.mute),
            ),
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  SizedBox(width: 148, child: _TechnicianCard(tech: list[i])),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TechnicianCard extends StatelessWidget {
  const _TechnicianCard({required this.tech});

  final Technician tech;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => _open(context, TechnicianProfilePage(tech: tech)),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tech.photoUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.network(
                tech.photoUrl!,
                height: 112,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ImageSlot(height: 112, radius: 6),
              ),
            )
          else
            const ImageSlot(height: 112, radius: 6),
          const SizedBox(height: 8),
          Text(
            tech.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(14, weight: FontWeight.w700),
          ),
          Text(tech.skill, style: AppText.body(12, color: AppColors.mute)),
          const SizedBox(height: 8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              const Icon(Icons.star_rounded, size: 14),
              Text(tech.rating, style: AppText.body(12, weight: FontWeight.w700)),
              Text('· ${tech.distance}', style: AppText.body(12, color: AppColors.mute)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tech.price,
            style: AppText.body(13, weight: FontWeight.w700, color: AppColors.tealDark),
          ),
        ],
      ),
    );
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.service});

  final ServiceEntry service;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openPopular(context, service),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            ServiceImage(url: service.imageUrl, width: 56, height: 56),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service.name, style: AppText.body(14, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (service.technicianName != null) 'oleh ${shortName(service.technicianName!)}',
                      if (service.rating > 0) '★ ${service.rating.toStringAsFixed(1)}',
                      if (service.orders > 0) '${service.orders}x dipesan',
                    ].join(' · '),
                    style: AppText.body(12, color: AppColors.mute),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              rupiah(service.price),
              style: AppText.body(13, weight: FontWeight.w700, color: AppColors.tealDark),
            ),
          ],
        ),
      ),
    );
  }
}
