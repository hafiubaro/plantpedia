import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/gbif.dart';
import '../data/profiles.dart';
import '../widgets/plant_photo.dart';
import '../models/plant.dart';
import '../widgets/layout.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({
    super.key,
    required this.plant,
    required this.repository,
    this.onReminder,
    this.profile,
  });
  final Plant plant;
  final GbifRepository repository;
  final VoidCallback? onReminder;
  final Profile? profile;

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  late var taxonomy = widget.repository.classify(widget.plant);

  @override
  Widget build(BuildContext context) {
    final plant = widget.plant;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final onReminder = widget.onReminder;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Tanaman'), actions: [
        if (widget.profile case final profile?)
          ListenableBuilder(
              listenable: profile,
              builder: (context, child) {
                final favorite = profile.favorites.contains(plant.id);
                return IconButton(
                  tooltip:
                      favorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
                  isSelected: favorite,
                  icon: const Icon(Icons.favorite_border_rounded),
                  selectedIcon: const Icon(Icons.favorite_rounded),
                  onPressed: () async {
                    try {
                      await profile.toggleFavorite(plant.id);
                    } on Object {
                      if (context.mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Perubahan favorit belum dapat disimpan.')),
                        );
                    }
                  },
                );
              }),
      ]),
      bottomNavigationBar:
          onReminder == null ? null : _ReminderBar(onPressed: onReminder),
      body: PageFrame(
        width: 750,
        children: [
          SizedBox(height: 220, child: PlantArt(plant: plant, radius: 28)),
          if (plant.photo case final photo?) PhotoCredit(photo: photo),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: CategoryPill(
                category: plant.category, label: plant.categoryLabel),
          ),
          const SizedBox(height: 10),
          Text(plant.name, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 2),
          Text(
            plant.scientificName,
            style: theme.textTheme.titleMedium?.copyWith(
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w500,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            plant.description,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
          ),
          const SizedBox(height: 28),
          const SectionTitle(
            'Panduan perawatan',
            caption: 'Sesuaikan dengan kondisi media dan cahaya di tempatmu.',
          ),
          if (plant.care.isEmpty)
            const Text('Panduan perawatan belum ditambahkan.'),
          for (final item in plant.care.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CareTile(title: item.key, body: item.value),
            ),
          const SizedBox(height: 18),
          if (plant.traits.isNotEmpty) const SectionTitle('Karakteristik'),
          for (final trait in plant.traits)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      color: scheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(trait, style: const TextStyle(height: 1.45)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          const SectionTitle('Klasifikasi'),
          FutureBuilder<TaxonomyResult>(
            future: taxonomy,
            builder: (context, snap) {
              final result = snap.data ??
                  TaxonomyResult(plant.taxonomy, TaxonomySource.local);
              final source = switch (result.source) {
                TaxonomySource.online => 'Sumber: GBIF • data terbaru',
                TaxonomySource.cached =>
                  'Sumber: GBIF • tersimpan dalam sesi ini',
                TaxonomySource.local => 'Sumber: katalog lokal',
              };
              final sourceIcon = switch (result.source) {
                TaxonomySource.online => Icons.cloud_done_outlined,
                TaxonomySource.cached => Icons.history_rounded,
                TaxonomySource.local => Icons.menu_book_outlined,
              };
              final pending = snap.connectionState != ConnectionState.done;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  sourceIcon,
                                  size: 16,
                                  color: scheme.onSecondaryContainer,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    source,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (widget.repository.enabled)
                        IconButton(
                          tooltip: 'Perbarui klasifikasi',
                          onPressed: pending
                              ? null
                              : () => setState(() {
                                    taxonomy = widget.repository.classify(
                                      plant,
                                      refresh: true,
                                    );
                                  }),
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                    ],
                  ),
                  if (pending)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(minHeight: 4),
                    ),
                  const SizedBox(height: 12),
                  if (result.taxonomy.scientificName != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        result.taxonomy.scientificName!,
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (result.taxonomy.status == 'SYNONYM')
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'GBIF menandai nama ini sebagai sinonim.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  TaxonomyTable(result.taxonomy),
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          Text(
            plant.source == 'Entri pengguna'
                ? 'Sumber profil: catatan pengguna.'
                : 'Rujukan perawatan: NC State Extension Gardener Plant Toolbox.',
            style: theme.textTheme.bodySmall,
          ),
          if (plant.source != 'Entri pengguna')
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: plant.source));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tautan sumber disalin.')),
                    );
                  }
                },
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text('Salin tautan rujukan'),
              ),
            ),
        ],
      ),
    );
  }
}

IconData _careIcon(String title) => switch (title) {
      'Cahaya' => Icons.wb_sunny_outlined,
      'Penyiraman' => Icons.water_drop_outlined,
      'Media tanam' => Icons.grass_rounded,
      _ => Icons.eco_outlined,
    };

class _CareTile extends StatelessWidget {
  const _CareTile({required this.title, required this.body});
  final String title, body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_careIcon(title), color: scheme.onPrimaryContainer),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: TextStyle(
                      height: 1.45,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol aksi yang selalu terlihat di bawah halaman (hanya edisi UAS).
class _ReminderBar extends StatelessWidget {
  const _ReminderBar({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 750),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onPressed,
                  icon: const Icon(Icons.event_available_outlined),
                  label: const Text('Atur pengingat perawatan'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
