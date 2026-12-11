import 'package:flutter/material.dart';

import '../data/profiles.dart';
import '../models/plant.dart';

/// The saved label is returned after storage succeeds. Both entry points use
/// the same validation and the same canonical label.
Future<String?> promptCategory(BuildContext context, Profile profile) =>
    showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CategoryDialog(profile),
    );

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog(this.profile);
  final Profile profile;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final field = TextEditingController();
  String? error;
  bool saving = false;

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final saved = await widget.profile.addCategory(
          field.text, PlantCategory.values.map((category) => category.label));
      if (mounted) Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = e is ProfileException
            ? e.message
            : 'Kategori belum tersimpan. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<String>(
        canPop: !saving,
        child: AlertDialog(
          scrollable: true,
          title: const Text('Tambah kategori'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Buat kelompok sendiri, misalnya berdasarkan lokasi.'),
              const SizedBox(height: 16),
              TextField(
                  controller: field,
                  autofocus: true,
                  readOnly: saving,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  maxLength: 32,
                  onSubmitted: (_) => save(),
                  onChanged: (_) {
                    if (error != null) setState(() => error = null);
                  },
                  decoration: InputDecoration(
                    labelText: 'Nama kategori',
                    hintText: 'Contoh: Tanaman balkon',
                    errorText: error,
                    errorMaxLines: 3,
                  )),
            ],
          ),
          actions: [
            TextButton(
                onPressed: saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Batal')),
            FilledButton(
                onPressed: saving ? null : save,
                child: Text(saving ? 'Menyimpan…' : 'Simpan kategori')),
          ],
        ),
      );
}
