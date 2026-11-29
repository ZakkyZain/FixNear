import 'package:flutter/material.dart';

import '../../../../shared/widgets/app_widgets.dart';

class Validators {
  static String? required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null;

  static String? email(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return 'Email wajib diisi';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text);
    return ok ? null : 'Format email belum benar';
  }

  static String? whatsapp(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Nomor WhatsApp wajib diisi';
    if (digits.length < 9 || digits.length > 13) return 'Nomor WhatsApp belum benar';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password wajib diisi';
    if (v.length < 8) return 'Minimal 8 karakter';
    return null;
  }
}

class AccountFields extends StatelessWidget {
  const AccountFields({
    super.key,
    required this.name,
    required this.email,
    required this.whatsapp,
    required this.password,
    required this.confirm,
  });

  final TextEditingController name;
  final TextEditingController email;
  final TextEditingController whatsapp;
  final TextEditingController password;
  final TextEditingController confirm;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(
          label: 'Nama lengkap',
          hint: 'Masukkan nama lengkap',
          icon: Icons.person_outline_rounded,
          controller: name,
          textInputAction: TextInputAction.next,
          validator: (v) => Validators.required(v, 'Nama lengkap'),
        ),
        const SizedBox(height: 16),
        AppField(
          label: 'Email',
          hint: 'nama@gmail.com',
          icon: Icons.mail_outline_rounded,
          controller: email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          validator: Validators.email,
        ),
        const SizedBox(height: 16),
        AppField(
          label: 'Nomor WhatsApp',
          hint: '8xxxxxxxxxx',
          icon: Icons.phone_outlined,
          prefixLabel: '+62',
          controller: whatsapp,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          validator: Validators.whatsapp,
        ),
        const SizedBox(height: 16),
        AppField(
          label: 'Password',
          hint: 'Minimal 8 karakter',
          icon: Icons.lock_outline_rounded,
          obscure: true,
          controller: password,
          textInputAction: TextInputAction.next,
          validator: Validators.password,
        ),
        const SizedBox(height: 16),
        AppField(
          label: 'Konfirmasi password',
          hint: 'Ulangi password',
          icon: Icons.lock_outline_rounded,
          obscure: true,
          controller: confirm,
          textInputAction: TextInputAction.done,
          validator: (v) => v == password.text ? null : 'Konfirmasi password tidak sama',
        ),
      ],
    );
  }
}
