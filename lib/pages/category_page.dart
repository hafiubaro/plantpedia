import 'package:flutter/material.dart';

import '../models/plant.dart';
import '../theme.dart';
import '../widgets/canopy_panel.dart';
import '../widgets/layout.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({
    super.key,
    required this.plants,
    required this.category,
    required this.onPlant,
    this.customLabel,
  });
  final List<Plant> plants;
  final PlantCategory category;
  final ValueChanged<Plant> onPlant;
  final String? customLabel;

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  var query = '';

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final results = browsePlants(widget.plants,
        query: query, label: widget.customLabel ?? category.label);
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori Tanaman')),
      body: PageFrame(
        children: [
          CanopyPanel(
            eyebrow: 'KOLEKSI TANAMAN',
            title: widget.customLabel ?? category.label,
            description: widget.customLabel == null
                ? category.caption
                : 'Kategori pribadi',
            color: category.boldColor,
            accent: category.boldAccent,
          ),
          const SizedBox(height: 16),
          TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: const InputDecoration(
              hintText: 'Cari dalam kategori',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 22),
          SectionTitle('${results.length} tanaman'),
          PlantList(plants: results, onSelect: widget.onPlant),
        ],
      ),
    );
  }
}
