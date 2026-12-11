import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/retry_message.dart';
import '../../data/voucher_store.dart';
import '../../domain/models/voucher.dart';

/// Daftar voucher yang bisa dipakai. Kode dimasukkan di halaman pemesanan (atau dipilih dari sana).
class VouchersPage extends StatefulWidget {
  const VouchersPage({super.key});

  @override
  State<VouchersPage> createState() => _VouchersPageState();
}

class _VouchersPageState extends State<VouchersPage> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await VoucherStore.refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<List<Voucher>?>(
          valueListenable: VoucherStore.vouchers,
          builder: (context, list, _) => RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const SubPageBar(title: 'Voucher & promo'),
                const SizedBox(height: 16),
                if (list == null && _error != null)
                  RetryMessage(message: _error!, onRetry: _load)
                else if (list == null)
                  const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: CircularProgressIndicator()))
                else if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: Text('Belum ada voucher.', textAlign: TextAlign.center, style: AppText.body(13, color: AppColors.mute)),
                  )
                else ...[
                  Text(
                    'Salin kode, lalu masukkan di halaman ringkasan pemesanan.',
                    style: AppText.body(12.5, color: AppColors.mute, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  for (final v in list) ...[
                    _VoucherCard(voucher: v),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VoucherCard extends StatelessWidget {
  const _VoucherCard({required this.voucher});

  final Voucher voucher;

  @override
  Widget build(BuildContext context) {
    final v = voucher;
    final notes = [
      if (v.minSubtotal > 0) 'Min. layanan ${rupiah(v.minSubtotal)}',
      if (v.expiryLabel != null) 'Sampai ${v.expiryLabel}',
    ];
    return Opacity(
      opacity: v.used ? 0.55 : 1,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_offer_outlined, color: AppColors.teal),
                const SizedBox(width: 10),
                Expanded(child: Text(v.title, style: AppText.display(15, weight: FontWeight.w700))),
                Text('-${rupiah(v.discount)}', style: AppText.body(14, weight: FontWeight.w800, color: AppColors.tealDark)),
              ],
            ),
            if (v.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(v.description, style: AppText.body(12.5, color: AppColors.mute, height: 1.4)),
            ],
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(notes.join(' · '), style: AppText.body(11.5, color: AppColors.mute)),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(8)),
                  child: Text(v.code, style: AppText.display(14, weight: FontWeight.w800, spacing: 0.6)),
                ),
                const Spacer(),
                if (v.used)
                  Text('Sudah dipakai', style: AppText.body(12.5, weight: FontWeight.w600, color: AppColors.mute))
                else
                  TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: v.code));
                      showToast('Kode ${v.code} disalin');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Salin kode'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
