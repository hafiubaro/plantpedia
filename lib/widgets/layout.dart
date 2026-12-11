import 'package:flutter/material.dart';

import '../models/plant.dart';
import '../theme.dart';
import 'plant_photo.dart';

class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.children,
    this.width = 960,
    this.bottomPadding = 40,
  });
  final List<Widget> children;
  final double width;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width),
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.caption});
  final String title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          if (caption != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                caption!,
                style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
              ),
            ),
        ],
      ),
    );
  }
}

/// Label kategori berbentuk pil, berwarna sesuai kategori.
class CategoryPill extends StatelessWidget {
  const CategoryPill({super.key, required this.category, this.label});
  final PlantCategory category;
  final String? label;

  @override
  Widget build(BuildContext context) {
    const ink = Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: category.boldColor,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 14, color: category.boldAccent),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label ?? category.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ilustrasi tanaman. Tag [Hero] yang sama dipakai di daftar dan di Detail,
/// sehingga ilustrasi "terbang" saat berpindah halaman.
class PlantArt extends StatelessWidget {
  const PlantArt({
    super.key,
    required this.plant,
    this.radius = 18,
    this.hero = true,
  });
  final Plant plant;
  final double radius;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final art = DecoratedBox(
      decoration: BoxDecoration(
        color: plant.category.tintOf(context),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: PlantPicture(plant: plant)),
    );
    return hero ? Hero(tag: 'plant-art-${plant.id}', child: art) : art;
  }
}

class PlantCard extends StatelessWidget {
  const PlantCard({
    super.key,
    required this.plant,
    required this.onPressed,
    this.showCategory = false,
    this.hero = true,
  });
  final Plant plant;
  final VoidCallback onPressed;
  final bool showCategory;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 132,
            child: Stack(fit: StackFit.expand, children: [
              PlantArt(plant: plant, hero: hero, radius: 0),
              Positioned(
                  top: 8,
                  right: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        color: canopy, borderRadius: BorderRadius.circular(9)),
                    child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(Icons.arrow_outward_rounded,
                            color: sprout, size: 16)),
                  )),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(plant.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium),
              const SizedBox(height: 3),
              Text(plant.scientificName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: scheme.onSurfaceVariant)),
              if (showCategory) ...[
                const SizedBox(height: 8),
                CategoryPill(
                    category: plant.category, label: plant.categoryLabel),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

class PlantList extends StatelessWidget {
  const PlantList({
    super.key,
    required this.plants,
    required this.onSelect,
    this.showCategory = false,
    this.hero = true,
  });
  final List<Plant> plants;
  final ValueChanged<Plant> onSelect;
  final bool showCategory;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    if (plants.isEmpty) {
      return const StatusPanel(
        icon: Icons.search_off_rounded,
        title: 'Tanaman tidak ditemukan',
        description: 'Coba nama umum, nama ilmiah, atau famili lain.',
      );
    }
    return LayoutBuilder(builder: (context, box) {
      const gap = 12.0;
      final columns = box.maxWidth >= 755
          ? 4
          : box.maxWidth >= 505
              ? 3
              : box.maxWidth >= 266
                  ? 2
                  : 1;
      final width = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final plant in plants)
          SizedBox(
              width: width,
              child: PlantCard(
                plant: plant,
                showCategory: showCategory,
                hero: hero,
                onPressed: () => onSelect(plant),
              )),
      ]);
    });
  }
}

class StatusPanel extends StatelessWidget {
  const StatusPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
  });
  final String title, description;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: scheme.onPrimaryContainer, size: 28),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45),
          ),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}

class TaxonomyTable extends StatelessWidget {
  const TaxonomyTable(this.taxonomy, {super.key});
  final Taxonomy taxonomy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entries = [
      for (final item in Taxonomy.labels.entries)
        if (taxonomy.fields.containsKey(item.key)) item,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < entries.length; i++) ...[
              if (i > 0) const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        entries[i].value,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        taxonomy.fields[entries[i].key]!,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
