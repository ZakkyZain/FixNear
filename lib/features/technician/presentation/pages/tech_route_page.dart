import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/geo.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../auth/data/auth_service.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../tracking/data/directions_service.dart';
import '../../../tracking/data/location_service.dart';
import '../../domain/models/job.dart';

/// Peta untuk teknisi: posisi GPS sendiri, alamat pelanggan, dan rute jalan di antaranya.
class TechRoutePage extends StatefulWidget {
  const TechRoutePage({super.key, required this.jobId});

  final String jobId;

  @override
  State<TechRoutePage> createState() => _TechRoutePageState();
}

class _TechRoutePageState extends State<TechRoutePage> {
  /// Hitung ulang rute bila posisi sudah bergeser sejauh ini dari titik awal rute (meter).
  static const _rerouteMeters = 150;

  final _map = MapController();
  bool _mapReady = false;
  bool _follow = false;
  bool _routing = false;
  LatLng? _me;
  LatLng? _routeFrom;
  RouteInfo? _route;
  String? _error;
  StreamSubscription<Position>? _sub;
  bool? _live;

  TechJob? get _job => TechJobStore.byId(widget.jobId);

  /// Setelah "Mulai menuju lokasi" posisi memakai GPS; sebelumnya titik awal = alamat usaha di profil
  /// (sama dengan yang dilihat pelanggan).
  bool get _isLive {
    final st = _job?.status;
    return st == JobStatus.onTheWay || st == JobStatus.working;
  }

  @override
  void initState() {
    super.initState();
    TechJobStore.jobs.addListener(_onJobs);
    _start();
  }

  void _onJobs() {
    if (!mounted || _live == null || _live == _isLive) return;
    _start(); // status berpindah antara sebelum dan sesudah berangkat
  }

  @override
  void dispose() {
    TechJobStore.jobs.removeListener(_onJobs);
    _sub?.cancel();
    _map.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final job = _job;
    if (job == null) return;

    await _sub?.cancel();
    _sub = null;
    final live = _isLive;
    _live = live;
    _routeFrom = null;

    if (!live) {
      // Sebelum berangkat: titik awal dari alamat usaha yang tersimpan di profil.
      var p = AuthSession.technician;
      if (p?.latitude == null) {
        try {
          await AuthService.fetchMe();
        } catch (_) {
          // ditangani di bawah
        }
        p = AuthSession.technician;
      }
      if (!mounted) return;
      final lat = p?.latitude, lng = p?.longitude;
      if (lat == null || lng == null) {
        setState(() => _error = 'Titik alamat usaha belum tersimpan. Atur lewat Akun > Ubah > Pilih di peta.');
        return;
      }
      setState(() {
        _me = LatLng(lat, lng);
        _error = null;
      });
      await _updateRoute(fit: true);
      return;
    }

    final res = await LocationService.current();
    if (!mounted) return;
    if (!res.ok) {
      setState(() => _error = res.message);
      return;
    }
    setState(() {
      _me = res.position;
      _error = null;
    });
    await _updateRoute(fit: true);

    _sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
    ).listen((p) {
      if (!mounted) return;
      final pos = LatLng(p.latitude, p.longitude);
      setState(() => _me = pos);
      if (_follow && _mapReady) _map.move(pos, _map.camera.zoom);
      final from = _routeFrom;
      if (from == null || distanceBetween(from, pos) > _rerouteMeters) _updateRoute();
    });
  }

  Future<void> _updateRoute({bool fit = false}) async {
    final job = _job;
    final me = _me;
    if (job == null || me == null || _routing) return;
    _routing = true;
    try {
      final route = await DirectionsService.route(me, job.destination);
      if (!mounted) return;
      setState(() {
        _route = route;
        _routeFrom = me;
      });
      if (fit) _fitRoute();
    } finally {
      _routing = false;
    }
  }

  void _fitRoute() {
    final job = _job;
    if (!_mapReady || job == null) return;
    final pts = <LatLng>[...?_route?.points, job.destination, if (_me != null) _me!];
    _map.fitCamera(
      CameraFit.bounds(bounds: LatLngBounds.fromPoints(pts), padding: const EdgeInsets.all(72)),
    );
  }

  void _toggleFollow() {
    setState(() => _follow = !_follow);
    final me = _me;
    if (_follow && me != null && _mapReady) _map.move(me, 16);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<TechJob>>(
      valueListenable: TechJobStore.jobs,
      builder: (context, _, __) {
        final job = _job;
        if (job == null) return const Scaffold(body: SizedBox.shrink());

        final topInset = MediaQuery.of(context).padding.top;
        final me = _me;
        final route = _route;
        final sharing = job.status == JobStatus.onTheWay;

        return Scaffold(
          body: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _map,
                      options: MapOptions(
                        initialCenter: job.destination,
                        initialZoom: 14,
                        minZoom: 3,
                        maxZoom: 19,
                        onMapReady: () {
                          _mapReady = true;
                          if (_route != null) _fitRoute();
                        },
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                      ),
                      children: [
                        TileLayer(urlTemplate: AppConfig.tileUrl, userAgentPackageName: AppConfig.packageName),
                        if (route != null)
                          PolylineLayer(
                            simplificationTolerance: 0,
                            polylines: [
                              Polyline(
                                points: route.points,
                                strokeWidth: 6,
                                color: AppColors.teal,
                                borderStrokeWidth: 2,
                                borderColor: Colors.white,
                                strokeCap: StrokeCap.round,
                                strokeJoin: StrokeJoin.round,
                              ),
                            ],
                          ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: job.destination,
                              width: 44,
                              height: 44,
                              child: const _Dot(icon: Icons.home_rounded, color: AppColors.tealDark),
                            ),
                            if (me != null)
                              Marker(
                                point: me,
                                width: 44,
                                height: 44,
                                child: const _Dot(icon: Icons.two_wheeler_rounded, color: AppColors.orange, dark: true),
                              ),
                          ],
                        ),
                        const SimpleAttributionWidget(
                          source: Text('OpenStreetMap contributors'),
                          alignment: Alignment.bottomLeft,
                        ),
                      ],
                    ),
                    Positioned(top: topInset + 12, left: 16, child: const AppBackButton()),
                    if (_error != null)
                      Positioned(
                        top: topInset + 12 + 52 + 8,
                        left: 16,
                        right: 16,
                        child: Material(
                          color: Colors.white,
                          elevation: 2,
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(child: Text(_error!, style: AppText.body(12, color: AppColors.danger))),
                                TextButton(onPressed: _start, child: const Text('Coba lagi')),
                              ],
                            ),
                          ),
                        ),
                      ),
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
                            tooltip: _follow ? 'Berhenti mengikuti posisiku' : 'Ikuti posisiku',
                            selected: _follow,
                            onPressed: _toggleFollow,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _Panel(
                job: job,
                route: route,
                sharing: sharing,
                onChat: () => openChatWithUser(context, job.customerId),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.job, required this.route, required this.sharing, required this.onChat});

  final TechJob job;
  final RouteInfo? route;
  final bool sharing;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final r = route;
    final summary = r == null
        ? 'Menghitung rute…'
        : '${formatDistance(r.distanceMeters)} · ${minutesFromSeconds(r.durationSeconds)} mnt'
            '${r.estimated ? ' (perkiraan garis lurus)' : ''} · ${r.points.length} titik';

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
                          'Menuju ${job.customerName}',
                          style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2),
                        ),
                        Text(summary, style: AppText.body(12, color: AppColors.mute)),
                        const SizedBox(height: 2),
                        Text(
                          job.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(11, color: AppColors.mute),
                        ),
                      ],
                    ),
                  ),
                  SquareIconButton(icon: Icons.chat_bubble_outline_rounded, tooltip: 'Chat pelanggan', onPressed: onChat),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  sharing
                      ? 'Posisimu dibagikan ke pelanggan selama menuju lokasi.'
                      : 'Titik awal: alamat usahamu. Tekan "Mulai menuju lokasi" di detail order agar posisi GPS-mu dibagikan ke pelanggan.',
                  style: AppText.body(12, color: AppColors.mute),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.icon, required this.color, this.dark = false});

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
  const _MapButton({required this.icon, required this.tooltip, required this.selected, required this.onPressed});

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
          child: SizedBox(width: 48, height: 48, child: Icon(icon, color: selected ? Colors.white : AppColors.teal)),
        ),
      ),
    );
  }
}
