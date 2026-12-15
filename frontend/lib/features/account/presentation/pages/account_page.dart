import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../auth/data/auth_service.dart';
import '../../../auth/presentation/pages/register_technician_page.dart';
import '../../../address/presentation/pages/saved_addresses_page.dart';
import '../../../favorite/presentation/pages/favorites_page.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../../orders/presentation/pages/warranty_list_page.dart';
import '../../../voucher/presentation/pages/vouchers_page.dart';
import 'edit_profile_page.dart';
import 'payment_methods_page.dart';
import '../../../../shared/widgets/app_widgets.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          Text('Akun', style: AppText.display(28, height: 1.1, spacing: -0.6)),
          const SizedBox(height: 20),
          ValueListenableBuilder<AuthUser?>(
            valueListenable: AuthSession.userNotifier,
            builder: (context, user, _) => Row(
            children: [
              UserAvatar(size: 64, url: user?.photoUrl),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.name ?? 'Pengguna', style: AppText.display(20, weight: FontWeight.w700, spacing: -0.2)),
                    const SizedBox(height: 2),
                    Text(user == null ? '' : '+${user.whatsapp}', style: AppText.body(12, color: AppColors.mute)),
                    Text(user?.email ?? '', style: AppText.body(12, color: AppColors.mute)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EditProfilePage()),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.tealDark,
                  minimumSize: const Size(44, 44),
                  textStyle: AppText.body(13, weight: FontWeight.w700),
                ),
                child: const Text('Ubah', style: TextStyle(decoration: TextDecoration.underline)),
              ),
            ],
            ),
          ),
          const SizedBox(height: 20),
          DarkCallout(
            title: 'Punya keahlian memperbaiki?',
            message: 'Daftar sebagai mitra teknisi FixNear.',
            button: 'Daftar',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RegisterTechnicianPage(fromCustomer: true)),
            ),
          ),
          const SizedBox(height: 24),
          _Group(title: 'Akun saya', rows: [
            _MenuData('Alamat tersimpan', Icons.location_on_outlined, page: () => const SavedAddressesPage()),
            _MenuData('Metode pembayaran', Icons.account_balance_wallet_outlined, page: () => const PaymentMethodsPage()),
            _MenuData('Voucher & promo', Icons.local_offer_outlined, page: () => const VouchersPage()),
            _MenuData('Teknisi favorit', Icons.favorite_border_rounded, page: () => const FavoritesPage()),
          ]),
          const SizedBox(height: 20),
          _Group(title: 'Bantuan', rows: [
            const _MenuData('Pusat bantuan', Icons.help_outline_rounded),
            _MenuData('Klaim garansi', Icons.verified_user_outlined, page: () => const WarrantyListPage()),
            const _MenuData('Syarat & ketentuan', Icons.description_outlined),
          ]),
          const SizedBox(height: 20),
          _Group(title: 'Pengaturan', rows: [
            _MenuData('Notifikasi', Icons.notifications_none_rounded, page: () => const NotificationsPage()),
            const _MenuData('Bahasa', Icons.language_rounded),
          ]),
          const SizedBox(height: 24),
          OutlineAppButton(
            label: 'Keluar',
            foreground: AppColors.danger,
            onPressed: onLogout,
          ),
        ],
      ),
    );
  }
}

class _MenuData {
  const _MenuData(this.label, this.icon, {this.page});
  final String label;
  final IconData icon;

  /// Halaman yang dibuka saat menu diketuk. Null = belum tersedia.
  final Widget Function()? page;
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.rows});

  final String title;
  final List<_MenuData> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: AppText.body(12, weight: FontWeight.w700, color: AppColors.mute)),
        const SizedBox(height: 4),
        for (var i = 0; i < rows.length; i++)
          InkWell(
            onTap: rows[i].page == null
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => rows[i].page!())),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  Icon(rows[i].icon, size: 22, color: AppColors.teal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(rows[i].label, style: AppText.body(14, weight: FontWeight.w500)),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.mute),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
