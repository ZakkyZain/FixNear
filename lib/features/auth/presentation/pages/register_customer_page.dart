import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../home/presentation/pages/main_shell.dart';
import '../../data/auth_service.dart';
import 'account_fields.dart';
import 'auth_footer.dart';

class RegisterCustomerPage extends StatefulWidget {
  const RegisterCustomerPage({super.key});

  @override
  State<RegisterCustomerPage> createState() => _RegisterCustomerPageState();
}

class _RegisterCustomerPageState extends State<RegisterCustomerPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _wa = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _agree = false;
  bool _agreeError = false;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _wa, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _form.currentState?.validate() ?? false;
    setState(() => _agreeError = !_agree);
    if (!valid || !_agree) return;
    setState(() => _loading = true);
    try {
      await AuthService.registerCustomer(
        name: _name.text.trim(),
        email: _email.text.trim(),
        whatsapp: _wa.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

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
                    const SizedBox(height: 16),
                    Text('Buat akun Customer', style: AppText.display(26, height: 1.2, spacing: -0.4)),
                    const SizedBox(height: 6),
                    Text('Pesan teknisi perbaikan tanpa ribet.', style: AppText.body(13, color: AppColors.mute)),
                    const SizedBox(height: 20),
                    Form(
                      key: _form,
                      child: AccountFields(
                        name: _name,
                        email: _email,
                        whatsapp: _wa,
                        password: _password,
                        confirm: _confirm,
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => setState(() {
                        _agree = !_agree;
                        _agreeError = false;
                      }),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            value: _agree,
                            activeColor: AppColors.teal,
                            onChanged: (v) => setState(() {
                              _agree = v ?? false;
                              _agreeError = false;
                            }),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text.rich(
                                TextSpan(
                                  style: AppText.body(13, color: AppColors.ink, height: 1.45),
                                  children: [
                                    const TextSpan(text: 'Saya setuju dengan '),
                                    TextSpan(
                                      text: 'Syarat & Ketentuan',
                                      style: AppText.body(13, weight: FontWeight.w700, color: AppColors.tealDark),
                                    ),
                                    const TextSpan(text: ' dan '),
                                    TextSpan(
                                      text: 'Kebijakan Privasi',
                                      style: AppText.body(13, weight: FontWeight.w700, color: AppColors.tealDark),
                                    ),
                                    const TextSpan(text: ' FixNear.'),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_agreeError)
                      Padding(
                        padding: const EdgeInsets.only(left: 12, bottom: 8),
                        child: Text('Centang persetujuan untuk melanjutkan', style: AppText.body(12, color: AppColors.danger)),
                      ),
                    const SizedBox(height: 8),
                    PrimaryButton(label: _loading ? 'Memproses…' : 'Daftar', onPressed: _loading ? null : _submit),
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
