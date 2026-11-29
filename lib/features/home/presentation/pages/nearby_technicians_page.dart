import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/state/user_location.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../data/subpage_data.dart';
import 'technician_profile_page.dart';

class NearbyTechniciansPage extends StatefulWidget {
  const NearbyTechniciansPage({super.key, this.pickMode = false});

  final bool pickMode;

  @override
  State<NearbyTechniciansPage> createState() => _NearbyTechniciansPageState();
}

class _NearbyTechniciansPageState extends State<NearbyTechniciansPage> {
  static const _tabs = ['Semua', 'Rating tertinggi', 'Terdekat', 'Tersedia sekarang'];

  final _map = MapController();
  bool _mapReady = false;
  int _tab = 0;
  int? _selected;

  LatLng get _center => userLocation.value.position;

  LatLng _pointOf(NearbyTechnician t) => LatLng(_center.latitude + t.dLat, _center.longitude + t.dLng);

  List<NearbyTechnician> get _items {
    final list = [...nearbyTechnicians];
    switch (_tab) {
      case 1:
        list.sort((a, b) => b.tech.rating.compareTo(a.tech.rating));
      case 2:
        list.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      case 3:
        list.removeWhere((t) => !t.availableNow);
    }
    return list;
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _select(int index, List<NearbyTechnician> items) {
    setState(() => _selected = index);
    if (_mapReady) _map.move(_pointOf(items[index]), 16);
  }

  void _openProfile(NearbyTechnician t) {
    if (widget.pickMode) {
      Navigator.of(context).pop(t.tech);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TechnicianProfilePage(tech: t.tech)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final selected = (_selected != null && _selected! < items.length) ? _selected : null;
    final allPoints = [_center, for (final t in nearbyTechnicians) _pointOf(t)];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            SubPageBar(title: widget.pickMode ? 'Pilih teknisi' : 'Teknisi terdekat'),
            const SizedBox(height: 16),
            UnderlineTabs(
              labels: _tabs,
              index: _tab,
              onChanged: (i) => setState(() {
                _tab = i;
                _selected = null;
              }),
            ),
            const SizedBox(height: 16),
            Container(
              height: 240,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.line),
              ),
              child: FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCameraFit: CameraFit.bounds(
                    bounds: LatLngBounds.fromPoints(allPoints),
                    padding: const EdgeInsets.all(40),
                  ),
                  minZoom: 3,
                  maxZoom: 19,
                  onMapReady: () => _mapReady = true,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: AppConfig.tileUrl,
                    userAgentPackageName: AppConfig.packageName,
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _center,
                        width: 40,
                        height: 40,
                        child: const _Dot(
                          color: AppColors.tealDark,
                          child: Icon(Icons.home_rounded, size: 20, color: Colors.white),
                        ),
                      ),
                      for (var i = 0; i < items.length; i++)
                        Marker(
                          point: _pointOf(items[i]),
                          width: 40,
                          height: 40,
                          child: GestureDetector(
                            onTap: () => _select(i, items),
                            child: _Dot(
                              color: i == selected ? AppColors.orange : AppColors.teal,
                              child: Text(
                                '${i + 1}',
                                style: AppText.body(
                                  13,
                                  weight: FontWeight.w800,
                                  color: i == selected ? AppColors.ink : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SimpleAttributionWidget(
                    source: const Text('OpenStreetMap contributors'),
                    alignment: Alignment.bottomLeft,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${items.length} teknisi di sekitar',
                    style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2),
                  ),
                ),
                Text('Radius 3 km', style: AppText.body(12, color: AppColors.mute)),
              ],
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Belum ada teknisi yang tersedia sekarang.',
                    style: AppText.body(13, color: AppColors.mute),
                  ),
                ),
              ),
            for (var i = 0; i < items.length; i++) ...[
              _TechCard(
                number: i + 1,
                item: items[i],
                selected: i == selected,
                onTap: () => _select(i, items),
                onChoose: () => _openProfile(items[i]),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4)],
      ),
      child: child,
    );
  }
}

class _TechCard extends StatelessWidget {
  const _TechCard({
    required this.number,
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onChoose,
  });

  final int number;
  final NearbyTechnician item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final t = item.tech;
    return AppCard(
      onTap: onTap,
      borderColor: selected ? AppColors.teal : AppColors.line,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const ImageSlot(width: 56, height: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$number. ${t.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(14, weight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                MetaLine(rating: t.rating, rest: t.skill),
                const SizedBox(height: 2),
                Text(
                  '${t.distance} · tiba ${item.etaMinutes} menit · ${t.price.toLowerCase()}',
                  style: AppText.body(12, color: AppColors.mute, height: 1.4),
                ),
                if (!item.availableNow)
                  Text(
                    'Sedang mengerjakan pesanan lain',
                    style: AppText.body(11, color: AppColors.danger),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PrimaryButton(label: 'Pilih', height: 44, expand: false, onPressed: onChoose),
        ],
      ),
    );
  }
}
