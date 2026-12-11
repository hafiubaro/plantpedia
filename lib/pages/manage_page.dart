import 'package:flutter/material.dart';

import '../data/inaturalist.dart';
import '../data/profiles.dart';
import '../models/plant.dart';
import '../widgets/category_dialog.dart';
import '../widgets/collection_cover.dart';
import '../widgets/layout.dart';
import 'plant_editor_page.dart';

enum _Section { plants, categories }

class ManagePage extends StatefulWidget {
  const ManagePage({super.key, required this.profile, required this.photos});
  final Profile profile;
  final InaturalistPhotos photos;

  @override
  State<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<ManagePage> {
  var section = _Section.plants;
  String? category, notice;
  final search = TextEditingController();
  final scroll = ScrollController();
  bool searching = false;

  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  void showSection(_Section next, {String? filter, String? feedback}) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      section = next;
      category = filter;
      notice = feedback;
      searching = false;
      search.clear();
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> addCategory() async {
    final saved = await promptCategory(context, widget.profile);
    if (saved == null || !mounted) return;
    showSection(_Section.categories,
        feedback: 'Kategori “$saved” ditambahkan.');
  }

  Future<void> edit([Plant? plant]) async {
    final saved = await Navigator.of(context).push<Plant>(MaterialPageRoute(
        builder: (_) => PlantEditorPage(
            profile: widget.profile,
            photos: widget.photos,
            editing: plant,
            initialCategory: category)));
    if (saved == null || !mounted) return;
    showSection(_Section.plants,
        filter: category == null ? null : saved.categoryLabel,
        feedback: plant == null
            ? 'Tanaman ditambahkan.'
            : 'Perubahan tanaman tersimpan.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Kelola Koleksi')),
        body: ListenableBuilder(
            listenable: widget.profile,
            builder: (context, _) {
              final plants = widget.profile.plants;
              final labels = widget.profile.categories;
              final isPlants = section == _Section.plants;
              final scoped = plants
                  .where((p) => category == null || p.categoryLabel == category)
                  .toList();
              final hasEntries =
                  isPlants ? scoped.isNotEmpty : labels.isNotEmpty;
              final query = search.text.trim().toLowerCase();
              final visible = isPlants
                  ? browsePlants(scoped, query: query, order: PlantSort.newest)
                  : const <Plant>[];
              final visibleLabels = isPlants
                  ? const <String>[]
                  : labels.reversed
                      .where((s) => s.toLowerCase().contains(query))
                      .toList();
              final counts = <String, int>{};
              for (final p in plants) {
                counts[p.categoryLabel] = (counts[p.categoryLabel] ?? 0) + 1;
              }
              final add = isPlants ? () => edit() : addCategory;
              final actionLabel =
                  isPlants ? 'Tambah tanaman' : 'Tambah kategori';
              final searchLabel =
                  isPlants ? 'Cari tanaman pribadi' : 'Cari kategori pribadi';
              final resultCount =
                  isPlants ? visible.length : visibleLabels.length;
              final colors = Theme.of(context).colorScheme;
              return SafeArea(
                  child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 700),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: CustomScrollView(
                            controller: scroll,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            slivers: [
                              SliverToBoxAdapter(
                                  child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 16),
                                  CollectionCover(
                                      plants: plants.length,
                                      categories: labels.length),
                                  const SizedBox(height: 18),
                                  LayoutBuilder(builder: (context, box) {
                                    final largeText =
                                        MediaQuery.textScalerOf(context)
                                                .scale(16) /
                                            16;
                                    final stacked =
                                        box.maxWidth / largeText < 230;
                                    return SegmentedButton<_Section>(
                                      direction: stacked
                                          ? Axis.vertical
                                          : Axis.horizontal,
                                      expandedInsets:
                                          stacked ? null : EdgeInsets.zero,
                                      style: SegmentedButton.styleFrom(
                                        minimumSize: const Size(0, 48),
                                        foregroundColor:
                                            colors.onSurfaceVariant,
                                        backgroundColor:
                                            colors.surfaceContainerLowest,
                                        selectedForegroundColor:
                                            colors.onPrimary,
                                        selectedBackgroundColor: colors.primary,
                                        side: BorderSide(
                                            color: colors.outlineVariant),
                                      ),
                                      showSelectedIcon: false,
                                      segments: const [
                                        ButtonSegment(
                                            value: _Section.plants,
                                            label: Text('Tanaman'),
                                            icon: Icon(Icons.eco_outlined)),
                                        ButtonSegment(
                                            value: _Section.categories,
                                            label: Text('Kategori'),
                                            icon: Icon(Icons.folder_outlined)),
                                      ],
                                      selected: {section},
                                      onSelectionChanged: (v) =>
                                          showSection(v.single),
                                    );
                                  }),
                                  if (notice case final message?) ...[
                                    const SizedBox(height: 10),
                                    Semantics(
                                        liveRegion: true,
                                        child: Row(children: [
                                          Icon(Icons.check_circle_outline,
                                              color: colors.primary),
                                          const SizedBox(width: 8),
                                          Expanded(
                                              child: Text(message,
                                                  style: TextStyle(
                                                      color: colors
                                                          .onSurfaceVariant))),
                                          IconButton(
                                              tooltip: 'Tutup pesan',
                                              icon: const Icon(Icons.close,
                                                  size: 18),
                                              onPressed: () => setState(
                                                  () => notice = null)),
                                        ])),
                                  ],
                                  if (isPlants && category != null) ...[
                                    const SizedBox(height: 12),
                                    Align(
                                        alignment: Alignment.centerLeft,
                                        child: InputChip(
                                            avatar: const Icon(
                                                Icons.folder_open_outlined,
                                                size: 18),
                                            label: Text(category!,
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis),
                                            deleteButtonTooltipMessage:
                                                'Tampilkan semua tanaman',
                                            onDeleted: () =>
                                                showSection(_Section.plants))),
                                  ],
                                  const SizedBox(height: 16),
                                  if (!hasEntries)
                                    _StartCard(
                                        isPlants: isPlants,
                                        category: category,
                                        onAdd: add)
                                  else ...[
                                    Row(children: [
                                      Expanded(
                                          child: FilledButton.icon(
                                              onPressed: add,
                                              icon: const Icon(Icons.add),
                                              label: Text(actionLabel))),
                                      const SizedBox(width: 10),
                                      IconButton.outlined(
                                          style: IconButton.styleFrom(
                                              minimumSize: const Size(48, 48)),
                                          tooltip: searching
                                              ? 'Tutup pencarian'
                                              : searchLabel,
                                          icon: Icon(searching
                                              ? Icons.close_rounded
                                              : Icons.search_rounded),
                                          onPressed: () {
                                            if (searching)
                                              FocusManager.instance.primaryFocus
                                                  ?.unfocus();
                                            setState(() {
                                              searching = !searching;
                                              search.clear();
                                            });
                                          }),
                                    ]),
                                    if (searching) ...[
                                      const SizedBox(height: 12),
                                      TextField(
                                          controller: search,
                                          autofocus: true,
                                          textInputAction:
                                              TextInputAction.search,
                                          onChanged: (_) => setState(() {}),
                                          decoration: InputDecoration(
                                              labelText: searchLabel,
                                              prefixIcon:
                                                  const Icon(Icons.search))),
                                    ],
                                    const SizedBox(height: 18),
                                    if (resultCount > 0)
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 9),
                                          child: Text(
                                              isPlants
                                                  ? 'Daftar tanaman'
                                                  : 'Daftar kategori',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium))
                                    else
                                      StatusPanel(
                                          icon: Icons.search_off_rounded,
                                          title: 'Tidak ada hasil',
                                          description:
                                              'Coba kata lain atau kosongkan pencarian.',
                                          action: TextButton(
                                              onPressed: () =>
                                                  setState(search.clear),
                                              child: const Text(
                                                  'Hapus pencarian'))),
                                  ],
                                ],
                              )),
                              if (hasEntries && resultCount > 0)
                                SliverList.builder(
                                  itemCount: resultCount,
                                  itemBuilder: (context, index) {
                                    final tile = isPlants
                                        ? _PlantRow(
                                            plant: visible[index],
                                            onTap: () => edit(visible[index]))
                                        : _CategoryRow(
                                            label: visibleLabels[index],
                                            count:
                                                counts[visibleLabels[index]] ??
                                                    0,
                                            onTap: () => showSection(
                                                _Section.plants,
                                                filter: visibleLabels[index]));
                                    return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 8),
                                        child: tile);
                                  },
                                ),
                              SliverToBoxAdapter(
                                  child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(3, 16, 3, 26),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Icon(Icons.phone_android_rounded,
                                                size: 17,
                                                color: colors.onSurfaceVariant),
                                            const SizedBox(width: 8),
                                            Expanded(
                                                child: Text(
                                                    'Koleksi ini tersimpan di akunmu pada perangkat ini.',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                            color: colors
                                                                .onSurfaceVariant,
                                                            height: 1.45))),
                                          ]),
                                      if (isPlants &&
                                          plants.isEmpty &&
                                          Navigator.canPop(context)) ...[
                                        const SizedBox(height: 5),
                                        TextButton.icon(
                                            onPressed: () =>
                                                Navigator.maybePop(context),
                                            icon: const Icon(
                                                Icons.arrow_back_rounded,
                                                size: 17),
                                            label: const Text(
                                                'Kembali ke Beranda')),
                                      ],
                                    ]),
                              )),
                            ],
                          ),
                        ),
                      )));
            }),
      );
}

class _StartCard extends StatelessWidget {
  const _StartCard(
      {required this.isPlants, required this.category, required this.onAdd});
  final bool isPlants;
  final String? category;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final filtered = isPlants && category != null;
    return Card(
        child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(
                  isPlants ? Icons.yard_outlined : Icons.folder_outlined,
                  color: colors.onSecondaryContainer,
                  size: 22)),
          const SizedBox(width: 10),
          Expanded(
              child: Text(filtered ? 'ISI KATEGORI' : 'MULAI DI SINI',
                  style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1))),
        ]),
        const SizedBox(height: 15),
        Text(
            !isPlants
                ? 'Kelompokkan tanamanmu'
                : filtered
                    ? 'Kategori ini masih kosong'
                    : 'Catat tanaman pertamamu',
            style: theme.textTheme.titleLarge?.copyWith(height: 1.15)),
        const SizedBox(height: 7),
        Text(
            !isPlants
                ? 'Buat kategori seperti “Tanaman balkon”, lalu pilih kategori itu saat mencatat tanaman.'
                : filtered
                    ? 'Tambahkan tanaman di sini. Kategorinya sudah dipilihkan.'
                    : 'Tambahkan tanamanmu memakai kategori bawaan atau buatan sendiri. Katalog bawaan tetap ada di Beranda.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant, height: 1.45)),
        const SizedBox(height: 17),
        FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: Text(isPlants ? 'Tambah tanaman' : 'Tambah kategori')),
      ]),
    ));
  }
}

class _PlantRow extends StatelessWidget {
  const _PlantRow({required this.plant, required this.onTap});
  final Plant plant;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: SizedBox.square(
            dimension: 50,
            child: PlantArt(plant: plant, radius: 11, hero: false)),
        title: Text(plant.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(plant.categoryLabel,
            maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Tooltip(
            message: 'Ubah tanaman',
            child: Icon(Icons.edit_outlined, size: 21)),
        onTap: onTap,
      ));
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow(
      {required this.label, required this.count, required this.onTap});
  final String label;
  final int count;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          leading: CircleAvatar(
              backgroundColor: colors.secondaryContainer,
              foregroundColor: colors.onSecondaryContainer,
              child: const Icon(Icons.folder_open_rounded, size: 21)),
          title: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text('$count tanaman'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ));
  }
}
