import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../voucher/data/voucher_store.dart';
import '../../../voucher/domain/models/voucher.dart';
import '../../domain/models/booking_draft.dart';
import '../../domain/models/payment_methods.dart';
import 'booking_flow.dart';
import 'booking_searching_page.dart';

class BookingSummaryPage extends StatefulWidget {
  const BookingSummaryPage({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingSummaryPage> createState() => _BookingSummaryPageState();
}

class _BookingSummaryPageState extends State<BookingSummaryPage> {
  final _voucher = TextEditingController();
  String? _voucherMessage;
  bool _voucherOk = false;

  BookingDraft get d => widget.draft;

  @override
  void initState() {
    super.initState();
    if (d.voucherApplied) {
      _voucher.text = d.voucherCode!;
      _voucherOk = true;
      _voucherMessage = 'Voucher dipakai: -${rupiah(d.discount)}';
    }
    // Daftar voucher untuk pilihan cepat; gagal dimuat tidak mengganggu, kode tetap bisa diketik.
    VoucherStore.refresh().catchError((_) {});
  }

  @override
  void dispose() {
    _voucher.dispose();
    super.dispose();
  }

  /// Periksa kode ke server (aturan minimal belanja, masa berlaku, dan sekali pakai ada di sana).
  Future<void> _applyVoucher([String? code]) async {
    final c = (code ?? _voucher.text).trim().toUpperCase();
    if (c.isEmpty) return;
    _voucher.text = c;
    try {
      final r = await VoucherStore.check(c, d.subtotal);
      if (!mounted) return;
      setState(() {
        d.voucherCode = r.code;
        d.voucherDiscount = r.discount;
        _voucherOk = true;
        _voucherMessage = 'Voucher dipakai: -${rupiah(r.discount)}';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        d.voucherCode = null;
        d.voucherDiscount = 0;
        _voucherOk = false;
        _voucherMessage = e.message;
      });
    }
  }

  void _order() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => BookingSearchingPage(draft: d)),
    );
  }

  void _backToStep1() => Navigator.of(context).popUntil((r) => r.settings.name == bookingStartRoute);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total', style: AppText.body(12, color: AppColors.mute)),
                Text(rupiah(d.total), style: AppText.display(18, weight: FontWeight.w700, color: AppColors.tealDark)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(child: PrimaryButton(label: 'Pesan sekarang', onPressed: _order)),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Pesan layanan'),
            const SizedBox(height: 16),
            const StepBar(step: 3, total: 3, name: 'Ringkasan & pembayaran'),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _EditableRow(
                    title: '${d.service.name} · ${d.units} unit',
                    subtitle: '${d.package.label} · ${d.problemSummary}',
                    onEdit: () => Navigator.of(context).pop(),
                  ),
                  const Divider(height: 24, color: AppColors.line),
                  _EditableRow(
                    title: d.scheduleLabel,
                    subtitle: d.chosenTech == null ? 'Teknisi dipilih otomatis' : 'Teknisi: ${d.chosenTech!.name}',
                    onEdit: _backToStep1,
                  ),
                  const Divider(height: 24, color: AppColors.line),
                  _EditableRow(
                    title: d.address.address,
                    subtitle: d.landmark.isEmpty ? 'Tanpa catatan alamat' : d.landmark,
                    onEdit: _backToStep1,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _voucher,
                    textCapitalization: TextCapitalization.characters,
                    style: AppText.body(14),
                    decoration: InputDecoration(
                      hintText: 'Masukkan kode voucher',
                      hintStyle: AppText.body(14, color: AppColors.mute),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.lineStrong, width: 1.2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.teal, width: 2),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PrimaryButton(label: 'Pakai', expand: false, onPressed: () => _applyVoucher()),
              ],
            ),
            if (_voucherMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _voucherMessage!,
                  style: AppText.body(
                    12,
                    weight: FontWeight.w600,
                    color: _voucherOk ? AppColors.tealDark : AppColors.danger,
                  ),
                ),
              ),
            ValueListenableBuilder<List<Voucher>?>(
              valueListenable: VoucherStore.vouchers,
              builder: (context, list, _) {
                final usable = [for (final v in list ?? const <Voucher>[]) if (v.usableFor(d.subtotal)) v];
                if (usable.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final v in usable)
                        ActionChip(
                          label: Text('${v.code} · -${rupiah(v.discount)}'),
                          onPressed: () => _applyVoucher(v.code),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Text('Metode pembayaran', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            for (final g in PaymentMethod.groups.entries) ...[
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Text(g.key, style: AppText.body(12.5, weight: FontWeight.w700, color: AppColors.mute)),
              ),
              for (final p in g.value) ...[
                ChoiceTile(
                  label: p.label,
                  selected: d.payment == p.label,
                  onTap: () => setState(() => d.payment = p.label),
                ),
                const SizedBox(height: 8),
              ],
            ],
            const SizedBox(height: 16),
            Text('Rincian biaya', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                children: [
                  SummaryRow(label: 'Biaya layanan', value: rupiah(d.subtotal)),
                  const SizedBox(height: 8),
                  SummaryRow(label: 'Biaya perjalanan', value: rupiah(d.travelFee)),
                  const SizedBox(height: 8),
                  SummaryRow(label: 'Biaya aplikasi', value: rupiah(d.appFee)),
                  if (d.discount > 0) ...[
                    const SizedBox(height: 8),
                    SummaryRow(label: 'Diskon', value: '-${rupiah(d.discount)}', color: AppColors.tealDark),
                  ],
                  const Divider(height: 24, color: AppColors.line),
                  SummaryRow(label: 'Total', value: rupiah(d.total), bold: true),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Dengan memesan, anda menyetujui Syarat & Ketentuan dan Kebijakan Pembatalan FixNear.',
              style: AppText.body(12, color: AppColors.mute, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableRow extends StatelessWidget {
  const _EditableRow({required this.title, required this.subtitle, required this.onEdit});

  final String title;
  final String subtitle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.body(13, weight: FontWeight.w700, height: 1.35)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(12, color: AppColors.mute, height: 1.4),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onEdit,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.tealDark,
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            textStyle: AppText.body(12, weight: FontWeight.w700),
          ),
          child: const Text('Ubah'),
        ),
      ],
    );
  }
}
