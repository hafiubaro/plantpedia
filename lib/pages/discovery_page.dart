import 'package:flutter/material.dart';

import '../data/gbif.dart';
import '../models/plant.dart';
import '../widgets/layout.dart';
import '../widgets/canopy_panel.dart';
import '../theme.dart';

class DiscoveryPage extends StatefulWidget {
  const DiscoveryPage({
    super.key,
    required this.repository,
    this.initialQuery = '',
  });
  final GbifRepository repository;
  final String initialQuery;

  @override
  State<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends State<DiscoveryPage> {
  static const examples = ['Ficus', 'Rosa', 'Aloe', 'Ocimum'];

  late final field = TextEditingController(text: widget.initialQuery);
  Future<List<Taxonomy>>? results;
  String? validation;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.trim().length >= 2) {
      results = widget.repository.discover(widget.initialQuery);
    }
  }

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void _search() {
    FocusScope.of(context).unfocus();
    final input = field.text.trim();
    setState(() {
      validation = input.length < 2 ? 'Masukkan minimal dua karakter.' : null;
      results = validation == null ? widget.repository.discover(input) : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Jelajah GBIF')),
      body: PageFrame(
        children: [
          const CanopyPanel(
            eyebrow: 'KLASIFIKASI ONLINE',
            title: 'Cari spesies secara online',
            description:
                'Gunakan nama ilmiah, misalnya Ficus atau Rosa. Hasil GBIF berisi data klasifikasi.',
            accent: sunlight,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: field,
            onSubmitted: (_) => _search(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Nama ilmiah',
              errorText: validation,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _search, child: const Text('Cari di GBIF')),
          const SizedBox(height: 18),
          if (results == null) ...[
            Text(
              'Coba cari',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in examples)
                  ActionChip(
                    label: Text(name),
                    onPressed: () {
                      field.text = name;
                      _search();
                    },
                  ),
              ],
            ),
          ] else
            FutureBuilder<List<Taxonomy>>(
              future: results,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return StatusPanel(
                    icon: Icons.cloud_off_outlined,
                    title: 'GBIF belum dapat diakses',
                    description:
                        'Periksa internet atau gunakan katalog di beranda.',
                    action: TextButton(
                      onPressed: _search,
                      child: const Text('Coba lagi'),
                    ),
                  );
                }
                final items = snapshot.data ?? const <Taxonomy>[];
                if (items.isEmpty) {
                  return const StatusPanel(
                    icon: Icons.search_off_rounded,
                    title: 'Tidak ada spesies yang cocok',
                    description: 'Coba nama ilmiah yang lebih singkat.',
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionTitle(
                      '${items.length} hasil',
                      caption:
                          'Sumber data: Global Biodiversity Information Facility.',
                    ),
                    for (final item in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: ExpansionTile(
                            shape: const Border(),
                            collapsedShape: const Border(),
                            leading: Icon(
                              Icons.local_florist_outlined,
                              color: scheme.primary,
                            ),
                            title: Text(
                              item.scientificName!,
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              item.fields['family'] ?? 'Famili tidak tersedia',
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  0,
                                  10,
                                  10,
                                ),
                                child: TaxonomyTable(item),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
