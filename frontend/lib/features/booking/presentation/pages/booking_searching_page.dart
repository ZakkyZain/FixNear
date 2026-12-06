import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../orders/data/order_api.dart';
import '../../../orders/domain/models/order.dart';
import '../../domain/models/booking_draft.dart';
import 'booking_success_page.dart';

class BookingSearchingPage extends StatefulWidget {
  const BookingSearchingPage({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingSearchingPage> createState() => _BookingSearchingPageState();
}

class _BookingSearchingPageState extends State<BookingSearchingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _radar =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  Timer? _poll;
  String? _code;
  bool _done = false;
  bool _cancelled = false;
  bool _checking = false;
  int _elapsed = 0;

  BookingDraft get d => widget.draft;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _radar.dispose();
    super.dispose();
  }

  /// Kirim pesanan ke server. Pesanan "secepatnya" ditunggu sampai teknisi menerima;
  /// pesanan terjadwal langsung ke halaman hasil dan menunggu konfirmasi di daftar pesanan.
  Future<void> _start() async {
    final String code;
    try {
      code = await OrderApi.create(d);
    } on ApiException catch (e) {
      if (!mounted) return;
      showToast(e.message);
      Navigator.of(context).pop();
      return;
    }
    _code = code;
    if (_cancelled) {
      await _cancelOnServer(code);
      return;
    }
    if (!mounted) return;
    if (!d.asap) {
      _goSuccess();
      return;
    }
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _check());
  }

  Future<void> _check() async {
    final code = _code;
    if (code == null || _done || _checking) return;
    _checking = true;
    final status = await OrderApi.statusOf(code);
    _checking = false;
    if (!mounted || _done) return;
    _elapsed += 3;
    // Berhenti menunggu setelah 90 detik; pesanan tetap mencari teknisi di daftar pesanan.
    if ((status != null && status != OrderStatus.searching) || _elapsed >= 90) {
      await OrderStore.refresh();
      if (mounted && !_done) _goSuccess();
    }
  }

  void _goSuccess() {
    _done = true;
    _poll?.cancel();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => BookingSuccessPage(orderId: _code!)),
    );
  }

  Future<void> _cancelOnServer(String code) async {
    try {
      await OrderApi.cancel(code, reason: 'Pencarian dibatalkan pelanggan');
    } on ApiException catch (e) {
      showToast(e.message);
    }
  }

  Future<void> _cancel() async {
    _cancelled = true;
    _poll?.cancel();
    final code = _code;
    if (code != null) await _cancelOnServer(code);
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Text(
                d.asap ? 'Mencari teknisi' : 'Menunggu konfirmasi',
                style: AppText.display(28, height: 1.1, spacing: -0.6),
              ),
              const SizedBox(height: 20),
              Container(
                height: 300,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    IgnorePointer(
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: d.address.position,
                          initialZoom: 15,
                          interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: AppConfig.tileUrl,
                            userAgentPackageName: AppConfig.packageName,
                          ),
                          const SimpleAttributionWidget(
                            source: Text('OpenStreetMap contributors'),
                            alignment: Alignment.bottomLeft,
                          ),
                        ],
                      ),
                    ),
                    IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _radar,
                        builder: (context, _) => CustomPaint(
                          painter: _RadarPainter(_radar.value),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                    const Center(child: Icon(Icons.home_rounded, size: 28, color: AppColors.tealDark)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                d.asap ? 'Mencari teknisi terdekat…' : 'Menunggu konfirmasi teknisi…',
                textAlign: TextAlign.center,
                style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2),
              ),
              const SizedBox(height: 6),
              Text(
                d.asap
                    ? 'Biasanya butuh beberapa menit. Jangan tutup halaman ini.'
                    : 'Kami akan memberi tahu anda setelah teknisi menerima jadwal.',
                textAlign: TextAlign.center,
                style: AppText.body(12, color: AppColors.mute, height: 1.45),
              ),
              const SizedBox(height: 20),
              ServiceMiniCard(title: d.service.name, subtitle: '${d.package.label} · ${rupiah(d.total)}'),
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    SummaryRow(label: 'Jadwal', value: d.scheduleLabel),
                    const SizedBox(height: 6),
                    SummaryRow(label: 'Alamat', value: d.address.address),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              OutlineAppButton(label: 'Batalkan pencarian', onPressed: _cancel),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxRadius = size.shortestSide / 2;
    for (var i = 0; i < 3; i++) {
      final t = (progress + i / 3) % 1;
      final alpha = (1 - t) * 0.5;
      canvas.drawCircle(
        center,
        maxRadius * t,
        Paint()..color = Color.fromRGBO(14, 124, 123, alpha * 0.25),
      );
      canvas.drawCircle(
        center,
        maxRadius * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Color.fromRGBO(14, 124, 123, alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.progress != progress;
}
