import 'package:flutter/material.dart';

/// Dipasang di MaterialApp supaya pesan bisa ditampilkan dari mana saja (mis. dari store).
final GlobalKey<ScaffoldMessengerState> rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

void showToast(String message) {
  final messenger = rootMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
