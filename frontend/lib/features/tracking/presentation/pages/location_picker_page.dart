import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/geo.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../data/location_service.dart';
import '../../domain/models/place.dart';

class LocationPickerPage extends StatefulWidget {
  const LocationPickerPage({super.key, required this.initial, this.title = 'Pilih lokasi'});

  final LatLng initial;
  final String title;

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  final _search = TextEditingController();
  final _map = MapController();
  Timer? _debounce;
  late LatLng _center = widget.initial;
  LatLng? _me;
  PickedPlace? _place;
  bool _resolving = true;
  bool _locating = false;
  bool _searching = false;
  bool _tileError = false;

  @override
  void initState() {
    super.initState();
    _resolve(_center);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _map.dispose();
    super.dispose();
  }

  void _onMoved(MapCamera camera, bool hasGesture) {
    if (distanceBetween(camera.center, _center) < 1) return;
    _center = camera.center;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_resolving) setState(() => _resolving = true);
    });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () => _resolve(_center));
  }

  Future<void> _resolve(LatLng target) async {
    final place = await LocationService.reverse(target);
    if (!mounted || target != _center) return;
    setState(() {
      _place = place;
      _resolving = false;
    });
  }

  Future<void> _goToMyLocation() async {
    setState(() => _locating = true);
    final result = await LocationService.current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (!result.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          action: result.failure == LocationFailure.deniedForever
              ? const SnackBarAction(label: 'Pengaturan', onPressed: Geolocator.openAppSettings)
              : result.failure == LocationFailure.serviceOff
                  ? const SnackBarAction(label: 'Aktifkan', onPressed: Geolocator.openLocationSettings)
                  : null,
        ),
      );
      return;
    }
    setState(() => _me = result.position);
    _map.move(result.position!, 17);
  }

  Future<void> _submitSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _searching = true);
    final found = await LocationService.search(q);
    if (!mounted) return;
    setState(() => _searching = false);
    if (found == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alamat tidak ditemukan. Coba tulis lebih lengkap.')),
      );
      return;
    }
    _map.move(found, 17);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: widget.initial,
                    initialZoom: 16,
                    minZoom: 3,
                    maxZoom: 19,
                    onPositionChanged: _onMoved,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: AppConfig.tileUrl,
                      userAgentPackageName: AppConfig.packageName,
                      errorTileCallback: (tile, error, stackTrace) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && !_tileError) setState(() => _tileError = true);
                        });
                      },
                    ),
                    if (_me != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _me!,
                            width: 22,
                            height: 22,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF2F6BFF),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3),
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SimpleAttributionWidget(
                      source: Text('OpenStreetMap contributors'),
                      alignment: Alignment.bottomLeft,
                    ),
                  ],
                ),
                const IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 48),
                      child: Icon(Icons.location_on_rounded, size: 48, color: AppColors.teal),
                    ),
                  ),
                ),
                Positioned(
                  top: topInset + 12,
                  left: 16,
                  right: 16,
                  child: Row(
                    children: [
                      const AppBackButton(),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Material(
                          color: Colors.white,
                          elevation: 2,
                          borderRadius: BorderRadius.circular(10),
                          child: TextField(
                            controller: _search,
                            textInputAction: TextInputAction.search,
                            onSubmitted: _submitSearch,
                            style: AppText.body(14),
                            decoration: InputDecoration(
                              hintText: 'Cari alamat atau nama tempat',
                              hintStyle: AppText.body(14, color: AppColors.mute),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              suffixIcon: _searching
                                  ? const Padding(
                                      padding: EdgeInsets.all(14),
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      ),
                                    )
                                  : IconButton(
                                      tooltip: 'Cari',
                                      icon: const Icon(Icons.search_rounded),
                                      onPressed: () => _submitSearch(_search.text),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_tileError)
                  Positioned(
                    top: topInset + 12 + 52 + 8,
                    left: 16,
                    right: 16,
                    child: Material(
                      color: Colors.white,
                      elevation: 2,
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                        child: Row(
                          children: [
                            const Icon(Icons.wifi_off_rounded, size: 18, color: AppColors.danger),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Peta belum bisa dimuat. Periksa koneksi internet.',
                                style: AppText.body(12, height: 1.4),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() => _tileError = false);
                                _map.move(_center, _map.camera.zoom);
                              },
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: Tooltip(
                    message: 'Lokasi saya',
                    child: Material(
                      color: Colors.white,
                      elevation: 2,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _locating ? null : _goToMyLocation,
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: _locating
                              ? const Padding(
                                  padding: EdgeInsets.all(14),
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.my_location_rounded, color: AppColors.teal),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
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
                    Text(widget.title, style: AppText.body(12, weight: FontWeight.w700, color: AppColors.mute)),
                    const SizedBox(height: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 62),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.location_on_outlined, size: 20, color: AppColors.teal),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _resolving ? 'Mencari alamat…' : (_place?.address ?? '-'),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(14, weight: FontWeight.w600, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: 'Konfirmasi lokasi',
                      onPressed: (_resolving || _place == null)
                          ? null
                          : () => Navigator.of(context).pop(_place),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
