import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../home/presentation/pages/main_shell.dart';
import '../../../technician/presentation/pages/technician_shell.dart';
import '../../../../core/api/api_client.dart';
import '../../data/auth_service.dart';
import 'account_fields.dart';
import 'role_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  int _logoTaps = 0;

  // Ketuk logo 5 kali untuk mengatur alamat server (tidak tertanam di APK).
  void _onLogoTap() {
    _logoTaps++;
    if (_logoTaps >= 5) {
      _logoTaps = 0;
      _showServerDialog();
    }
  }

  Future<void> _showServerDialog() async {
    final controller = TextEditingController(text: AppConfig.apiBaseUrl);
    String? testResult;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Alamat server'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(hintText: 'http://192.168.1.10:8000/api'),
              ),
              const SizedBox(height: 8),
              Text(
                'Emulator Android: http://10.0.2.2:8000/api\nHP asli: http://IP-laptop:8000/api',
                style: AppText.body(12, color: AppColors.mute, height: 1.4),
              ),
              if (testResult != null) ...[
                const SizedBox(height: 8),
                Text(testResult!, style: AppText.body(12, weight: FontWeight.w700)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await AppConfig.saveApiBaseUrl(controller.text);
                try {
                  await ApiClient.get('/');
                  setDialogState(() => testResult = 'Terhubung ke ${AppConfig.apiBaseUrl}');
                } on ApiException catch (e) {
                  setDialogState(() => testResult = e.message);
                }
              },
              child: const Text('Simpan & tes'),
            ),
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Tutup')),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await _signIn(() => AuthService.login(_email.text.trim(), _password.text));
  }

  Future<void> _signIn(Future<AuthUser?> Function() login) async {
    setState(() => _loading = true);
    try {
      final user = await login();
      if (!mounted) return;
      if (user == null) {
        setState(() => _loading = false);
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => user.isTechnician ? const TechnicianShell() : const MainShell(),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _notReady(e.message);
    }
  }

  void _notReady(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.teal,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(onTap: _onLogoTap, child: const AppLogo(onDark: true)),
                      const SizedBox(height: 28),
                      Text(
                        'Selamat datang kembali',
                        style: AppText.display(26, color: Colors.white, height: 1.2, spacing: -0.4),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Masuk untuk memesan teknisi terpercaya di sekitarmu.',
                        style: AppText.body(14, color: Colors.white, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppField(
                          label: 'Email',
                          hint: 'Masukkan email',
                          icon: Icons.mail_outline_rounded,
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: Validators.email,
                        ),
                        const SizedBox(height: 16),
                        AppField(
                          label: 'Password',
                          hint: 'Masukkan password',
                          icon: Icons.lock_outline_rounded,
                          obscure: true,
                          controller: _password,
                          textInputAction: TextInputAction.done,
                          validator: (v) => Validators.required(v, 'Password'),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => _notReady('Fitur lupa kata sandi belum tersedia'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.tealDark,
                        minimumSize: const Size(44, 44),
                        textStyle: AppText.body(13, weight: FontWeight.w700),
                      ),
                      child: const Text('Lupa kata sandi?'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  PrimaryButton(label: _loading ? 'Memproses…' : 'Login', onPressed: _loading ? null : _submit),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(child: Divider(color: AppColors.line)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('atau', style: AppText.body(12, color: AppColors.mute)),
                      ),
                      const Expanded(child: Divider(color: AppColors.line)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  OutlineAppButton(
                    label: 'Lanjut dengan Google',
                    leading: Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.bg,
                        shape: BoxShape.circle,
                      ),
                      child: Text('G', style: AppText.body(13, weight: FontWeight.w800)),
                    ),
                    onPressed: _loading ? null : () => _signIn(AuthService.loginWithGoogle),
                  ),
                  const Spacer(),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('Belum terdaftar?', style: AppText.body(13, color: AppColors.mute)),
                          TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const RolePage()),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.tealDark,
                              minimumSize: const Size(44, 44),
                              textStyle: AppText.body(13, weight: FontWeight.w700),
                            ),
                            child: const Text('Daftar'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
