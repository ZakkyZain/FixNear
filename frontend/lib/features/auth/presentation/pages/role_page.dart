import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import 'auth_footer.dart';
import 'register_customer_page.dart';
import 'register_technician_page.dart';

class RolePage extends StatelessWidget {
  const RolePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(alignment: Alignment.centerLeft, child: AppBackButton()),
                    const SizedBox(height: 20),
                    Text('Daftar sebagai apa?', style: AppText.display(26, height: 1.2, spacing: -0.4)),
                    const SizedBox(height: 8),
                    Text(
                      'Pilih peran anda. Anda bisa mengubahnya nanti lewat pengaturan akun.',
                      style: AppText.body(13, color: AppColors.mute, height: 1.45),
                    ),
                    const SizedBox(height: 20),
                    _RoleCard(
                      title: 'Customer',
                      description: 'Cari dan pesan teknisi untuk perbaikan di rumahmu',
                      icon: Icons.person_outline_rounded,
                      tint: AppColors.tealSoft,
                      borderColor: AppColors.teal,
                      benefits: const [
                        'Pesan teknisi terdekat dalam hitungan menit',
                        'Garansi pengerjaan dan pembayaran aman',
                      ],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const RegisterCustomerPage()),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _RoleCard(
                      title: 'Teknisi',
                      description: 'Terima pesanan perbaikan dan kembangkan usahamu',
                      icon: Icons.build_outlined,
                      tint: AppColors.orangeSoft,
                      borderColor: AppColors.line,
                      benefits: const [
                        'Dapatkan pesanan dari pelanggan di sekitarmu',
                        'Atur sendiri layanan, tarif, dan jadwalmu',
                      ],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const RegisterTechnicianPage()),
                      ),
                    ),
                    const Spacer(),
                    const LoginFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.tint,
    required this.borderColor,
    required this.benefits,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color tint;
  final Color borderColor;
  final List<String> benefits;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      borderColor: borderColor,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 26, color: AppColors.tealDark),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.display(18, weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(description, style: AppText.body(13, color: AppColors.mute, height: 1.4)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: AppColors.mute),
            ],
          ),
          const SizedBox(height: 14),
          for (final b in benefits)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.check_rounded, size: 16, color: AppColors.teal),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(b, style: AppText.body(13, color: AppColors.ink, height: 1.4)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
