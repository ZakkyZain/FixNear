import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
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
  Timer? _timer;

  BookingDraft get d => widget.draft;

  @override
  void initState() {
    super.initState();
    _timer = Timer(Duration(seconds: d.asap ? 4 : 3), _finish);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _radar.dispose();
    super.dispose();
  }

  void _finish() {
    if (!mounted) return;
    final tech = d.matchTechnician();
    final order = OrderRecord(
      id: OrderStore.nextId(),
      serviceName: d.service.name,
      packageLabel: d.package.label,
      technician: tech,
      address: d.address,
      scheduleLabel: d.asap ? 'Hari ini, secepatnya' : d.scheduleLabel,
      price: d.total,
      status: d.asap ? OrderStatus.onTheWay : OrderStatus.scheduled,
      units: d.units,
      etaMinutes: d.asap ? d.etaFor(tech) : null,
      notes: d.problemSummary,
      photos: d.photos,
      payment: d.payment,
      asap: d.asap,
    );
    OrderStore.add(order);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => BookingSuccessPage(orderId: order.id)),
    );
  }

  void _cancel() {
    _timer?.cancel();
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
                          SimpleAttributionWidget(
                            source: const Text('OpenStreetMap contributors'),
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
