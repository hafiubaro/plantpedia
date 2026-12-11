import 'package:flutter/material.dart';

import '../data/inaturalist.dart';
import '../data/profiles.dart';
import '../models/plant.dart';
import '../widgets/category_dialog.dart';
import '../widgets/layout.dart';
import '../widgets/plant_photo.dart';

class PlantEditorPage extends StatefulWidget {
  const PlantEditorPage({
    super.key,
    required this.profile,
    required this.photos,
    this.editing,
    this.initialCategory,
  });
  final Profile profile;
  final InaturalistPhotos photos;
  final Plant? editing;
  final String? initialCategory;

  @override
  State<PlantEditorPage> createState() => _PlantEditorPageState();
}

class _PlantEditorPageState extends State<PlantEditorPage> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.editing?.name);
  late final scientific =
      TextEditingController(text: widget.editing?.scientificName);
  late final description =
      TextEditingController(text: widget.editing?.description);
  late final family =
      TextEditingController(text: widget.editing?.taxonomy.fields['family']);
  late final light =
      TextEditingController(text: widget.editing?.care['Cahaya']);
  late final water =
      TextEditingController(text: widget.editing?.care['Penyiraman']);
  late final soil =
      TextEditingController(text: widget.editing?.care['Media tanam']);
  final nameFocus = FocusNode(),
      scientificFocus = FocusNode(),
      descriptionFocus = FocusNode();
  late final originalCategory = widget.editing?.categoryLabel ??
      widget.initialCategory ??
      PlantCategory.foliage.label;
  late String category = originalCategory;
  late PlantPhoto? photo = widget.editing?.photo;
  String? photoMessage, scientificHint, saveError;
  bool categoryAdded = false,
      loadingPhoto = false,
      saving = false,
      attempted = false,
      confirming = false;
  int photoRequest = 0;

  bool get dirty {
    final p = widget.editing;
    return name.text != (p?.name ?? '') ||
        scientific.text != (p?.scientificName ?? '') ||
        description.text != (p?.description ?? '') ||
        family.text != (p?.taxonomy.fields['family'] ?? '') ||
        light.text != (p?.care['Cahaya'] ?? '') ||
        water.text != (p?.care['Penyiraman'] ?? '') ||
        soil.text != (p?.care['Media tanam'] ?? '') ||
        category != originalCategory ||
        photo != p?.photo;
  }

  @override
  void dispose() {
    for (final c in [
      name,
      scientific,
      description,
      family,
      light,
      water,
      soil
    ]) {
      c.dispose();
    }
    for (final f in [nameFocus, scientificFocus, descriptionFocus]) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> backAttempt(bool didPop, Object? _) async {
    if (didPop || saving || !dirty || confirming) return;
    confirming = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Buang perubahan?'),
        content: const Text('Isian tanaman yang belum disimpan akan hilang.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Buang perubahan')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Lanjut mengisi')),
        ],
      ),
    );
    if (!mounted) return;
    confirming = false;
    if (discard == true) Navigator.of(context).pop();
  }

  Future<void> newCategory() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final label = await promptCategory(context, widget.profile);
    if (!mounted || label == null) return;
    setState(() {
      category = label;
      categoryAdded = true;
    });
  }

  void focusField(FocusNode node) {
    node.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = node.context;
      if (mounted && target != null) {
        Scrollable.ensureVisible(target,
            alignment: .16, duration: const Duration(milliseconds: 180));
      }
    });
  }

  Future<void> findPhoto() async {
    if (saving || loadingPhoto) return;
    final query = scientific.text.trim();
    if (query.length < 3) {
      setState(
          () => scientificHint = 'Isi minimal 3 karakter untuk mencari foto.');
      focusField(scientificFocus);
      return;
    }
    final ticket = ++photoRequest;
    setState(() {
      loadingPhoto = true;
      photoMessage = null;
    });
    try {
      final result = await widget.photos.forSpecies(query);
      if (!mounted || ticket != photoRequest) return;
      setState(() {
        if (result != null) photo = result;
        photoMessage = result == null
            ? 'Tidak ada foto yang cocok. Kamu tetap bisa menyimpan tanaman.'
            : 'Periksa foto ini sebelum menyimpan.';
      });
    } catch (_) {
      if (mounted && ticket == photoRequest) {
        setState(() => photoMessage =
            'Foto belum bisa dimuat. Coba lagi atau simpan tanpa foto.');
      }
    } finally {
      if (mounted && ticket == photoRequest)
        setState(() => loadingPhoto = false);
    }
  }

  Future<void> save() async {
    if (saving) return;
    setState(() {
      attempted = true;
      saveError = null;
    });
    if (!form.currentState!.validate()) {
      focusField(name.text.trim().isEmpty
          ? nameFocus
          : scientific.text.trim().isEmpty
              ? scientificFocus
              : descriptionFocus);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      saving = true;
      photoRequest++;
      loadingPhoto = false;
    });
    final builtIn =
        PlantCategory.values.where((c) => c.label == category).firstOrNull;
    final previous = widget.editing;
    final taxonomy = <String, String>{
      ...?previous?.taxonomy.fields,
      'kingdom': 'Plantae'
    };
    if (family.text.trim().isEmpty) {
      taxonomy.remove('family');
    } else {
      taxonomy['family'] = family.text.trim();
    }
    final care = {...?previous?.care};
    for (final entry in {
      'Cahaya': light,
      'Penyiraman': water,
      'Media tanam': soil
    }.entries) {
      final value = entry.value.text.trim();
      if (value.isEmpty) {
        care.remove(entry.key);
      } else {
        care[entry.key] = value;
      }
    }
    final value = Plant(
      id: previous?.id ?? 'user-${DateTime.now().microsecondsSinceEpoch}',
      name: name.text.trim(),
      scientificName: scientific.text.trim(),
      category: builtIn ?? PlantCategory.foliage,
      customCategory: builtIn == null ? category : null,
      description: description.text.trim(),
      traits: previous?.traits ?? const [],
      care: care,
      taxonomy: Taxonomy(taxonomy),
      source: previous?.source ?? 'Entri pengguna',
      photo: photo,
    );
    try {
      await widget.profile.savePlant(value);
      if (mounted) Navigator.of(context).pop(value);
    } catch (_) {
      if (mounted)
        setState(() {
          saving = false;
          saveError =
              'Tanaman belum tersimpan. Isianmu masih di sini; coba simpan lagi.';
        });
    }
  }

  Widget field(
    TextEditingController controller,
    String label, {
    String? hint,
    String? requiredError,
    FocusNode? focus,
    int lines = 1,
    int max = 120,
    bool species = false,
  }) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            controller: controller,
            focusNode: focus,
            enabled: !saving,
            maxLength: max,
            minLines: lines,
            maxLines: lines,
            scrollPadding: const EdgeInsets.all(26),
            keyboardType:
                lines > 1 ? TextInputType.multiline : TextInputType.text,
            textInputAction:
                lines > 1 ? TextInputAction.newline : TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
                labelText: label,
                hintText: hint,
                helperText: species ? scientificHint : null,
                helperMaxLines: 2,
                counterText: '',
                alignLabelWithHint: lines > 1,
                errorMaxLines: 3),
            validator: (v) => requiredError != null && (v ?? '').trim().isEmpty
                ? requiredError
                : null,
            onChanged: (_) => setState(() {
              saveError = null;
              if (species) {
                photoRequest++;
                photo = null;
                photoMessage = null;
                scientificHint = null;
                loadingPhoto = false;
              }
            }),
          ));

  Widget optional(
          {required IconData icon,
          required String title,
          required String subtitle,
          required List<Widget> children}) =>
      Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 14),
            childrenPadding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            shape: const Border(),
            collapsedShape: const Border(),
            leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
            title: Text(title),
            subtitle: Text(subtitle),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope<Object?>(
      canPop: !dirty && !saving,
      onPopInvokedWithResult: backAttempt,
      child: Scaffold(
        appBar: AppBar(
            title: Text(
                widget.editing == null ? 'Tambah Tanaman' : 'Ubah Tanaman')),
        body: SafeArea(
            child: Column(children: [
          Expanded(
              child: Form(
                  key: form,
                  autovalidateMode: attempted
                      ? AutovalidateMode.onUserInteraction
                      : AutovalidateMode.disabled,
                  child: PageFrame(width: 650, bottomPadding: 18, children: [
                    const SizedBox(height: 6),
                    const SectionTitle('Identitas tanaman',
                        caption:
                            'Isi nama tanaman, nama ilmiah, dan deskripsi. Foto dan perawatan bisa dilengkapi nanti.'),
                    field(name, 'Nama tanaman',
                        hint: 'Contoh: Krisan',
                        focus: nameFocus,
                        requiredError: 'Isi nama tanaman.'),
                    field(scientific, 'Nama ilmiah',
                        hint: 'Contoh: Chrysanthemum indicum',
                        focus: scientificFocus,
                        species: true,
                        requiredError: 'Isi nama ilmiah.'),
                    field(description, 'Deskripsi',
                        hint: 'Apa ciri tanaman ini?',
                        focus: descriptionFocus,
                        requiredError: 'Isi deskripsi singkat.',
                        lines: 2,
                        max: 600),
                    DropdownButtonFormField<String>(
                      key: ValueKey(category),
                      initialValue: category,
                      isExpanded: true,
                      decoration: InputDecoration(
                          labelText: 'Kategori',
                          helperText: categoryAdded
                              ? 'Kategori baru sudah dipilih.'
                              : null,
                          helperMaxLines: 2),
                      items: [
                        for (final label in [
                          ...PlantCategory.values.map((c) => c.label),
                          ...widget.profile.categories
                        ])
                          DropdownMenuItem(
                              value: label,
                              child:
                                  Text(label, overflow: TextOverflow.ellipsis))
                      ],
                      onChanged: saving
                          ? null
                          : (value) {
                              if (value != null)
                                setState(() {
                                  category = value;
                                  categoryAdded = false;
                                });
                            },
                    ),
                    Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                            onPressed: saving ? null : newCategory,
                            icon: const Icon(Icons.create_new_folder_outlined,
                                size: 18),
                            label: const Text('Buat kategori baru'))),
                    const SizedBox(height: 8),
                    optional(
                        icon: Icons.photo_library_outlined,
                        title: 'Foto tanaman',
                        subtitle: photo == null
                            ? 'Opsional · dari iNaturalist'
                            : 'Foto sudah dipilih',
                        children: [
                          if (photo case final image?) ...[
                            ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image(
                                    image: image.asset == null
                                        ? NetworkImage(image.url)
                                        : AssetImage(image.asset!)
                                            as ImageProvider,
                                    height: 140,
                                    fit: BoxFit.cover,
                                    semanticLabel: 'Pratinjau foto tanaman',
                                    errorBuilder: (_, error, stack) =>
                                        const Text(
                                            'Pratinjau foto belum tersedia.'))),
                            PhotoCredit(photo: image),
                            TextButton(
                                onPressed: saving
                                    ? null
                                    : () => setState(() {
                                          photoRequest++;
                                          photo = null;
                                          photoMessage = null;
                                          loadingPhoto = false;
                                        }),
                                child: const Text('Lepas foto')),
                          ],
                          OutlinedButton.icon(
                              onPressed:
                                  saving || loadingPhoto ? null : findPhoto,
                              icon: const Icon(Icons.search),
                              label: Text(loadingPhoto
                                  ? 'Mencari foto…'
                                  : 'Cari foto di iNaturalist')),
                          if (photoMessage != null)
                            Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Semantics(
                                    liveRegion: true,
                                    child: Text(photoMessage!))),
                        ]),
                    const SizedBox(height: 9),
                    optional(
                        icon: Icons.water_drop_outlined,
                        title: 'Famili dan perawatan',
                        subtitle: 'Opsional · bisa dilengkapi nanti',
                        children: [
                          field(family, 'Famili (opsional)'),
                          field(light, 'Cahaya (opsional)', max: 300),
                          field(water, 'Penyiraman (opsional)', max: 300),
                          field(soil, 'Media tanam (opsional)', max: 300),
                        ]),
                  ]))),
          Material(
              color: theme.colorScheme.surfaceContainerLow,
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      border: Border(
                          top: BorderSide(
                              color: theme.colorScheme.outlineVariant))),
                  child: Center(
                      child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (saveError != null)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 5),
                                  child: Semantics(
                                      liveRegion: true,
                                      child: Text(saveError!,
                                          style: TextStyle(
                                              color:
                                                  theme.colorScheme.error)))),
                            FilledButton.icon(
                                onPressed: saving ? null : save,
                                icon: const Icon(Icons.check_rounded),
                                label: Text(saving
                                    ? 'Menyimpan…'
                                    : loadingPhoto && photo == null
                                        ? 'Simpan tanpa foto'
                                        : 'Simpan tanaman')),
                          ]),
                    ),
                  )))),
        ])),
      ),
    );
  }
}
