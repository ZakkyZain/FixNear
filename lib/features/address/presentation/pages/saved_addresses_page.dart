import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/state/user_location.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/retry_message.dart';
import '../../../tracking/domain/models/place.dart';
import '../../../tracking/presentation/pages/location_picker_page.dart';
import '../../data/address_store.dart';
import '../../domain/models/saved_address.dart';

/// Kelola alamat tersimpan: tambah lewat peta, ubah, hapus, dan pilih alamat utama.
class SavedAddressesPage extends StatefulWidget {
  const SavedAddressesPage({super.key});

  @override
  State<SavedAddressesPage> createState() => _SavedAddressesPageState();
}

class _SavedAddressesPageState extends State<SavedAddressesPage> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await AddressStore.refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<PickedPlace?> _pick(LatLng initial) => Navigator.of(context).push<PickedPlace>(
        MaterialPageRoute(builder: (_) => LocationPickerPage(title: 'Pilih lokasi alamat', initial: initial)),
      );

  Future<void> _add() async {
    final place = await _pick(userLocation.value.position);
    if (place != null && mounted) await _form(place);
  }

  Future<void> _form(PickedPlace place, {SavedAddress? existing}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) => _AddressForm(place: place, existing: existing, pick: _pick),
    );
    if (saved == true) showToast(existing == null ? 'Alamat disimpan' : 'Alamat diperbarui');
  }

  Future<void> _delete(SavedAddress a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus alamat?'),
        content: Text('"${a.label}" akan dihapus dari alamat tersimpan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AddressStore.remove(a.id);
    } on ApiException catch (e) {
      showToast(e.message);
    }
  }

  Future<void> _makeDefault(SavedAddress a) async {
    try {
      await AddressStore.makeDefault(a);
    } on ApiException catch (e) {
      showToast(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(child: PrimaryButton(label: 'Tambah alamat', onPressed: _add)),
      body: SafeArea(
        child: ValueListenableBuilder<List<SavedAddress>?>(
          valueListenable: AddressStore.addresses,
          builder: (context, list, _) => RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const SubPageBar(title: 'Alamat tersimpan'),
                const SizedBox(height: 16),
                if (list == null && _error != null)
                  RetryMessage(message: _error!, onRetry: _load)
                else if (list == null)
                  const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: CircularProgressIndicator()))
                else if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: Text(
                      'Belum ada alamat tersimpan.\nTambahkan supaya tidak perlu mengetik ulang saat memesan.',
                      textAlign: TextAlign.center,
                      style: AppText.body(13, color: AppColors.mute, height: 1.4),
                    ),
                  )
                else
                  for (final a in list) ...[
                    _AddressCard(
                      address: a,
                      onEdit: () => _form(a.toPlace(), existing: a),
                      onDelete: () => _delete(a),
                      onDefault: () => _makeDefault(a),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address, required this.onEdit, required this.onDelete, required this.onDefault});

  final SavedAddress address;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDefault;

  IconData get _icon => switch (address.label) {
        'Rumah' => Icons.home_outlined,
        'Kantor' => Icons.business_outlined,
        _ => Icons.location_on_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final a = address;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icon, color: AppColors.teal),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(a.label, style: AppText.body(14, weight: FontWeight.w700))),
                    if (a.isDefault) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(6)),
                        child: Text('Utama', style: AppText.body(11, weight: FontWeight.w700, color: AppColors.tealDark)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(a.address, style: AppText.body(12.5, height: 1.4)),
                if (a.landmark.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(a.landmark, style: AppText.body(12, color: AppColors.mute)),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'default') {
                onDefault();
              } else if (v == 'edit') {
                onEdit();
              } else {
                onDelete();
              }
            },
            itemBuilder: (_) => [
              if (!a.isDefault) const PopupMenuItem(value: 'default', child: Text('Jadikan utama')),
              const PopupMenuItem(value: 'edit', child: Text('Ubah')),
              const PopupMenuItem(value: 'delete', child: Text('Hapus')),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddressForm extends StatefulWidget {
  const _AddressForm({required this.place, required this.pick, this.existing});

  final PickedPlace place;
  final SavedAddress? existing;
  final Future<PickedPlace?> Function(LatLng initial) pick;

  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> {
  static const _labels = ['Rumah', 'Kantor', 'Lainnya'];

  late PickedPlace _place = widget.place;
  late String _label = widget.existing?.label ?? _labels.first;
  late final _landmark = TextEditingController(text: widget.existing?.landmark ?? '');
  late bool _default = widget.existing?.isDefault ?? false;
  bool _saving = false;

  @override
  void dispose() {
    _landmark.dispose();
    super.dispose();
  }

  Future<void> _changePlace() async {
    final p = await widget.pick(_place.position);
    if (p != null && mounted) setState(() => _place = p);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await AddressStore.save(
        id: widget.existing?.id,
        label: _label,
        place: _place,
        landmark: _landmark.text.trim(),
        isDefault: _default,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      showToast(e.message);
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = {..._labels, _label}.toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.existing == null ? 'Tambah alamat' : 'Ubah alamat', style: AppText.display(18, weight: FontWeight.w700)),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, color: AppColors.teal),
                const SizedBox(width: 10),
                Expanded(child: Text(_place.address, style: AppText.body(13, weight: FontWeight.w600, height: 1.4))),
                TextButton(onPressed: _changePlace, child: const Text('Ubah')),
              ],
            ),
            const SizedBox(height: 12),
            Text('Nama alamat', style: AppText.body(12, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final l in labels) ChoiceChip(label: Text(l), selected: _label == l, onSelected: (_) => setState(() => _label = l)),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _landmark,
              maxLength: 120,
              decoration: const InputDecoration(labelText: 'Patokan atau catatan (opsional)', border: OutlineInputBorder()),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Jadikan alamat utama', style: AppText.body(13.5)),
              value: _default,
              onChanged: widget.existing?.isDefault == true ? null : (v) => setState(() => _default = v),
            ),
            const SizedBox(height: 8),
            PrimaryButton(label: _saving ? 'Menyimpan...' : 'Simpan', onPressed: _saving ? null : _save),
          ],
        ),
      ),
    );
  }
}
