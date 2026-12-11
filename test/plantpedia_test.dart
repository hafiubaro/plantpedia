import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantpedia/data/catalog.dart';
import 'package:plantpedia/data/profiles.dart';
import 'package:plantpedia/data/inaturalist.dart';
import 'package:plantpedia/data/gbif.dart';
import 'package:plantpedia/data/reminder_store.dart';
import 'package:plantpedia/main.dart';
import 'package:plantpedia/models/plant.dart';
import 'package:plantpedia/models/reminder.dart';
import 'package:plantpedia/pages/category_page.dart';
import 'package:plantpedia/pages/detail_page.dart';
import 'package:plantpedia/pages/discovery_page.dart';
import 'package:plantpedia/pages/reminders_page.dart';
import 'package:plantpedia/widgets/layout.dart';

const onlineMonstera = {
  'usageKey': 2868241,
  'rank': 'SPECIES',
  'kingdom': 'Plantae',
  'matchType': 'EXACT',
  'scientificName': 'Monstera deliciosa Liebm.',
  'family': 'Araceae',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Plant> plants;

  setUpAll(() async {
    plants = decodePlants(await rootBundle.loadString('assets/plants.json'));
  });

  test('Katalog lokal memuat dua belas profil dan lima kategori terisi', () {
    expect(plants, hasLength(12));
    expect(plants.map((p) => p.category).toSet(), PlantCategory.values.toSet());
    expect(
      plants.every((p) =>
          p.care.length == 3 && p.traits.isNotEmpty && p.photo?.asset != null),
      isTrue,
    );
  });

  test('Pencarian nama, famili, dan kategori bekerja tanpa internet', () {
    expect(
      filterPlants(plants, '   dRaCaEna   TRIFASCIATA ').single.id,
      'sansevieria',
    );
    expect(filterPlants(plants, 'Araceae').map((p) => p.id).toSet(),
        {'monstera', 'sirih-gading'});
    expect(
      filterPlants(plants, 'monstera', category: PlantCategory.flower),
      isEmpty,
    );
  });

  test(
    'GBIF memetakan exact match dan mempertahankan cache saat penyegaran gagal',
    () async {
      var available = true;
      final repository = GbifRepository(
        fetch: (uri) async {
          expect(uri.path, '/v1/species/match');
          expect(uri.queryParameters['name'], 'Monstera deliciosa');
          if (!available) throw const FormatException('No response');
          return jsonEncode(onlineMonstera);
        },
      );
      final plant = plants.first;
      final online = await repository.classify(plant, refresh: true);
      expect(online.source, TaxonomySource.online);
      expect(online.taxonomy.key, 2868241);
      available = false;
      final cached = await repository.classify(plant, refresh: true);
      expect(cached.source, TaxonomySource.cached);
      expect(cached.taxonomy.key, online.taxonomy.key);
    },
  );

  test('Kecocokan kabur tidak menggantikan klasifikasi lokal', () async {
    final repository = GbifRepository(
      fetch: (_) async => jsonEncode({...onlineMonstera, 'matchType': 'FUZZY'}),
    );
    final result = await repository.classify(plants.first);
    expect(result.source, TaxonomySource.local);
    expect(result.taxonomy.fields['family'], 'Araceae');
  });

  test(
    'Jelajah hanya menampilkan spesies tumbuhan yang valid dan unik',
    () async {
      final valid = {...onlineMonstera, 'key': 2868241}..remove('usageKey');
      final repository = GbifRepository(
        fetch: (uri) async {
          expect(uri.path, '/v1/species/suggest');
          expect(uri.queryParameters['higherTaxonKey'], '6');
          return jsonEncode([
            valid,
            valid,
            {...valid, 'kingdom': 'Animalia'},
            {...valid, 'rank': 'GENUS'},
          ]);
        },
      );
      expect((await repository.discover(' Monstera ')).map((t) => t.key), [
        2868241,
      ]);
    },
  );

  test(
    'Jadwal menggabungkan tanggal dan waktu serta mempertahankan data kanal',
    () {
      final date = combineSchedule(DateTime(2027, 1, 2, 21), 8, 30);
      final first = CareReminder(
        id: '1',
        plantId: 'monstera',
        plantName: 'Monstera',
        task: 'Cek media',
        dueAt: date,
      );
      final restored = CareReminder.fromMap(first.toMap());
      expect(restored.toMap(), first.toMap());
      expect(restored.dueAt, DateTime(2027, 1, 2, 8, 30));
    },
  );

  testWidgets('Mode UTS menavigasi Beranda ke kategori dan detail lokal', (
    tester,
  ) async {
    await tester.pumpWidget(
      PlantPedia(
          accountsEnabled: false, isUas: false, catalog: () async => plants),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Jadwal Perawatan'), findsNothing);
    await tester.tap(find.text('Hias daun'));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryPage), findsOneWidget);
    await tester.tap(find.text('Monstera'));
    await tester.pumpAndSettle();
    expect(find.byType(DetailPage), findsOneWidget);
    expect(find.text('Sumber: katalog lokal'), findsOneWidget);
    expect(find.text('Panduan perawatan'), findsOneWidget);
    expect(find.text('Atur pengingat perawatan'), findsNothing);
  });

  testWidgets('Mode UAS membuka hasil online dan memuat baris klasifikasi', (
    tester,
  ) async {
    final repository = GbifRepository(
      fetch: (_) async => jsonEncode([onlineMonstera]),
    );
    await tester.pumpWidget(
      PlantPedia(
          accountsEnabled: false,
          isUas: true,
          catalog: () async => plants,
          gbif: repository),
    );
    await tester.pumpAndSettle();
    final open = find.text('Jelajah GBIF');
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(find.byType(DiscoveryPage), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Monstera');
    await tester.tap(find.text('Cari di GBIF'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monstera deliciosa Liebm.'));
    await tester.pumpAndSettle();
    expect(find.text('Kingdom'), findsOneWidget);
    expect(find.text('Plantae'), findsOneWidget);
  });

  testWidgets('Jadwal dapat ditambah, dibuka untuk diubah, dan dihapus', (
    tester,
  ) async {
    final store = SessionReminderStore();
    await tester.pumpWidget(
      PlantPedia(
          accountsEnabled: false,
          isUas: true,
          catalog: () async => plants,
          reminders: store),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Jadwal Perawatan'));
    await tester.pumpAndSettle();
    expect(find.byType(RemindersPage), findsOneWidget);
    await tester.tap(find.text('Tambah jadwal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan jadwal'));
    await tester.pumpAndSettle();
    expect((await store.list()).single.plantId, 'monstera');
    await tester.tap(find.text('Cek kelembapan media'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah pengingat'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus jadwal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(await store.list(), isEmpty);
  });

  for (final width in [320.0, 980.0]) {
    testWidgets('Layout beranda aman pada lebar $width', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
          PlantPedia(accountsEnabled: false, catalog: () async => plants));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Pencarian di Beranda menampilkan hasil dan dapat dihapus', (
    tester,
  ) async {
    await tester.pumpWidget(
      PlantPedia(
          accountsEnabled: false, isUas: false, catalog: () async => plants),
    );
    await tester.pumpAndSettle();
    expect(find.text('Semua tanaman'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'monstera');
    await tester.pumpAndSettle();
    expect(find.text('Hasil pencarian (1)'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();
    expect(find.text('Semua tanaman'), findsOneWidget);
    expect(find.text('Hasil pencarian (1)'), findsNothing);
  });

  for (final width in [320.0, 980.0]) {
    testWidgets('Layout beranda mode gelap aman pada lebar $width', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.binding.setSurfaceSize(Size(width, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
          PlantPedia(accountsEnabled: false, catalog: () async => plants));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
  test(
      'Akun, kategori, tanaman, dan favorit tersimpan terpisah saat dibuka ulang',
      () async {
    final storage = MemoryProfileStorage();
    Future<String> proof(String password, String salt) async =>
        'test:$salt:$password';
    final profiles = Profiles(storage, derive: proof);
    await profiles.open();
    final a = await profiles.authenticate('A@contoh.id', 'ujitanaman',
        register: true);
    await a.addCategory(' Tanaman   kantor ', const ['Herbal']);
    await expectLater(a.addCategory('tanaman kantor', const []),
        throwsA(isA<ProfileException>()));
    final plant = Plant(
        id: 'me-1',
        name: 'Lili',
        scientificName: 'Lilium candidum',
        category: PlantCategory.foliage,
        customCategory: a.categories.single,
        description: 'Catatan',
        traits: const [],
        care: const {},
        taxonomy: const Taxonomy({}),
        source: 'Entri pengguna');
    await a.savePlant(plant);
    await a.toggleFavorite(plant.id);
    final reopened = Profiles(storage, derive: proof);
    await reopened.open();
    await expectLater(
        reopened.authenticate('a@contoh.id', 'salah', register: false),
        throwsA(isA<ProfileException>()));
    final same = await reopened.authenticate('a@contoh.id', 'ujitanaman',
        register: false);
    final b = await reopened.authenticate('b@contoh.id', 'ujitanaman',
        register: true);
    expect(same.plants.single.categoryLabel, 'Tanaman kantor');
    expect(same.favorites, {'me-1'});
    expect(b.plants, isEmpty);
    expect(b.favorites, isEmpty);
    expect(b.ownsLegacyReminders, isFalse);
    expect(same.ownsLegacyReminders, isTrue);
    a.dispose();
    b.dispose();
    same.dispose();
  });

  test(
      'Filter kategori, favorit, dan nama bekerja bersama; urutan dapat dibalik',
      () {
    final fruit =
        plants.where((p) => p.category == PlantCategory.food).toList();
    expect(
        browsePlants(plants,
            label: PlantCategory.food.label,
            favoritesOnly: {fruit.first.id}).map((p) => p.id),
        [fruit.first.id]);
    final ascending = browsePlants(plants).map((p) => p.id).toList();
    final descending = browsePlants(plants, order: PlantSort.nameDesc)
        .map((p) => p.id)
        .toList();
    expect(descending, ascending.reversed.toList());
    expect(browsePlants(plants, query: 'rosmarinus').single.id, 'rosemary');
  });

  test(
      'iNaturalist melewati foto tanpa lisensi dan takson yang tidak persis cocok',
      () async {
    final requests = <Uri>[];
    final repo = InaturalistPhotos(fetch: (uri) async {
      requests.add(uri);
      if (uri.path.contains('taxa'))
        return jsonEncode({
          'results': [
            {
              'id': 7,
              'name': 'Monstera deliciosa',
              'iconic_taxon_name': 'Plantae',
              'default_photo': {'id': 1, 'license_code': null}
            },
          ]
        });
      return jsonEncode({
        'results': [
          {
            'taxon': {'id': 6},
            'photos': [
              {
                'id': 1,
                'license_code': 'cc0',
                'attribution': 'A',
                'url': 'https://static.inaturalist.org/photos/1/square.jpeg'
              }
            ]
          },
          {
            'taxon': {'id': 7},
            'photos': [
              {
                'id': 2,
                'license_code': 'cc-by',
                'attribution': 'B',
                'url': 'https://static.inaturalist.org/photos/2/square.jpeg'
              }
            ]
          },
        ]
      });
    });
    final photo = await repo.forSpecies('Monstera deliciosa');
    expect(photo?.source, 'https://www.inaturalist.org/photos/2');
    expect(photo?.license, 'cc-by');
    await repo.forSpecies('Monstera deliciosa');
    expect(requests, hasLength(2));
  });

  test('Pengingat lama tetap untuk akun pertama, pengingat baru terpisah',
      () async {
    final backend = SessionReminderStore();
    CareReminder item(String id) => CareReminder(
        id: id,
        plantId: 'monstera',
        plantName: 'Monstera',
        task: 'Cek media',
        dueAt: DateTime.now().add(const Duration(hours: 1)));
    await backend.save(item('100'));
    final a =
        ScopedReminderStore(backend, '0011223344556677', includeLegacy: true);
    final b = ScopedReminderStore(backend, '8899aabbccddeeff');
    expect((await a.list()).single.id, '100');
    await a.save(item('101'));
    await b.save(item('101'));
    expect((await a.list()).map((r) => r.id).toSet(),
        {'100', '0011223344556677-101'});
    expect((await b.list()).single.id, '8899aabbccddeeff-101');
    await b.remove('100');
    expect((await a.list()).map((r) => r.id), contains('100'));
  });

  testWidgets(
      'Daftar lewat layar login, simpan favorit, dan lihat daftar tersaring',
      (tester) async {
    final profiles = Profiles(MemoryProfileStorage(),
        derive: (password, salt) async => 'test:$password');
    await tester.pumpWidget(PlantPedia(
        profiles: profiles,
        catalog: () async => plants,
        gbif: GbifRepository(enabled: false),
        reminders: SessionReminderStore()));
    await tester.pumpAndSettle();
    final register = find.text('Belum punya akun? Daftar');
    await tester.ensureVisible(register);
    await tester.tap(register);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'uji@contoh.id');
    await tester.enterText(find.byType(TextField).at(1), 'password-uji');
    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Monstera');
    await tester.pumpAndSettle();
    final monstera = find.widgetWithText(PlantCard, 'Monstera');
    await tester.ensureVisible(monstera);
    await tester.tap(monstera);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Simpan ke favorit'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hapus dari favorit'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Favorit'));
    await tester.tap(find.text('Favorit'));
    await tester.pumpAndSettle();
    expect(monstera, findsOneWidget);
  });
  testWidgets(
      'Kelola koleksi bisa menambah kategori dan memakai kategori tersebut pada tanaman',
      (tester) async {
    final profiles = Profiles(MemoryProfileStorage(),
        derive: (password, salt) async => 'test:$password');
    final seed = await profiles
        .authenticate('koleksi@contoh.id', 'password-uji', register: true);
    seed.dispose();
    await tester.pumpWidget(PlantPedia(
        profiles: profiles,
        catalog: () async => plants,
        gbif: GbifRepository(enabled: false),
        reminders: SessionReminderStore()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'koleksi@contoh.id');
    await tester.enterText(find.byType(TextField).at(1), 'password-uji');
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kelola koleksi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kategori'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tambah kategori'));
    await tester.tap(find.text('Tambah kategori'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Koleksi uji');
    await tester.tap(find.text('Simpan kategori'));
    await tester.pumpAndSettle();
    expect(find.text('Koleksi uji'), findsOneWidget);
    await tester.tap(find.text('Koleksi uji'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tambah tanaman'));
    await tester.tap(find.text('Tambah tanaman'));
    await tester.pumpAndSettle();
    Finder field(String label) => find.widgetWithText(TextFormField, label);
    await tester.enterText(field('Nama tanaman'), 'Lili Uji');
    await tester.enterText(field('Nama ilmiah'), 'Lilium candidum');
    expect(
        tester
            .state<FormFieldState<String>>(
                find.byType(DropdownButtonFormField<String>))
            .value,
        'Koleksi uji');
    await tester.enterText(
        field('Deskripsi'), 'Tanaman uji untuk katalog pribadi.');
    final save = find.text('Simpan tanaman');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Lili Uji'), findsOneWidget);
    final same = await profiles
        .authenticate('koleksi@contoh.id', 'password-uji', register: false);
    expect(same.plants.single.categoryLabel, 'Koleksi uji');
    same.dispose();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 tanaman yang kamu tambahkan'), findsOneWidget);
    final shortcut = find.text('Koleksi pribadi');
    await tester.ensureVisible(shortcut);
    await tester.pumpAndSettle();
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(find.text('Lili Uji'), findsOneWidget);
  });
}
