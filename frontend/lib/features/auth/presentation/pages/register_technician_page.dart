import 'package:flutter/material.dart';

import '../../../../core/state/user_location.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../catalog/data/catalog_store.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/map_preview.dart';
import '../../../tracking/data/location_service.dart';
import '../../../tracking/domain/models/place.dart';
import '../../../tracking/presentation/pages/location_picker_page.dart';
import '../../../technician/presentation/pages/technician_shell.dart';
import '../../data/auth_service.dart';
import 'account_fields.dart';
import 'auth_footer.dart';

class RegisterTechnicianPage extends StatefulWidget {
  const RegisterTechnicianPage({super.key, this.fromCustomer = false});

  /// True bila dibuka dari akun pelanggan yang sedang masuk: akun teknisi harus memakai email baru.
  final bool fromCustomer;

  @override
  State<RegisterTechnicianPage> createState() => _RegisterTechnicianPageState();
}

class _RegisterTechnicianPageState extends State<RegisterTechnicianPage> {
  static const _titles = ['Daftar sebagai Teknisi', 'Data usaha', 'Area layanan'];
  static const _stepNames = ['Data akun', 'Usaha dan keahlian', 'Lokasi dan wilayah'];
  /// Kategori keahlian dari server (tabel categories), bukan daftar tetap di aplikasi.
  List<String> get _categories => [for (final c in CatalogStore.categories) c.label];

  void _onCategories() => setState(() {});
  static const _areas = ['Surabaya Selatan', 'Surabaya Timur', 'Sidoarjo'];

  final _keys = [GlobalKey<FormState>(), GlobalKey<FormState>(), GlobalKey<FormState>()];
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _wa = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _business = TextEditingController();
  final _description = TextEditingController();
  final _rate = TextEditingController();
  final _address = TextEditingController();
  final _area = TextEditingController();
  String? _category;
  int _step = 0;
  PickedPlace? _picked;
  bool _locating = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    CatalogStore.categoryGroups.addListener(_onCategories);
    if (CatalogStore.categories.isEmpty) CatalogStore.loadCategories(quiet: true);
  }

  @override
  void dispose() {
    CatalogStore.categoryGroups.removeListener(_onCategories);
    for (final c in [
      _name, _email, _wa, _password, _confirm,
      _business, _description, _rate, _address, _area,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _next() {
    if (!(_keys[_step].currentState?.validate() ?? false)) return;
    if (_step == 2 && _picked == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih lokasi di peta atau gunakan lokasi saya')),
      );
      return;
    }
    if (_step < 2) {
      setState(() => _step++);
    } else {
      _finish();
    }
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).maybePop();
    } else {
      setState(() => _step--);
    }
  }

  Future<void> _finish() async {
    final place = _picked!;
    setState(() => _loading = true);
    try {
      await AuthService.registerTechnician(
        name: _name.text.trim(),
        email: _email.text.trim(),
        whatsapp: _wa.text.trim(),
        password: _password.text,
        businessName: _business.text.trim(),
        category: _category!,
        description: _description.text.trim(),
        rateFrom: _rate.text.trim(),
        address: _address.text.trim(),
        area: _area.text.trim(),
        latitude: place.position.latitude,
        longitude: place.position.longitude,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        // Galat data akun (misalnya email sudah terdaftar) dikoreksi di langkah pertama.
        if (e.errors.keys.any(const {'name', 'email', 'whatsapp', 'password'}.contains)) _step = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const TechnicianShell()),
      (route) => false,
    );
  }

  void _apply(PickedPlace place) {
    setState(() {
      _picked = place;
      _address.text = place.address;
      if (_area.text.trim().isEmpty && place.area != null) _area.text = place.area!;
      _locating = false;
    });
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    final result = await LocationService.current();
    if (!mounted) return;
    if (!result.ok) {
      setState(() => _locating = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
      return;
    }
    final place = await LocationService.reverse(result.position!);
    if (!mounted) return;
    _apply(place);
  }

  Future<void> _openPicker() async {
    final place = await Navigator.of(context).push<PickedPlace>(
      MaterialPageRoute(
        builder: (_) => LocationPickerPage(
          title: 'Lokasi usaha anda',
          initial: _picked?.position ?? userLocation.value.position,
        ),
      ),
    );
    if (place != null && mounted) _apply(place);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) setState(() => _step--);
      },
      child: Scaffold(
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
                      Align(alignment: Alignment.centerLeft, child: AppBackButton(onPressed: _back)),
                      const SizedBox(height: 16),
                      Text(_titles[_step], style: AppText.display(26, height: 1.2, spacing: -0.4)),
                      const SizedBox(height: 14),
                      _StepBar(step: _step, name: _stepNames[_step]),
                      const SizedBox(height: 20),
                      if (_step == 0) _stepAccount(),
                      if (_step == 1) _stepBusiness(),
                      if (_step == 2) _stepArea(),
                      const SizedBox(height: 20),
                      _buttons(),
                      const Spacer(),
                      const LoginFooter(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buttons() {
    if (_step == 0) return PrimaryButton(label: 'Lanjut', onPressed: _next);
    return Row(
      children: [
        Expanded(child: OutlineAppButton(label: 'Kembali', onPressed: _back)),
        const SizedBox(width: 10),
        Expanded(
          child: PrimaryButton(
            label: _step == 2 ? (_loading ? 'Memproses…' : 'Daftar') : 'Lanjut',
            onPressed: _loading ? null : _next,
          ),
        ),
      ],
    );
  }

  Widget _stepAccount() {
    return Form(
      key: _keys[0],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.fromCustomer) ...[
            AppCard(
              color: AppColors.tealSoft,
              borderColor: AppColors.tealSoft,
              child: Text(
                'Akun teknisi terpisah dari akun pelanggan. Gunakan email baru yang belum pernah terdaftar di FixNear.',
                style: AppText.body(12.5, height: 1.4),
              ),
            ),
            const SizedBox(height: 16),
          ],
          AccountFields(
            name: _name,
            email: _email,
            whatsapp: _wa,
            password: _password,
            confirm: _confirm,
          ),
        ],
      ),
    );
  }

  Widget _stepBusiness() {
    return Form(
      key: _keys[1],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
            initialValue: _categories.contains(_category) ? _category : null,
            isExpanded: true,
            hint: Text(_categories.isEmpty ? 'Memuat kategori…' : 'Pilih kategori', style: AppText.body(14, color: AppColors.mute)),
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
            helper: 'Tarif final bisa berbeda tergantung kondisi di lokasi.',
            validator: (v) => Validators.required(v, 'Tarif'),
          ),
        ],
      ),
    );
  }

  Widget _stepArea() {
    return Form(
      key: _keys[2],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppField(
            label: 'Alamat atau domisili',
            hint: 'Masukkan alamat lengkap',
            icon: Icons.location_on_outlined,
            controller: _address,
            lines: 3,
            validator: (v) => Validators.required(v, 'Alamat'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton.icon(
                onPressed: _locating ? null : _useMyLocation,
                icon: _locating
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location_rounded, size: 18),
                label: Text(_locating ? 'Mencari lokasi…' : 'Gunakan lokasi saya'),
                style: _linkStyle,
              ),
              TextButton.icon(
                onPressed: _openPicker,
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('Pilih di peta'),
                style: _linkStyle,
              ),
            ],
          ),
          const SizedBox(height: 4),
          MapPreview(
            position: _picked?.position ?? userLocation.value.position,
            height: 140,
            onTap: _openPicker,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _picked == null
                  ? 'Ketuk peta untuk memilih titik lokasi.'
                  : 'Titik lokasi tersimpan. Ketuk peta untuk mengubah.',
              style: AppText.body(12, color: AppColors.mute),
            ),
          ),
          const SizedBox(height: 16),
          AppField(
            label: 'Wilayah layanan',
            hint: 'Contoh: Surabaya selatan',
            icon: Icons.map_outlined,
            controller: _area,
            validator: (v) => Validators.required(v, 'Wilayah layanan'),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in _areas)
                ActionChip(
                  label: Text(a),
                  onPressed: () => setState(() => _area.text = a),
                  backgroundColor: AppColors.tealSoft,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  labelStyle: AppText.body(12, weight: FontWeight.w700, color: AppColors.tealDark),
                ),
            ],
          ),
        ],
      ),
    );
  }

  ButtonStyle get _linkStyle => TextButton.styleFrom(
        foregroundColor: AppColors.tealDark,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        textStyle: AppText.body(13, weight: FontWeight.w700),
      );
}

class _StepBar extends StatelessWidget {
  const _StepBar({required this.step, required this.name});

  final int step;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= step ? AppColors.teal : AppColors.line,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Langkah ${step + 1} dari 3 · $name',
          style: AppText.body(12, weight: FontWeight.w600, color: AppColors.mute),
        ),
      ],
    );
  }
}
