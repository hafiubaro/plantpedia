import 'package:flutter/material.dart';

import '../data/reminder_store.dart';
import '../models/plant.dart';
import '../models/reminder.dart';
import '../widgets/layout.dart';
import '../widgets/canopy_panel.dart';

const careTasks = [
  'Cek kelembapan media',
  'Periksa kondisi daun',
  'Periksa media dan pot',
  'Bersihkan daun',
];

IconData taskIcon(String task) => switch (task) {
      'Cek kelembapan media' => Icons.water_drop_outlined,
      'Periksa kondisi daun' => Icons.eco_outlined,
      'Periksa media dan pot' => Icons.grass_rounded,
      'Bersihkan daun' => Icons.cleaning_services_outlined,
      _ => Icons.event_note_outlined,
    };

class RemindersPage extends StatefulWidget {
  const RemindersPage({
    super.key,
    required this.plants,
    required this.store,
    this.initialPlant,
  });
  final List<Plant> plants;
  final ReminderStore store;
  final Plant? initialPlant;

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage>
    with WidgetsBindingObserver {
  List<CareReminder>? entries;
  bool allowed = false, busy = false, loadError = false;
  var _request = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  Future<void> _reload() async {
    final request = ++_request;
    try {
      final items = List<CareReminder>.of(await widget.store.list());
      final permission = await widget.store.notificationsAllowed();
      items.sort((a, b) => a.dueAt.compareTo(b.dueAt));
      if (mounted && request == _request) {
        setState(() {
          entries = items;
          allowed = permission;
          loadError = false;
        });
      }
    } catch (_) {
      if (mounted && request == _request) setState(() => loadError = true);
    }
  }

  Future<void> _edit([CareReminder? reminder]) async {
    final result = await showModalBottomSheet<CareReminder>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReminderForm(
        plants: widget.plants,
        initialPlant: widget.initialPlant,
        existing: reminder,
      ),
    );
    if (!mounted || result == null) return;
    await _perform(
      () => widget.store.save(result),
      success: 'Jadwal disimpan.',
      failure: 'Jadwal belum dapat disimpan. Coba pilih waktu berikutnya.',
    );
  }

  Future<void> _remove(CareReminder reminder) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (modalContext) => AlertDialog(
        title: const Text('Hapus jadwal?'),
        content: Text('${reminder.task} • ${reminder.plantName}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(modalContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(modalContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || yes != true) return;
    await _perform(
      () => widget.store.remove(reminder.id),
      success: 'Jadwal dihapus.',
      failure: 'Jadwal belum dapat dihapus.',
    );
  }

  Future<void> _perform(
    Future<void> Function() action, {
    required String success,
    required String failure,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    var message = success;
    try {
      await action();
    } on Exception {
      message = failure;
    } finally {
      if (mounted) {
        setState(() => busy = false);
        _toast(message);
        await _reload();
      }
    }
  }

  Future<void> _notify({required bool test}) async {
    if (busy) return;
    setState(() => busy = true);
    var message =
        'Notifikasi belum aktif. Periksa izin notifikasi PlantPedia di Setelan.';
    try {
      final result = test
          ? await widget.store.sendTestNotification()
          : await widget.store.enableNotifications();
      if (result) {
        message =
            test ? 'Cek panel notifikasi Android.' : 'Izin notifikasi aktif.';
      }
    } on Exception {
      message = 'Layanan notifikasi belum dapat digunakan.';
    } finally {
      if (mounted) {
        setState(() => busy = false);
        _toast(message);
        await _reload();
      }
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _statusCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final supported = widget.store.supportsNotifications;
    final active = supported && allowed;
    final foreground =
        active ? scheme.onPrimaryContainer : scheme.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      decoration: BoxDecoration(
        color: active ? scheme.primaryContainer : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                active
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                color: foreground,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  supported
                      ? (allowed
                          ? 'Notifikasi Android aktif'
                          : 'Notifikasi Android belum aktif')
                      : 'Agenda simulasi dalam sesi ini',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            supported
                ? 'Jadwal tersimpan di perangkat. Android dapat menunda pengiriman saat perangkat menghemat daya.'
                : 'Gunakan aplikasi Android untuk menyimpan jadwal dan mencoba notifikasi sistem.',
            style: TextStyle(color: foreground, height: 1.4),
          ),
          if (supported)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: busy ? null : () => _notify(test: allowed),
                icon: Icon(
                  allowed
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                ),
                label: Text(
                  allowed ? 'Kirim uji notifikasi' : 'Aktifkan notifikasi',
                ),
              ),
            )
          else
            const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _tile(CareReminder reminder, {required bool past}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _ReminderTile(
          reminder: reminder,
          past: past,
          enabled: !busy,
          onEdit: () => _edit(reminder),
          onDelete: () => _remove(reminder),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final reminders = entries;
    final now = DateTime.now();
    final upcoming = <CareReminder>[];
    final past = <CareReminder>[];
    if (reminders != null) {
      for (final reminder in reminders) {
        if (reminder.dueAt.isAfter(now)) {
          upcoming.add(reminder);
        } else {
          past.add(reminder);
        }
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Perawatan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:
            busy || loadError || reminders == null ? null : () => _edit(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah jadwal'),
      ),
      body: PageFrame(
        bottomPadding: 110,
        children: [
          CanopyPanel(
            eyebrow: 'PENGINGAT TANAMAN',
            title: 'Rawat sesuai kebutuhan',
            description:
                '${upcoming.length} jadwal mendatang · ${past.length} sudah lewat',
          ),
          const SizedBox(height: 14),
          _statusCard(context),
          const SizedBox(height: 22),
          if (loadError)
            StatusPanel(
              icon: Icons.error_outline,
              title: 'Jadwal belum dapat dibaca',
              description: 'Coba muat daftar lagi.',
              action: TextButton(
                onPressed: _reload,
                child: const Text('Muat ulang'),
              ),
            )
          else if (reminders == null)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (reminders.isEmpty)
            const StatusPanel(
              icon: Icons.event_available_outlined,
              title: 'Belum ada jadwal',
              description:
                  'Ketuk Tambah jadwal, lalu pilih tanaman, kegiatan, tanggal, dan jam.',
            )
          else ...[
            if (upcoming.isNotEmpty) ...[
              SectionTitle('Mendatang (${upcoming.length})'),
              for (final reminder in upcoming) _tile(reminder, past: false),
            ],
            if (past.isNotEmpty) ...[
              if (upcoming.isNotEmpty) const SizedBox(height: 12),
              SectionTitle(
                'Sudah lewat (${past.length})',
                caption: 'Ketuk jadwal untuk mengatur ulang waktunya.',
              ),
              for (final reminder in past) _tile(reminder, past: true),
            ],
          ],
        ],
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.reminder,
    required this.past,
    required this.enabled,
    required this.onEdit,
    required this.onDelete,
  });
  final CareReminder reminder;
  final bool past, enabled;
  final VoidCallback onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final timeColor = past ? scheme.error : scheme.primary;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onEdit : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: past
                      ? scheme.surfaceContainerHighest
                      : scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  taskIcon(reminder.task),
                  color: past
                      ? scheme.onSurfaceVariant
                      : scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.task,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      reminder.plantName,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded,
                            size: 15, color: timeColor),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            '${formatDate(reminder.dueAt)} • ${formatClock(reminder.dueAt)}${past ? ' • waktu sudah lewat' : ''}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: timeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus jadwal',
                onPressed: enabled ? onDelete : null,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderForm extends StatefulWidget {
  const _ReminderForm({required this.plants, this.initialPlant, this.existing});
  final List<Plant> plants;
  final Plant? initialPlant;
  final CareReminder? existing;
  @override
  State<_ReminderForm> createState() => _ReminderFormState();
}

class _ReminderFormState extends State<_ReminderForm> {
  late var pickedPlant = _startPlantId();
  late var task = widget.existing?.task ?? careTasks.first;
  late var date =
      widget.existing?.dueAt ?? DateTime.now().add(const Duration(minutes: 15));
  late var time = TimeOfDay.fromDateTime(date);
  String? error;

  String _startPlantId() {
    final wanted = widget.existing?.plantId ?? widget.initialPlant?.id;
    for (final plant in widget.plants) {
      if (plant.id == wanted) return plant.id;
    }
    return widget.plants.first.id;
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final chosen = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDate: date.isBefore(today) ? today : date,
      helpText: 'Pilih tanggal perawatan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (mounted && chosen != null) {
      setState(() {
        date = chosen;
        error = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final chosen = await showTimePicker(
      context: context,
      initialTime: time,
      helpText: 'Pilih jam perawatan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (mounted && chosen != null) {
      setState(() {
        time = chosen;
        error = null;
      });
    }
  }

  void _save() {
    final due = combineSchedule(date, time.hour, time.minute);
    if (!due.isAfter(DateTime.now())) {
      setState(() => error = 'Pilih tanggal dan jam setelah waktu sekarang.');
      return;
    }
    final plant = widget.plants.firstWhere((item) => item.id == pickedPlant);
    Navigator.of(context).pop(
      CareReminder(
        id: widget.existing?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        plantId: plant.id,
        plantName: plant.name,
        task: task,
        dueAt: due,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(
                    widget.existing == null
                        ? 'Pengingat baru'
                        : 'Ubah pengingat',
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: pickedPlant,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tanaman',
                      prefixIcon: Icon(Icons.local_florist_outlined),
                    ),
                    items: widget.plants
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(p.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => pickedPlant = value);
                    },
                  ),
                  const SizedBox(height: 18),
                  Text('Kegiatan', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final value in careTasks)
                        ChoiceChip(
                          label: Text(value),
                          selected: task == value,
                          onSelected: (_) => setState(() => task = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _PickerTile(
                          icon: Icons.calendar_today_outlined,
                          label: 'Tanggal',
                          value: formatDate(date),
                          onTap: _pickDate,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PickerTile(
                          icon: Icons.schedule_rounded,
                          label: 'Jam',
                          value: formatClock(
                            combineSchedule(date, time.hour, time.minute),
                          ),
                          onTap: _pickTime,
                        ),
                      ),
                    ],
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 18,
                            color: scheme.error,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              error!,
                              style: TextStyle(color: scheme.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              20 + MediaQuery.paddingOf(context).bottom,
            ),
            child: FilledButton(
              onPressed: _save,
              child: const Text('Simpan jadwal'),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });
  final IconData icon;
  final String label, value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String formatClock(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
