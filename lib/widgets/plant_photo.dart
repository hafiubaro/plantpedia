import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/plant.dart';
import 'botanical_art.dart';

class PlantPicture extends StatelessWidget {
  const PlantPicture({super.key, required this.plant});
  final Plant plant;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() =>
        BotanicalArt(category: plant.category, variant: plant.id);
    final photo = plant.photo;
    if (photo == null) return placeholder();
    final label = 'Foto ${plant.name}';
    if (photo.asset != null) {
      return Image.asset(photo.asset!,
          fit: BoxFit.cover,
          width: double.infinity,
          semanticLabel: label,
          errorBuilder: (_, error, stack) => placeholder());
    }
    return Image.network(photo.url,
        fit: BoxFit.cover,
        width: double.infinity,
        semanticLabel: label,
        frameBuilder: (context, child, frame, sync) =>
            sync || frame != null ? child : placeholder(),
        errorBuilder: (_, error, stack) => placeholder());
  }
}

class PhotoCredit extends StatelessWidget {
  const PhotoCredit({super.key, required this.photo});
  final PlantPhoto photo;
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.photo_outlined),
        title: Text('Foto · ${photo.licenseLabel}'),
        subtitle: Text(photo.credit),
        trailing: IconButton(
          tooltip: 'Salin sumber foto',
          icon: const Icon(Icons.link),
          onPressed: () async {
            try {
              await Clipboard.setData(
                  ClipboardData(text: '${photo.source}\n${photo.licenseInfo}'));
              if (context.mounted)
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Sumber dan tautan lisensi disalin.')),
                );
            } on Exception {
              if (context.mounted)
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Tidak dapat mengakses papan klip.')),
                );
            }
          },
        ),
      );
}
