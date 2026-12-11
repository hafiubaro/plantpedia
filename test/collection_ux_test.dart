import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantpedia/data/inaturalist.dart';
import 'package:plantpedia/data/profiles.dart';
import 'package:plantpedia/models/plant.dart';
import 'package:plantpedia/pages/manage_page.dart';
import 'package:plantpedia/theme.dart';

class _RetryStorage extends MemoryProfileStorage {
  bool fail = false;
  @override
  Future<void> write(String value) async {
    if (fail) throw StateError('penyimpanan sementara tidak tersedia');
    await super.write(value);
  }
}

Future<Profile> account({ProfileStorage? storage}) async =>
    Profiles(storage ?? MemoryProfileStorage(),
            derive: (a, b) async => 'uji:$a')
        .authenticate('pribadi@contoh.id', 'tanaman-ujicoba', register: true);

Future<void> showCollection(
  WidgetTester t,
  Profile profile, {
  Size size = const Size(360, 740),
  double scale = 1,
  Brightness brightness = Brightness.light,
  InaturalistPhotos? photos,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(MaterialApp(
    theme: buildTheme(brightness),
    builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!),
    home: ManagePage(
        profile: profile,
        photos:
            photos ?? InaturalistPhotos(fetch: (_) async => '{"results":[]}')),
  ));
  await t.pumpAndSettle();
}

Future<void> tapText(WidgetTester t, String label) async {
  final target = find.text(label);
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

Finder entry(String label) => find.widgetWithText(TextFormField, label);
Future<void> type(WidgetTester t, String label, String value) async {
  final f = entry(label);
  await t.ensureVisible(f);
  await t.enterText(f, value);
  await t.pump();
}

Plant plant(String id, String name, String? group) => Plant(
    id: id,
    name: name,
    scientificName: 'Nama $id',
    category: PlantCategory.foliage,
    customCategory: group,
    description: 'Catatan awal',
    care: const {},
    traits: const [],
    taxonomy: const Taxonomy({}),
    source: 'Entri pengguna');

void main() {
  testWidgets(
      'Buat kategori di tengah formulir, tolak duplikat, pilih nama baku, dan pertahankan isian',
      (t) async {
    final profile = await account();
    await showCollection(t, profile);
    await tapText(t, 'Tambah tanaman');
    await type(t, 'Nama tanaman', 'Krisan pot');
    await type(t, 'Nama ilmiah', 'Chrysanthemum indicum');
    await type(t, 'Deskripsi', 'Bunga kuning di depan rumah.');
    await tapText(t, 'Buat kategori baru');
    final field = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField));
    await t.enterText(field, ' hErBaL ');
    await tapText(t, 'Simpan kategori');
    expect(find.text('Nama kategori sudah ada.'), findsOneWidget);
    await t.enterText(field, '  Pot   teras ');
    await tapText(t, 'Simpan kategori');
    expect(profile.categories, ['Pot teras']);
    expect(
        t
            .state<FormFieldState<String>>(
                find.byType(DropdownButtonFormField<String>))
            .value,
        'Pot teras');
    expect(t.widget<TextFormField>(entry('Nama tanaman')).controller!.text,
        'Krisan pot');
    await tapText(t, 'Simpan tanaman');
    expect(profile.plants.single.categoryLabel, 'Pot teras');
    expect(profile.plants.single.description, 'Bunga kuning di depan rumah.');
    expect(find.text('Krisan pot'), findsOneWidget);
    expect(find.text('1 tanaman  ·  1 kategori pribadi'), findsOneWidget);
  });

  testWidgets(
      'Validasi mengarahkan ke isian kosong; tombol kembali melindungi draf yang berubah',
      (t) async {
    final profile = await account();
    await showCollection(t, profile);
    await tapText(t, 'Tambah tanaman');
    await tapText(t, 'Simpan tanaman');
    expect(find.text('Isi nama tanaman.'), findsOneWidget);
    expect(
        t
            .widget<EditableText>(find.descendant(
                of: entry('Nama tanaman'), matching: find.byType(EditableText)))
            .focusNode
            .hasFocus,
        isTrue);
    await type(t, 'Nama tanaman', 'Belum selesai');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Buang perubahan?'), findsOneWidget);
    await tapText(t, 'Lanjut mengisi');
    expect(t.widget<TextFormField>(entry('Nama tanaman')).controller!.text,
        'Belum selesai');
    await t.pageBack();
    await t.pumpAndSettle();
    await tapText(t, 'Buang perubahan');
    expect(profile.plants, isEmpty);
    expect(find.text('Catat tanaman pertamamu'), findsOneWidget);
    await tapText(t, 'Tambah tanaman');
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Buang perubahan?'), findsNothing);
    expect(find.text('Catat tanaman pertamamu'), findsOneWidget);
  });

  testWidgets(
      'Kategori membatasi tanaman, pencarian dapat direset, pengubahan tidak membuat duplikat',
      (t) async {
    final p = await account();
    await p.addCategory('Balkon', const []);
    await p.savePlant(plant('a', 'Sirih teras', 'Balkon'));
    await p.savePlant(plant('b', 'Paku hias', null));
    await showCollection(t, p);
    await tapText(t, 'Kategori');
    expect(find.text('1 tanaman'), findsOneWidget);
    await tapText(t, 'Balkon');
    expect(find.text('Sirih teras'), findsOneWidget);
    expect(find.text('Paku hias'), findsNothing);
    await t.tap(find.byTooltip('Cari tanaman pribadi'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Tidak ada yang cocok');
    await t.pumpAndSettle();
    expect(find.text('Tidak ada hasil'), findsOneWidget);
    await tapText(t, 'Hapus pencarian');
    expect(find.text('Sirih teras'), findsOneWidget);
    await tapText(t, 'Sirih teras');
    await type(t, 'Nama tanaman', 'Sirih baru');
    await tapText(t, 'Famili dan perawatan');
    await type(t, 'Penyiraman (opsional)', 'Cek media di pagi hari.');
    await tapText(t, 'Simpan tanaman');
    expect(p.plants.length, 2);
    expect(p.plants.firstWhere((v) => v.id == 'a').care['Penyiraman'],
        'Cek media di pagi hari.');
    expect(find.text('Sirih baru'), findsOneWidget);
    await t.tap(find.byTooltip('Tampilkan semua tanaman'));
    await t.pumpAndSettle();
    expect(find.text('Paku hias'), findsOneWidget);
  });

  testWidgets(
      'Gagal menyimpan tidak menghilangkan isian; percobaan ulang menyimpan tepat satu tanaman',
      (t) async {
    final storage = _RetryStorage();
    final p = await account(storage: storage);
    await showCollection(t, p);
    await tapText(t, 'Tambah tanaman');
    await type(t, 'Nama tanaman', 'Anggrek teras');
    await type(t, 'Nama ilmiah', 'Phalaenopsis amabilis');
    await type(t, 'Deskripsi', 'Koleksi rumah');
    storage.fail = true;
    await tapText(t, 'Simpan tanaman');
    expect(p.plants, isEmpty);
    expect(find.textContaining('Tanaman belum tersimpan.'), findsOneWidget);
    expect(t.widget<TextFormField>(entry('Nama tanaman')).controller!.text,
        'Anggrek teras');
    storage.fail = false;
    await tapText(t, 'Simpan tanaman');
    expect(p.plants.single.name, 'Anggrek teras');
    expect(find.text('Tanaman ditambahkan.'), findsOneWidget);
  });

  testWidgets('Tombol simpan tetap di atas papan ketik pada layar sempit',
      (t) async {
    final p = await account();
    await showCollection(t, p, size: const Size(336, 700));
    await tapText(t, 'Tambah tanaman');
    await type(t, 'Nama tanaman', 'Bunga teras');
    t.view.viewInsets = const FakeViewPadding(bottom: 272);
    addTearDown(t.view.resetViewInsets);
    await t.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Simpan tanaman');
    expect(t.getBottomLeft(button).dy, lessThanOrEqualTo(700 - 272));
    expect(button.hitTestable(), findsOneWidget);
    await t.tap(button);
    await t.pumpAndSettle();
    expect(find.text('Isi nama ilmiah.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Hasil pencarian foto lama tidak dipasang ketika nama ilmiah sudah berubah',
      (t) async {
    final p = await account();
    final response = Completer<String>();
    await showCollection(t, p,
        photos: InaturalistPhotos(fetch: (_) => response.future));
    await tapText(t, 'Tambah tanaman');
    await type(t, 'Nama tanaman', 'Catatan pot');
    await type(t, 'Nama ilmiah', 'Mentha spicata');
    await type(t, 'Deskripsi', 'Tanaman di teras.');
    await tapText(t, 'Foto tanaman');
    await tapText(t, 'Cari foto di iNaturalist');
    expect(find.text('Simpan tanpa foto'), findsOneWidget);
    await type(t, 'Nama ilmiah', 'Ocimum basilicum');
    response.complete(
        '{"results":[{"id":7,"name":"Mentha spicata","iconic_taxon_name":"Plantae","default_photo":{"id":12,"license_code":"cc0","attribution":"Fotografer","medium_url":"https://static.inaturalist.org/photos/12/medium.jpeg"}}]}');
    await t.pumpAndSettle();
    await tapText(t, 'Simpan tanaman');
    expect(p.plants.single.scientificName, 'Ocimum basilicum');
    expect(p.plants.single.photo, isNull);
  });

  for (final (size, scale, mode) in [
    (const Size(336, 730), 1.0, Brightness.light),
    (const Size(320, 690), 1.8, Brightness.dark),
    (const Size(900, 740), 1.2, Brightness.light),
  ]) {
    testWidgets(
        'Kelola koleksi dan formulir pada ${size.width} dp, font $scale, ${mode.name}',
        (t) async {
      final p = await account();
      await showCollection(t, p, size: size, scale: scale, brightness: mode);
      expect(find.text('Catat tanaman pertamamu'), findsOneWidget);
      await tapText(t, 'Kategori');
      await tapText(t, 'Tambah kategori');
      expect(find.text('Nama kategori'), findsOneWidget);
      await tapText(t, 'Batal');
      await tapText(t, 'Tanaman');
      await tapText(t, 'Tambah tanaman');
      expect(find.text('Simpan tanaman').hitTestable(), findsOneWidget);
      await tapText(t, 'Simpan tanaman');
      expect(find.text('Isi nama tanaman.'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
