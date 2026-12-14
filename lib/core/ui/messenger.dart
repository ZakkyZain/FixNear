import 'package:flutter/material.dart';

/// Dipasang di MaterialApp supaya pesan bisa ditampilkan dari mana saja (mis. dari store).
final GlobalKey<ScaffoldMessengerState> rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Dipasang di MaterialApp supaya halaman bisa dibuka dari luar widget (mis. saat notifikasi sistem diketuk).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

void showToast(String message) {
  final messenger = rootMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
