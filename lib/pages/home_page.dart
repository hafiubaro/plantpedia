import 'package:flutter/material.dart';

import '../data/gbif.dart';
import '../data/profiles.dart';
import '../data/inaturalist.dart';
import 'manage_page.dart';
import '../data/reminder_store.dart';
import '../models/plant.dart';
import '../theme.dart';
import '../widgets/canopy_panel.dart';
import '../widgets/layout.dart';
import 'category_page.dart';
import 'detail_page.dart';
import 'discovery_page.dart';
import 'reminders_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.load,
    required this.isUas,
    required this.gbif,
    required this.reminders,
    this.profile,
    this.onLogout,
  });
  final Future<List<Plant>> Function() load;
  final bool isUas;
  final GbifRepository gbif;
  final ReminderStore reminders;
  final Profile? profile;
  final VoidCallback? onLogout;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late var catalog = widget.load();
  final _searchField = TextEditingController();
  var query = '';
  String? categoryFilter;
  var sort = PlantSort.nameAsc;
  var favoritesOnly = false;
  final photos = InaturalistPhotos();

  @override
  void dispose() {
    _searchField.dispose();
    super.dispose();
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  void _detail(Plant plant, List<Plant> plants) => _push(
        DetailPage(
          plant: plant,
          repository: widget.gbif,
          profile: widget.profile,
          onReminder: widget.isUas
              ? () => _push(
                    RemindersPage(
                      plants: plants,
                      store: widget.reminders,
                      initialPlant: plant,
                    ),
                  )
              : null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    return profile == null
        ? _buildCatalog()
        : ListenableBuilder(
            listenable: profile,
            builder: (_, child) => _buildCatalog(),
          );
  }

  Widget _buildCatalog() => FutureBuilder<List<Plant>>(
        future: catalog,
        builder: (context, snapshot) {
          final base = snapshot.data;
          final plants =
              base == null ? null : [...base, ...?widget.profile?.plants];
          return Scaffold(
            appBar: AppBar(
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: sprout,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.spa_rounded,
                      color: canopy,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text('PlantPedia'),
                ],
              ),
              actions: [
                if (widget.isUas && plants != null)
                  IconButton(
                    tooltip: 'Jadwal Perawatan',
                    icon: const Icon(Icons.calendar_month_outlined),
                    onPressed: () => _push(
                      RemindersPage(plants: plants, store: widget.reminders),
                    ),
                  ),
                if (widget.profile case final profile?)
                  PopupMenuButton<String>(
                    tooltip: 'Menu akun',
                    onSelected: (value) {
                      if (value == 'kelola')
                        _push(ManagePage(profile: profile, photos: photos));
                      if (value == 'keluar') widget.onLogout?.call();
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                          enabled: false,
                          child: Text(profile.email,
                              overflow: TextOverflow.ellipsis)),
                      const PopupMenuItem(
                          value: 'kelola', child: Text('Kelola koleksi')),
                      const PopupMenuItem(
                          value: 'keluar', child: Text('Keluar')),
                    ],
                  ),
                const SizedBox(width: 6),
              ],
            ),
            body: plants == null
                ? PageFrame(
                    children: [
                      if (snapshot.connectionState != ConnectionState.done)
                        const Padding(
                          padding: EdgeInsets.only(top: 120),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else
                        StatusPanel(
                          icon: Icons.eco_outlined,
                          title: 'Katalog belum dapat dimuat',
                          description: 'Muat ulang katalog lokal.',
                          action: FilledButton(
                            onPressed: () =>
                                setState(() => catalog = widget.load()),
                            child: const Text('Coba lagi'),
                          ),
                        ),
                    ],
                  )
                : _catalog(plants),
          );
        },
      );

  Widget _catalog(List<Plant> plants) {
    final searching = query.trim().isNotEmpty;
    final profile = widget.profile;
    final categories = [
      ...PlantCategory.values.map((c) => c.label),
      ...?profile?.categories
    ];
    final filtering = categoryFilter != null || favoritesOnly;
    final heroPhoto = plants.where((p) => p.id == 'mint').firstOrNull ??
        plants.where((p) => p.photo?.asset != null).firstOrNull;
    final results = browsePlants(plants,
        query: query,
        label: categoryFilter,
        order: sort,
        favoritesOnly: favoritesOnly ? profile?.favorites : null);
    return PageFrame(
      children: [
        CanopyPanel(
          eyebrow: 'ENSIKLOPEDIA TANAMAN',
          title: 'Kenali tanaman.\nRawat lebih tepat.',
          description:
              '${plants.length} tanaman · ${categories.length} kategori',
          photoAsset: heroPhoto?.photo?.asset,
          footer: heroPhoto == null
              ? null
              : InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _detail(heroPhoto, plants),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.arrow_outward_rounded,
                          color: sprout, size: 17),
                      const SizedBox(width: 6),
                      Flexible(
                          child: Text('Kenali ${heroPhoto.name}',
                              style: const TextStyle(
                                  color: sprout, fontWeight: FontWeight.w800))),
                    ]),
                  ),
                ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _searchField,
          onChanged: (value) => setState(() => query = value),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Cari nama tanaman atau famili',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: searching
                ? IconButton(
                    tooltip: 'Hapus pencarian',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _searchField.clear();
                      setState(() => query = '');
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 11),
        Wrap(spacing: 8, runSpacing: 5, children: [
          PopupMenuButton<String>(
            tooltip: 'Filter kategori',
            onSelected: (value) =>
                setState(() => categoryFilter = value == '' ? null : value),
            itemBuilder: (_) => [
              const PopupMenuItem(value: '', child: Text('Semua kategori')),
              for (final label in categories)
                PopupMenuItem(value: label, child: Text(label)),
            ],
            child: Chip(
                avatar: const Icon(Icons.filter_alt_outlined, size: 18),
                backgroundColor: categoryFilter == null
                    ? null
                    : Theme.of(context).colorScheme.primaryContainer,
                label: Text(categoryFilter ?? 'Kategori')),
          ),
          PopupMenuButton<PlantSort>(
            tooltip: 'Urutkan tanaman',
            initialValue: sort,
            onSelected: (value) => setState(() => sort = value),
            itemBuilder: (_) => [
              for (final order in PlantSort.values)
                PopupMenuItem(value: order, child: Text(order.label))
            ],
            child: Chip(
                avatar: const Icon(Icons.sort_rounded, size: 18),
                label: Text(sort.label)),
          ),
          if (profile != null)
            FilterChip(
              label: const Text('Favorit'),
              selected: favoritesOnly,
              selectedColor: Theme.of(context).colorScheme.secondaryContainer,
              avatar: Icon(
                  favoritesOnly
                      ? Icons.favorite_rounded
                      : Icons.favorite_border,
                  size: 18),
              onSelected: (value) => setState(() => favoritesOnly = value),
            ),
        ]),
        const SizedBox(height: 20),
        if (!searching && !filtering) ...[
          if (profile != null) ...[
            _ActionTile(
              icon: Icons.yard_outlined,
              title: 'Koleksi pribadi',
              subtitle: '${profile.plants.length} tanaman yang kamu tambahkan',
              onTap: () => _push(ManagePage(profile: profile, photos: photos)),
            ),
            const SizedBox(height: 18),
          ],
          const SectionTitle(
            'Kategori tanaman',
            caption: 'Pilih kelompok untuk melihat koleksinya.',
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 740
                  ? 5
                  : constraints.maxWidth >= 275
                      ? 2
                      : 1;
              final itemWidth =
                  (constraints.maxWidth - (columns - 1) * 10) / columns;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final category in PlantCategory.values)
                    SizedBox(
                      width:
                          columns == 2 && category == PlantCategory.values.last
                              ? constraints.maxWidth
                              : itemWidth,
                      child: _CategoryCard(
                        category: category,
                        count: plants
                            .where((p) => p.categoryLabel == category.label)
                            .length,
                        onTap: () => _push(
                          CategoryPage(
                            plants: plants,
                            category: category,
                            onPlant: (plant) => _detail(plant, plants),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          if (profile != null && profile.categories.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 7, runSpacing: 6, children: [
              for (final label in profile.categories)
                ActionChip(
                  avatar: const Icon(Icons.folder_outlined, size: 17),
                  label: Text(label),
                  onPressed: () => _push(CategoryPage(
                      plants: plants,
                      category: PlantCategory.foliage,
                      customLabel: label,
                      onPlant: (plant) => _detail(plant, plants))),
                ),
            ]),
          ],
          if (widget.isUas) ...[
            const SizedBox(height: 26),
            const SectionTitle('Perawatan & eksplorasi'),
            _ActionTile(
              icon: Icons.event_note_outlined,
              title: 'Jadwal Perawatan',
              subtitle: 'Atur pengingat cek media dan kondisi daun.',
              onTap: () =>
                  _push(RemindersPage(plants: plants, store: widget.reminders)),
            ),
            if (widget.gbif.enabled) ...[
              const SizedBox(height: 10),
              _ActionTile(
                icon: Icons.public_rounded,
                title: 'Jelajah GBIF',
                subtitle: 'Cari klasifikasi spesies tumbuhan secara online.',
                onTap: () => _push(DiscoveryPage(repository: widget.gbif)),
              ),
            ],
          ],
          const SizedBox(height: 26),
        ],
        SectionTitle(
          searching
              ? 'Hasil pencarian (${results.length})'
              : favoritesOnly
                  ? 'Tanaman favorit'
                  : 'Semua tanaman',
          caption: searching
              ? null
              : 'Karakteristik dan panduan perawatan bisa dibaca tanpa internet.',
        ),
        if (favoritesOnly && results.isEmpty)
          const StatusPanel(
              icon: Icons.favorite_border,
              title: 'Tidak ada favorit yang cocok',
              description:
                  'Simpan tanaman dari halaman Detail atau ubah filter.')
        else
          PlantList(
            plants: results,
            showCategory: searching,
            hero: false,
            onSelect: (plant) => _detail(plant, plants),
          ),
        if (searching &&
            widget.isUas &&
            widget.gbif.enabled &&
            query.trim().length >= 2)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _push(
                DiscoveryPage(repository: widget.gbif, initialQuery: query),
              ),
              icon: const Icon(Icons.travel_explore_rounded),
              label: const Text('Cari nama ilmiah di GBIF'),
            ),
          ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.count,
    required this.onTap,
  });
  final PlantCategory category;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = category.boldColor;
    final accent = category.boldAccent;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                    color: accent, borderRadius: BorderRadius.circular(11)),
                child: Icon(category.icon, size: 19, color: canopy),
              ),
              const Spacer(),
              Icon(Icons.arrow_outward_rounded, color: accent, size: 16),
            ]),
            const SizedBox(height: 9),
            Text(category.label,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15)),
            const SizedBox(height: 2),
            Text('$count tanaman',
                style: const TextStyle(color: Colors.white, fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: icon == Icons.public_rounded ? sunlight : sprout,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: canopy),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
