import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/messenger.dart';
import '../../core/utils/format.dart';
import '../../features/booking/domain/models/payment_methods.dart';
import 'app_widgets.dart';

/// Petunjuk bayar untuk pesanan non-tunai: kode QR (QRIS), aplikasi e-wallet, atau nomor virtual account bank.
/// Tampilan simulasi: belum tersambung ke penyedia pembayaran sungguhan.
class PaymentInstructions extends StatefulWidget {
  const PaymentInstructions({
    super.key,
    required this.method,
    required this.orderCode,
    required this.total,
    this.paid = false,
    this.onPay,
  });

  final String method;
  final String orderCode;
  final int total;

  /// Sudah dibayar: yang tampil hanya keterangan lunas, bukan petunjuk bayar.
  final bool paid;

  /// Aksi tombol "Bayar sekarang". Null = tombol tidak ditampilkan.
  final Future<void> Function()? onPay;

  @override
  State<PaymentInstructions> createState() => _PaymentInstructionsState();
}

class _PaymentInstructionsState extends State<PaymentInstructions> {
  bool _busy = false;

  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      await widget.onPay!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = PaymentMethod.byLabel(widget.method);
    if (m == null || m.kind == PaymentKind.cash) return const SizedBox.shrink();
    if (widget.paid) {
      return AppCard(
        color: AppColors.tealSoft,
        borderColor: AppColors.tealSoftLine,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.tealDark),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pembayaran berhasil', style: AppText.display(15, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${m.label} · ${rupiah(widget.total)}', style: AppText.body(12.5, color: AppColors.mute)),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final digits = widget.orderCode.replaceAll(RegExp(r'\D'), '').padLeft(8, '0');

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cara bayar · ${m.label}', style: AppText.display(15, weight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (m.kind == PaymentKind.qris) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: QrImageView(
                  data: 'FIXNEAR-QRIS|${widget.orderCode}|${widget.total}',
                  size: 200,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Pindai kode QR ini dengan aplikasi bank atau e-wallet apa pun yang mendukung QRIS.',
              style: AppText.body(12.5, height: 1.4),
            ),
          ] else if (m.kind == PaymentKind.ewallet) ...[
            _line('Buka aplikasi ${m.label}, pilih Bayar, lalu masukkan nomor tagihan berikut.'),
            const SizedBox(height: 10),
            _CopyRow(label: 'Nomor tagihan', value: '8001$digits'),
          ] else ...[
            _line('Transfer lewat ATM, m-banking, atau internet banking ke virtual account berikut.'),
            const SizedBox(height: 10),
            _CopyRow(label: 'Virtual account ${m.label.replaceFirst('Transfer ', '')}', value: '${m.vaPrefix}$digits'),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total bayar', style: AppText.body(13, color: AppColors.mute)),
              Text(rupiah(widget.total), style: AppText.display(15, weight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Simulasi: tombol bayar hanya menandai pesanan lunas, tidak ada uang sungguhan yang berpindah.',
            style: AppText.body(11.5, color: AppColors.mute),
          ),
          if (widget.onPay != null) ...[
            const SizedBox(height: 12),
            PrimaryButton(label: _busy ? 'Memproses...' : 'Bayar sekarang', onPressed: _busy ? null : _pay),
          ],
        ],
      ),
    );
  }

  Widget _line(String text) => Text(text, style: AppText.body(12.5, height: 1.4));
}

class _CopyRow extends StatelessWidget {
  const _CopyRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.body(11.5, color: AppColors.mute)),
                const SizedBox(height: 2),
                Text(value, style: AppText.display(16, weight: FontWeight.w800, spacing: 0.5)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Salin',
            icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.tealDark),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              showToast('Nomor disalin');
            },
          ),
        ],
      ),
    );
  }
}
