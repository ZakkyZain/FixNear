import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'core/ui/local_notifier.dart';
import 'core/ui/messenger.dart';
import 'features/auth/data/auth_service.dart';
import 'features/notifications/open_notification.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/home/presentation/pages/main_shell.dart';
import 'features/technician/presentation/pages/technician_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  await LocalNotifier.init(openNotificationFromPayload);
  final user = await AuthService.restoreSession();
  runApp(FixNearApp(home: user == null ? const LoginPage() : (user.isTechnician ? const TechnicianShell() : const MainShell())));
}

class FixNearApp extends StatelessWidget {
  const FixNearApp({super.key, required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FixNear',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootMessengerKey,
      navigatorKey: rootNavigatorKey,
      theme: AppTheme.light,
      // Bahasa Indonesia untuk kalender dan pemilih tanggal.
      locale: const Locale('id'),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: home,
    );
  }
}
