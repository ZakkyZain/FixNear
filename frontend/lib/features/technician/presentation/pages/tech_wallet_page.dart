import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../domain/models/job.dart';
import '../../domain/models/wallet.dart';

/// Dompet teknisi: saldo dari pesanan yang dibayar lewat aplikasi, penarikan ke rekening, dan riwayatnya.
/// Simulasi: tidak ada uang sungguhan yang berpindah.
class TechWalletPage extends StatefulWidget {
  const TechWalletPage({super.key});

  @override
  State<TechWalletPage> createState() => _TechWalletPageState();
}

class _TechWalletPageState extends State<TechWalletPage> {
  @override
  void initState() {
    super.initState();
    WalletStore.refresh();
  }

  Future<void> _withdraw(WalletSummary w) async {
    if (w.balance < w.minWithdraw) {
      showToast('Saldo belum cukup. Minimal penarikan ${rupiah(w.minWithdraw)}');
      return;
    }
    final done = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) => _WithdrawForm(wallet: w),
    );
    if (done != null) {
      showToast(done);
      TechJobStore.refresh(); // angka saldo di halaman pendapatan ikut diperbarui
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<WalletSummary?>(
          valueListenable: WalletStore.summary,
          builder: (context, w, _) => RefreshIndicator(
            onRefresh: WalletStore.refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const SubPageBar(title: 'Dompet'),
                const SizedBox(height: 16),
                AppCard(
                  color: AppColors.tealDark,
                  borderColor: AppColors.tealDark,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Saldo dapat ditarik', style: AppText.body(12, color: AppColors.onDarkMute)),
                      const SizedBox(height: 6),
                      Text(w == null ? '-' : rupiah(w.balance), style: AppText.display(28, color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(
                        'Upah pesanan non-tunai yang sudah dibayar pelanggan dan selesai dikerjakan.',
                        style: AppText.body(12, color: AppColors.onDarkMute, height: 1.4),
                      ),
                      const SizedBox(height: 14),
                      PrimaryButton(
                        label: 'Tarik saldo',
                        background: Colors.white,
                        foreground: AppColors.tealDark,
                        onPressed: w == null ? null : () => _withdraw(w),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    children: [
                      SummaryRow(label: 'Total pemasukan', value: w == null ? '-' : rupiah(w.earned)),
                      const SizedBox(height: 8),
                      SummaryRow(label: 'Total ditarik', value: w == null ? '-' : rupiah(w.withdrawn)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Simulasi: penarikan dianggap langsung terkirim, tidak ada uang sungguhan yang berpindah. '
                  'Pesanan tunai tidak masuk dompet karena uangnya sudah kamu terima langsung.',
                  style: AppText.body(11.5, color: AppColors.mute, height: 1.4),
                ),
                const SizedBox(height: 24),
                Text('Riwayat', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
                const SizedBox(height: 12),
                if (w == null)
                  Text('Memuat...', style: AppText.body(13, color: AppColors.mute))
                else if (w.transactions.isEmpty)
                  Text('Belum ada transaksi.', style: AppText.body(13, color: AppColors.mute))
                else
                  for (final t in w.transactions) ...[
                    _TxRow(tx: t),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TxRow extends StatelessWidget {
  const _TxRow({required this.tx});

  final WalletTx tx;

  @override
  Widget build(BuildContext context) {
    final out = tx.isWithdrawal;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            out ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
            color: out ? AppColors.danger : AppColors.tealDark,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  out ? tx.note : (tx.orderCode == null ? tx.note : 'Upah pesanan ${tx.orderCode}'),
                  style: AppText.body(13, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  [tx.dateLabel, if (tx.accountMasked != null) tx.accountMasked!].join(' · '),
                  style: AppText.body(11.5, color: AppColors.mute),
                ),
              ],
            ),
          ),
          Text(
            '${out ? '-' : '+'}${rupiah(tx.amount)}',
            style: AppText.body(13, weight: FontWeight.w700, color: out ? AppColors.danger : AppColors.tealDark),
          ),
        ],
      ),
    );
  }
}

class _WithdrawForm extends StatefulWidget {
  const _WithdrawForm({required this.wallet});

  final WalletSummary wallet;

  @override
  State<_WithdrawForm> createState() => _WithdrawFormState();
}

class _WithdrawFormState extends State<_WithdrawForm> {
  final _key = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _number = TextEditingController();
  final _name = TextEditingController();
  late String _bank = widget.wallet.banks.first;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_amount, _number, _name]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _saving = true);
    final amount = int.parse(_amount.text);
    try {
      await WalletStore.withdraw(
        amount: amount,
        bank: _bank,
        accountNumber: _number.text.trim(),
        accountName: _name.text.trim(),
      );
      if (mounted) Navigator.pop(context, 'Penarikan ${rupiah(amount)} ke $_bank berhasil (simulasi)');
    } on ApiException catch (e) {
      showToast(e.message);
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec(String label, {String? prefix, String? hint}) =>
      InputDecoration(labelText: label, prefixText: prefix, hintText: hint, border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) {
    final w = widget.wallet;
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tarik saldo', style: AppText.display(18, weight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('Saldo ${rupiah(w.balance)} · minimal ${rupiah(w.minWithdraw)}', style: AppText.body(12.5, color: AppColors.mute)),
              const SizedBox(height: 16),
              Text('Tujuan', style: AppText.body(12, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final b in w.banks)
                    ChoiceChip(label: Text(b), selected: _bank == b, onSelected: (_) => setState(() => _bank = b)),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _number,
                keyboardType: TextInputType.number,
                inputFormatters: digits,
                decoration: _dec('Nomor rekening / e-wallet', hint: 'Contoh: 1234567890'),
                validator: (v) => RegExp(r'^\d{6,20}$').hasMatch(v ?? '') ? null : 'Nomor harus 6 sampai 20 angka',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: _dec('Nama pemilik'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Nama pemilik wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amount,
                keyboardType: TextInputType.number,
                inputFormatters: digits,
                decoration: _dec('Jumlah penarikan', prefix: 'Rp '),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null) return 'Masukkan jumlah penarikan';
                  if (n < w.minWithdraw) return 'Minimal ${rupiah(w.minWithdraw)}';
                  if (n > w.balance) return 'Melebihi saldo';
                  return null;
                },
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _amount.text = '${w.balance}',
                  child: const Text('Tarik semua saldo'),
                ),
              ),
              const SizedBox(height: 4),
              PrimaryButton(label: _saving ? 'Memproses...' : 'Tarik saldo', onPressed: _saving ? null : _submit),
            ],
          ),
        ),
      ),
    );
  }
}
