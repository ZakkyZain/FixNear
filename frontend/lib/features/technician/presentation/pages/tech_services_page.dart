import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../catalog/domain/models/catalog_models.dart';

/// Layanan dan harga yang ditawarkan teknisi sendiri. Pelanggan melihat dan memilihnya di profil teknisi.
class TechServicesPage extends StatefulWidget {
  const TechServicesPage({super.key});

  @override
  State<TechServicesPage> createState() => _TechServicesPageState();
}

class _TechServicesPageState extends State<TechServicesPage> {
  List<ServiceEntry>? _services;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ApiClient.get('/my-services');
      if (!mounted) return;
      setState(() {
        _services = [for (final s in data['services'] as List) ServiceEntry.fromJson(s as Map<String, dynamic>)];
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _edit([ServiceEntry? s]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) => _ServiceForm(service: s),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(ServiceEntry s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus layanan?'),
        content: Text('"${s.name}" tidak akan tampil lagi bagi pelanggan. Riwayat pesanan tetap aman.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiClient.delete('/my-services/${s.slug}');
      _load();
    } on ApiException catch (e) {
      showToast(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _services;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah layanan'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
            children: [
              const SubPageBar(title: 'Layanan & harga saya'),
              const SizedBox(height: 8),
              Text(
                'Tambahkan layanan yang kamu kerjakan beserta harganya. Pelanggan memilihnya dari profilmu.',
                style: AppText.body(13, color: AppColors.mute, height: 1.4),
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Text(_error!, style: AppText.body(13, color: AppColors.danger))
              else if (list == null)
                const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
              else if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: Text('Belum ada layanan. Tekan "Tambah layanan".', style: AppText.body(13, color: AppColors.mute))),
                ),
              for (final s in list ?? const <ServiceEntry>[]) ...[
                AppCard(
                  onTap: () => _edit(s),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.name, style: AppText.body(14, weight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text('${rupiah(s.price)} · ${s.minutes} menit', style: AppText.body(12.5, color: AppColors.mute)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                        onPressed: () => _delete(s),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceForm extends StatefulWidget {
  const _ServiceForm({this.service});

  final ServiceEntry? service;

  @override
  State<_ServiceForm> createState() => _ServiceFormState();
}

class _ServiceFormState extends State<_ServiceForm> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.service?.name ?? '');
  late final _price = TextEditingController(text: widget.service == null ? '' : '${widget.service!.price}');
  late final _minutes = TextEditingController(text: '${widget.service?.minutes ?? 60}');
  late final _description = TextEditingController(text: widget.service?.description ?? '');
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _price, _minutes, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _saving = true);
    final body = {
      'name': _name.text.trim(),
      'price': int.parse(_price.text),
      'minutes': int.parse(_minutes.text),
      'description': _description.text.trim(),
    };
    try {
      final s = widget.service;
      s == null ? await ApiClient.post('/my-services', body: body) : await ApiClient.put('/my-services/${s.slug}', body: body);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      showToast(e.message);
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec(String label, {String? prefix, String? hint}) =>
      InputDecoration(labelText: label, prefixText: prefix, hintText: hint, border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.service == null ? 'Tambah layanan' : 'Ubah layanan', style: AppText.display(18, weight: FontWeight.w700)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: _dec('Nama layanan', hint: 'Contoh: Servis TV LED'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Nama layanan wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                inputFormatters: digits,
                decoration: _dec('Harga', prefix: 'Rp '),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return n == null || n < 1000 ? 'Harga minimal Rp 1.000' : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _minutes,
                keyboardType: TextInputType.number,
                inputFormatters: digits,
                decoration: _dec('Perkiraan durasi (menit)'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return n == null || n < 5 || n > 1440 ? 'Durasi 5 sampai 1440 menit' : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLines: 3,
                maxLength: 500,
                decoration: _dec('Deskripsi (opsional)'),
              ),
              const SizedBox(height: 8),
              PrimaryButton(label: _saving ? 'Menyimpan…' : 'Simpan', onPressed: _saving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
