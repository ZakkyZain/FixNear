import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../auth/data/auth_service.dart';
import '../../../auth/presentation/pages/account_fields.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  // Sama dengan daftar di form pendaftaran teknisi dan di server.
  static const _categories = [
    'Servis AC',
    'Listrik',
    'Saluran Air',
    'Elektronik',
    'Furnitur',
    'Atap & Bangunan',
    'Cat & Tembok',
  ];

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _wa = TextEditingController();
  final _business = TextEditingController();
  final _description = TextEditingController();
  final _rate = TextEditingController();
  final _address = TextEditingController();
  final _area = TextEditingController();
  String? _category;

  late final bool _isTechnician;
  bool _loadingProfile = false;
  bool _saving = false;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final user = AuthSession.user!;
    _isTechnician = user.isTechnician;
    _name.text = user.name;
    _wa.text = user.whatsapp.startsWith('62') ? user.whatsapp.substring(2) : user.whatsapp;
    if (_isTechnician) {
      final profile = AuthSession.technician;
      if (profile != null) {
        _fill(profile);
      } else {
        _loadProfile();
      }
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _wa, _business, _description, _rate, _address, _area]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(TechnicianProfile t) {
    _business.text = t.businessName;
    _description.text = t.description;
    _rate.text = rupiah(t.rateFrom).replaceFirst('Rp ', '');
    _address.text = t.address;
    _area.text = t.area;
    _category = _categories.contains(t.category) ? t.category : null;
  }

  Future<void> _loadProfile() async {
    setState(() => _loadingProfile = true);
    try {
      await AuthService.fetchMe();
      if (!mounted) return;
      final profile = AuthSession.technician;
      if (profile != null) _fill(profile);
    } on AuthException catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      await AuthService.uploadPhoto(await picked.readAsBytes(), picked.name);
      if (mounted) _toast('Foto profil diperbarui');
    } on AuthException catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await AuthService.updateProfile(
        name: _name.text.trim(),
        whatsapp: _wa.text.trim(),
        businessName: _isTechnician ? _business.text.trim() : null,
        category: _isTechnician ? _category : null,
        description: _isTechnician ? _description.text.trim() : null,
        rateFrom: _isTechnician ? _rate.text.trim() : null,
        address: _isTechnician ? _address.text.trim() : null,
        area: _isTechnician ? _area.text.trim() : null,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('Profil disimpan')));
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _toast(e.message);
    }
  }

  Widget _avatar() {
    return Center(
      child: ValueListenableBuilder<AuthUser?>(
        valueListenable: AuthSession.userNotifier,
        builder: (context, user, _) => Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                UserAvatar(size: 96, radius: 48, url: user?.photoUrl),
                if (_uploading)
                  Container(
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(color: Colors.black38, shape: BoxShape.circle),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: _uploading ? null : _pickPhoto,
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: Text(user?.photoUrl == null ? 'Pasang foto' : 'Ganti foto'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.tealDark,
                minimumSize: const Size(44, 44),
                textStyle: AppText.body(13, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _businessFields() {
    if (_loadingProfile) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        Text('Data usaha', style: AppText.body(15, weight: FontWeight.w700)),
        const SizedBox(height: 14),
        AppField(
          label: 'Nama usaha',
          hint: 'Contoh: Budi Teknik AC',
          icon: Icons.work_outline_rounded,
          controller: _business,
          textInputAction: TextInputAction.next,
          validator: (v) => Validators.required(v, 'Nama usaha'),
        ),
        const SizedBox(height: 16),
        Text('Kategori keahlian', style: AppText.body(12, weight: FontWeight.w700)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: _category,
          isExpanded: true,
          hint: Text('Pilih kategori', style: AppText.body(14, color: AppColors.mute)),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          style: AppText.body(14),
          dropdownColor: Colors.white,
          items: [for (final c in _categories) DropdownMenuItem(value: c, child: Text(c))],
          onChanged: (v) => setState(() => _category = v),
          validator: (v) => v == null ? 'Pilih kategori keahlian' : null,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            prefixIcon: const Icon(Icons.sell_outlined, size: 20, color: AppColors.mute),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.lineStrong, width: 1.2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.teal, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 16),
        AppField(
          label: 'Deskripsi jasa',
          hint: 'Jelaskan layanan yang kamu tawarkan',
          controller: _description,
          lines: 4,
          maxLength: 300,
          validator: (v) => Validators.required(v, 'Deskripsi jasa'),
        ),
        const SizedBox(height: 16),
        AppField(
          label: 'Tarif jasa mulai dari',
          hint: 'Contoh: 50.000',
          prefixLabel: 'Rp',
          controller: _rate,
          keyboardType: TextInputType.number,
          validator: (v) => Validators.required(v, 'Tarif'),
        ),
        const SizedBox(height: 16),
        AppField(
          label: 'Alamat atau domisili',
          hint: 'Masukkan alamat lengkap',
          icon: Icons.location_on_outlined,
          controller: _address,
          lines: 3,
          validator: (v) => Validators.required(v, 'Alamat'),
        ),
        const SizedBox(height: 16),
        AppField(
          label: 'Wilayah layanan',
          hint: 'Contoh: Surabaya Selatan',
          icon: Icons.map_outlined,
          controller: _area,
          textInputAction: TextInputAction.done,
          validator: (v) => Validators.required(v, 'Wilayah layanan'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthSession.user?.email ?? '';
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          children: [
            const Align(alignment: Alignment.centerLeft, child: AppBackButton()),
            const SizedBox(height: 16),
            Text('Edit profil', style: AppText.display(26, height: 1.2, spacing: -0.4)),
            const SizedBox(height: 20),
            _avatar(),
            const SizedBox(height: 20),
            Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppField(
                    label: 'Nama lengkap',
                    hint: 'Masukkan nama lengkap',
                    icon: Icons.person_outline_rounded,
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    validator: (v) => Validators.required(v, 'Nama lengkap'),
                  ),
                  const SizedBox(height: 16),
                  AppField(
                    label: 'Nomor WhatsApp',
                    hint: '8xxxxxxxxxx',
                    icon: Icons.phone_outlined,
                    prefixLabel: '+62',
                    controller: _wa,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    validator: Validators.whatsapp,
                  ),
                  const SizedBox(height: 8),
                  Text('Email: $email (tidak dapat diubah)', style: AppText.body(12, color: AppColors.mute)),
                  if (_isTechnician) _businessFields(),
                ],
              ),
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: _saving ? 'Menyimpan…' : 'Simpan',
              onPressed: (_saving || _uploading || _loadingProfile) ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
