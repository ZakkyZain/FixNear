import 'package:flutter/material.dart';

import '../../../../shared/widgets/app_widgets.dart';
import '../../../auth/data/auth_service.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import 'tech_account_page.dart';
import 'tech_earnings_page.dart';
import 'tech_home_page.dart';
import 'tech_orders_page.dart';

class TechnicianShell extends StatefulWidget {
  const TechnicianShell({super.key});

  @override
  State<TechnicianShell> createState() => _TechnicianShellState();
}

class _TechnicianShellState extends State<TechnicianShell> {
  static const _navItems = [
    NavItemData('Beranda', Icons.home_outlined, Icons.home_rounded),
    NavItemData('Orderan', Icons.assignment_outlined, Icons.assignment_rounded),
    NavItemData('Pesan', Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded),
    NavItemData('Pendapatan', Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded),
    NavItemData('Akun', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  int _index = 0;

  void _logout() {
    AuthService.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          TechHomePage(onOpenOrders: () => setState(() => _index = 1)),
          const TechOrdersPage(),
          const ChatPage(showHelp: false),
          const TechEarningsPage(),
          TechAccountPage(onLogout: _logout),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        index: _index,
        items: _navItems,
        onChanged: (i) => setState(() => _index = i),
      ),
    );
  }
}
