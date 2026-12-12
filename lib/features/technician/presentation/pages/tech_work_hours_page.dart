import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/schedule.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../../shared/widgets/retry_message.dart';
import '../../data/work_hours_api.dart';
import '../../domain/models/work_hours.dart';

/// Atur jam buka tiap hari dan hari libur khusus. Pelanggan hanya bisa memesan di jam ini.
class TechWorkHoursPage extends StatefulWidget {
  const TechWorkHoursPage({super.key});

  @override
  State<TechWorkHoursPage> createState() => _TechWorkHoursPageState();
}

class _TechWorkHoursPageState extends State<TechWorkHoursPage> {
  List<WorkDayRow>? _rows;
  List<DayOffRow> _daysOff = const [];
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _apply(WorkHoursData data) {
    _rows = data.hours;
    _daysOff = data.daysOff;
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final data = await WorkHoursApi.load();
      if (mounted) setState(() => _apply(data));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _pickTime(WorkDayRow row, {required bool opening}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: opening ? row.opensAt : row.closesAt,
      helpText: opening ? 'Jam buka ${row.name}' : 'Jam tutup ${row.name}',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null) return;
    setState(() {
      if (opening) {
        row.opensAt = picked;
      } else {
        row.closesAt = picked;
      }
    });
  }

  Future<void> _save() async {
    final rows = _rows;
    if (rows == null || _saving) return;
    final bad = rows.where((r) => !r.valid);
    if (bad.isNotEmpty) {
      showToast('Jam tutup harus setelah jam buka (${bad.first.name})');
      return;
    }
    setState(() => _saving = true);
    try {
      final data = await WorkHoursApi.save(rows);
      if (!mounted) return;
      setState(() => _apply(data));
      showToast('Jam kerja disimpan');
    } on ApiException catch (e) {
      showToast(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addDayOff() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: dayDate(1),
      firstDate: dayDate(0),
      lastDate: dayDate(365),
      helpText: 'Pilih tanggal libur',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null) return;
    try {
      final data = await WorkHoursApi.addDayOff(picked);
      if (mounted) setState(() => _apply(data));
    } on ApiException catch (e) {
      showToast(e.message);
    }
  }

  Future<void> _removeDayOff(DayOffRow d) async {
    try {
      final data = await WorkHoursApi.removeDayOff(d.date);
      if (mounted) setState(() => _apply(data));
    } on ApiException catch (e) {
      showToast(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      bottomNavigationBar: rows == null
          ? null
          : FixedBottomBar(child: PrimaryButton(label: _saving ? 'Menyimpan...' : 'Simpan jam kerja', onPressed: _saving ? null : _save)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const SubPageBar(title: 'Jam kerja'),
              const SizedBox(height: 12),
              if (rows == null && _error != null)
                RetryMessage(message: _error ?? '', onRetry: _load)
              else if (rows == null)
                const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: CircularProgressIndicator()))
              else ...[
                Text(
                  'Pelanggan hanya bisa memesanmu di hari dan jam buka. Pekerjaan harus selesai sebelum jam tutup.',
                  style: AppText.body(12.5, color: AppColors.mute, height: 1.4),
                ),
                const SizedBox(height: 12),
                for (final r in rows) ...[
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(14, 6, 8, 10),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(r.name, style: AppText.body(14, weight: FontWeight.w700))),
                            Text(r.open ? 'Buka' : 'Libur', style: AppText.body(12.5, color: AppColors.mute)),
                            Switch(value: r.open, onChanged: (v) => setState(() => r.open = v)),
                          ],
                        ),
                        if (r.open)
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _pickTime(r, opening: true),
                                  child: Text('Buka ${timeText(r.opensAt)}'),
                                ),
                              ),
                              const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('–')),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _pickTime(r, opening: false),
                                  child: Text('Tutup ${timeText(r.closesAt)}'),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                          ),
                        if (!r.valid)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('Jam tutup harus setelah jam buka', style: AppText.body(12, color: AppColors.danger)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 16),
                Text('Hari libur khusus', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
                const SizedBox(height: 4),
                Text('Cuti atau hari raya di luar jadwal mingguan.', style: AppText.body(12.5, color: AppColors.mute)),
                const SizedBox(height: 12),
                if (_daysOff.isEmpty)
                  Text('Belum ada hari libur khusus.', style: AppText.body(13, color: AppColors.mute))
                else
                  for (final d in _daysOff) ...[
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(dateText(d.day), style: AppText.body(14, weight: FontWeight.w600))),
                          IconButton(
                            tooltip: 'Hapus hari libur',
                            onPressed: () => _removeDayOff(d),
                            icon: const Icon(Icons.close_rounded, color: AppColors.mute),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                const SizedBox(height: 4),
                OutlineAppButton(label: 'Tambah hari libur', onPressed: _addDayOff),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
