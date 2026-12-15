import 'package:flutter/material.dart';

import '../../../../core/state/user_location.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../auth/data/auth_service.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../orders/presentation/pages/orders_page.dart';
import '../../../catalog/data/catalog_store.dart';
import 'home_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    CatalogStore.loadAll();
    userLocation.addListener(_onLocationChanged);
  }

  @override
  void dispose() {
    userLocation.removeListener(_onLocationChanged);
    super.dispose();
  }

  // Jarak teknisi bergantung pada lokasi pelanggan, jadi muat ulang saat lokasi diganti.
  void _onLocationChanged() => CatalogStore.loadNearby(quiet: true);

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
          HomePage(onOpenOrders: () => setState(() => _index = 1)),
          const OrdersPage(),
          const ChatPage(),
          AccountPage(onLogout: _logout),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
      ),
    );
  }
}
