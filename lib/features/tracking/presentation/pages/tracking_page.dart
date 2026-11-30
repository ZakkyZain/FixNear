import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/geo.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../orders/domain/models/order.dart';
import '../../data/directions_service.dart';
import '../../data/tracking_service.dart';
import '../../domain/models/place.dart';

class TrackingPage extends StatefulWidget {
  const TrackingPage({
    super.key,
    required this.customer,
    this.orderId = 'FN-0001',
    this.technicianName = 'Budi S.',
    this.securityCode = '4821',
    this.service = const SimulatedTrackingService(),
  });

  final PickedPlace customer;
  final String orderId;
  final String technicianName;
  final String securityCode;
  final TrackingService service;

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  final _map = MapController();
  bool _mapReady = false;
  RouteInfo? _route;
  TrackingUpdate? _update;
  StreamSubscription<TrackingUpdate>? _sub;
  bool _follow = false;
  LatLng? _start; // posisi awal teknisi, dipakai selama rute masih dimuat

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _map.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final dest = widget.customer.position;
    final start = LatLng(dest.latitude + 0.011, dest.longitude - 0.009);
    _start = start;
    final route = await DirectionsService.route(start, dest);
    if (!mounted) return;
    setState(() => _route = route);
    _fitRoute();
    _sub = widget.service.track(orderId: widget.orderId, route: route).listen(_onUpdate);
  }

  void _onUpdate(TrackingUpdate u) {
    if (!mounted) return;
    setState(() => _update = u);
    if (_follow && _mapReady) _map.move(u.position, _map.camera.zoom);
  }

  Future<void> _fitRoute() async {
    final route = _route;
    if (route == null || !_mapReady) return;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    _map.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(route.points),
        padding: const EdgeInsets.all(72),
      ),
    );
  }

  void _toggleFollow() {
    setState(() => _follow = !_follow);
    final u = _update;
    if (_follow && u != null && _mapReady) _map.move(u.position, 16);
  }

  void _notReady(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    final route = _route;
    final u = _update;

    final markers = <Marker>[
      Marker(
        point: widget.customer.position,
        width: 44,
        height: 44,
        child: const _MapDot(icon: Icons.home_rounded, color: AppColors.tealDark),
      ),
      if (u != null || _start != null)
        Marker(
          point: u?.position ?? _start!,
          width: 44,
          height: 44,
          child: const _MapDot(icon: Icons.two_wheeler_rounded, color: AppColors.orange, dark: true),
        ),
    ];

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: widget.customer.position,
                    initialZoom: 14,
                    minZoom: 3,
                    maxZoom: 19,
                    onMapReady: () {
                      _mapReady = true;
                      _fitRoute();
                    },
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: AppConfig.tileUrl,
                      userAgentPackageName: AppConfig.packageName,
                    ),
                    if (route != null)
                      PolylineLayer(
                        polylines: [
                          Polyline(points: route.points, strokeWidth: 5, color: AppColors.teal),
                        ],
                      ),
                    MarkerLayer(markers: markers),
                    SimpleAttributionWidget(
                      source: const Text('OpenStreetMap contributors'),
                      alignment: Alignment.bottomLeft,
                    ),
                  ],
                ),
                Positioned(top: topInset + 12, left: 16, child: const AppBackButton()),
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MapButton(
                        icon: Icons.zoom_out_map_rounded,
                        tooltip: 'Tampilkan seluruh rute',
                        selected: false,
                        onPressed: _fitRoute,
                      ),
                      const SizedBox(height: 10),
                      _MapButton(
                        icon: Icons.gps_fixed_rounded,
                        tooltip: _follow ? 'Berhenti mengikuti teknisi' : 'Ikuti teknisi',
                        selected: _follow,
                        onPressed: _toggleFollow,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _InfoPanel(
            update: u,
            route: route,
            technicianName: widget.technicianName,
            securityCode: widget.securityCode,
            onChat: () {
              final order = OrderStore.find(widget.orderId);
              if (order == null) {
                _notReady('Percakapan belum tersedia');
              } else {
                openChat(context, order.technician, orderId: order.id);
              }
            },
            onCall: () => _notReady('Telepon teknisi belum dihubungkan'),
          ),
        ],
      ),
    );
  }
}

class _MapDot extends StatelessWidget {
  const _MapDot({required this.icon, required this.color, this.dark = false});

  final IconData icon;
  final Color color;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4)],
      ),
      child: Icon(icon, size: 20, color: dark ? AppColors.ink : Colors.white),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: selected ? AppColors.teal : Colors.white,
        elevation: 2,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: selected ? Colors.white : AppColors.teal),
          ),
        ),
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({
    required this.update,
    required this.route,
    required this.technicianName,
    required this.securityCode,
    required this.onChat,
    required this.onCall,
  });

  final TrackingUpdate? update;
  final RouteInfo? route;
  final String technicianName;
  final String securityCode;
  final VoidCallback onChat;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final arrived = update?.arrived ?? false;
    final meters = update?.remainingMeters ?? route?.distanceMeters;
    final seconds = update?.remainingSeconds ?? route?.durationSeconds;
    final etaText = arrived ? 'Tiba' : (seconds == null ? '…' : '${minutesFromSeconds(seconds)} mnt');
    final distText = arrived ? '0 m' : (meters == null ? '…' : formatDistance(meters));

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          arrived ? 'Teknisi tiba di lokasi' : '$technicianName menuju lokasi',
                          style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2),
                        ),
                        Text(
                          arrived ? 'Tunjukkan kode keamanan ke teknisi' : 'Estimasi jarak $distText',
                          style: AppText.body(12, color: AppColors.mute),
                        ),
                      ],
                    ),
                  ),
                  Text(etaText, style: AppText.display(20, color: AppColors.tealDark)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Text('Kode keamanan: ', style: AppText.body(12, color: AppColors.mute)),
                          Text(securityCode, style: AppText.display(14, weight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SquareIconButton(icon: Icons.chat_bubble_outline_rounded, tooltip: 'Chat', onPressed: onChat),
                  const SizedBox(width: 8),
                  SquareIconButton(icon: Icons.call_outlined, tooltip: 'Telepon', onPressed: onCall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
