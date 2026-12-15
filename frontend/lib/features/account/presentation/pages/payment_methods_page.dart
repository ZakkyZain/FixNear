import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../auth/data/auth_service.dart';
import '../../../booking/domain/models/payment_methods.dart';

/// Pilih metode pembayaran bawaan. Tersimpan di akun, jadi ikut ke perangkat lain.
class PaymentMethodsPage extends StatefulWidget {
  const PaymentMethodsPage({super.key});

  @override
  State<PaymentMethodsPage> createState() => _PaymentMethodsPageState();
}

class _PaymentMethodsPageState extends State<PaymentMethodsPage> {
  bool _saving = false;

  Future<void> _set(String label) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await AuthService.setDefaultPayment(label);
      showToast('Metode bawaan: $label');
    } on AuthException catch (e) {
      showToast(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<AuthUser?>(
          valueListenable: AuthSession.userNotifier,
          builder: (context, user, _) {
            final current = user?.defaultPayment;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const SubPageBar(title: 'Metode pembayaran'),
                const SizedBox(height: 12),
                Text(
                  'Metode yang dipilih di sini otomatis terpilih saat kamu memesan. Tetap bisa diganti di halaman pemesanan.',
                  style: AppText.body(12.5, color: AppColors.mute, height: 1.4),
                ),
                const SizedBox(height: 8),
                for (final g in PaymentMethod.groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 8),
                    child: Text(g.key, style: AppText.body(12.5, weight: FontWeight.w700, color: AppColors.mute)),
                  ),
                  for (final p in g.value) ...[
                    ChoiceTile(label: p.label, selected: current == p.label, onTap: () => _set(p.label)),
                    const SizedBox(height: 8),
                  ],
                ],
                const SizedBox(height: 8),
                Text(
                  'Simulasi: pembayaran belum tersambung ke penyedia sungguhan.',
                  style: AppText.body(11.5, color: AppColors.mute),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
