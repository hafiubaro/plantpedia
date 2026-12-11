enum PlantCategory {
  foliage(
    'Hias daun',
    'Bentuk dan pola daun',
    0xFFD8EEDC,
    0xFF1B5E3A,
    0xFF1E3A2B,
    0xFF9ADBB1,
  ),
  flower(
    'Hias bunga',
    'Bunga dan warna',
    0xFFFBDDD6,
    0xFF9C3F33,
    0xFF45252A,
    0xFFF2A99B,
  ),
  food(
    'Pangan',
    'Tanaman kebun',
    0xFFF7E8B8,
    0xFF6B5210,
    0xFF3F3719,
    0xFFE8CB72,
  ),
  succulent(
    'Sukulen',
    'Penyimpan air',
    0xFFD5EBE6,
    0xFF1F5F57,
    0xFF1B3A38,
    0xFF8ED8CC,
  ),
  herb('Herbal', 'Tanaman aromatik', 0xFFE9E4FA, 0xFF504179, 0xFF352B50,
      0xFFD2BFF5);

  const PlantCategory(
    this.label,
    this.caption,
    this.tint,
    this.ink,
    this.darkTint,
    this.darkInk,
  );
  final String label, caption;
  final int tint, ink, darkTint, darkInk;
}

class Plant {
  const Plant({
    required this.id,
    required this.name,
    required this.scientificName,
    required this.category,
    required this.description,
    required this.traits,
    required this.care,
    required this.taxonomy,
    required this.source,
    this.customCategory,
    this.photo,
  });

  final String id, name, scientificName, description, source;
  final PlantCategory category;
  final List<String> traits;
  final Map<String, String> care;
  final Taxonomy taxonomy;
  final String? customCategory;
  final PlantPhoto? photo;
  String get categoryLabel => customCategory ?? category.label;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'scientificName': scientificName,
        'category': category.name,
        'description': description,
        'traits': traits,
        'care': care,
        'taxonomy': taxonomy.fields,
        'source': source,
        if (customCategory != null) 'customCategory': customCategory,
        if (photo != null) 'photo': photo!.toJson(),
      };

  factory Plant.fromJson(Map<String, dynamic> value) => Plant(
        id: value['id'] as String,
        name: value['name'] as String,
        scientificName: value['scientificName'] as String,
        category: PlantCategory.values.byName(value['category'] as String),
        description: value['description'] as String,
        traits: List.unmodifiable((value['traits'] as List).cast<String>()),
        care: Map.unmodifiable((value['care'] as Map).cast<String, String>()),
        taxonomy: Taxonomy.fromLocal(
          (value['taxonomy'] as Map).cast<String, dynamic>(),
        ),
        source: value['source'] as String,
        customCategory: value['customCategory'] as String?,
        photo: value['photo'] is Map<String, dynamic>
            ? PlantPhoto.fromJson(value['photo'] as Map<String, dynamic>)
            : null,
      );
}

class PlantPhoto {
  const PlantPhoto(
      {required this.url,
      required this.credit,
      required this.license,
      required this.source,
      this.asset});
  final String url, credit, license, source;
  final String? asset;

  factory PlantPhoto.fromJson(Map<String, dynamic> row) => PlantPhoto(
        url: row['url'] as String,
        credit: row['credit'] as String,
        license: row['license'] as String,
        source: row['source'] as String,
        asset: row['asset'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'url': url,
        'credit': credit,
        'license': license,
        'source': source,
        if (asset != null) 'asset': asset,
      };

  String get licenseLabel => license.toUpperCase();
  String get licenseInfo => license == 'cc0'
      ? 'https://creativecommons.org/publicdomain/zero/1.0/'
      : 'https://creativecommons.org/licenses/${license.replaceFirst('cc-', '')}/4.0/';
}

enum PlantSort {
  nameAsc('Nama A–Z'),
  nameDesc('Nama Z–A'),
  scientific('Nama ilmiah A–Z'),
  newest('Terbaru ditambahkan');

  const PlantSort(this.label);
  final String label;
}

List<Plant> browsePlants(List<Plant> plants,
    {String query = '',
    String? label,
    Set<String>? favoritesOnly,
    PlantSort order = PlantSort.nameAsc}) {
  final result = filterPlants(plants, query)
      .where((p) =>
          (label == null || p.categoryLabel == label) &&
          (favoritesOnly == null || favoritesOnly.contains(p.id)))
      .toList();
  if (order == PlantSort.newest) return result.reversed.toList();
  int compare(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());
  result.sort((a, b) {
    final byName = switch (order) {
      PlantSort.nameDesc => compare(b.name, a.name),
      PlantSort.scientific => compare(a.scientificName, b.scientificName),
      _ => compare(a.name, b.name),
    };
    return byName == 0 ? a.id.compareTo(b.id) : byName;
  });
  return result;
}

class Taxonomy {
  const Taxonomy(this.fields, {this.key, this.scientificName, this.status});

  final Map<String, String> fields;
  final int? key;
  final String? scientificName, status;

  static const labels = {
    'kingdom': 'Kingdom',
    'phylum': 'Filum',
    'class': 'Kelas',
    'order': 'Ordo',
    'family': 'Famili',
    'genus': 'Genus',
  };

  factory Taxonomy.fromLocal(Map<String, dynamic> json) =>
      Taxonomy(_fields(json));

  factory Taxonomy.fromGbif(Map<String, dynamic> json) {
    final id = json['usageKey'] ?? json['key'];
    final name = json['scientificName'];
    final kingdom = json['kingdom'];
    final rank = json['rank'];
    if (id is! int ||
        id <= 0 ||
        name is! String ||
        name.trim().isEmpty ||
        kingdom != 'Plantae' ||
        rank != 'SPECIES') {
      throw const FormatException('Hasil klasifikasi spesies tidak sesuai.');
    }
    return Taxonomy(
      _fields(json),
      key: id,
      scientificName: name,
      status: (json['status'] ?? json['taxonomicStatus']) as String?,
    );
  }

  static Map<String, String> _fields(Map<String, dynamic> json) =>
      Map.unmodifiable({
        for (final key in labels.keys)
          if (json[key] is String && (json[key] as String).trim().isNotEmpty)
            key: json[key] as String,
      });
}

List<Plant> filterPlants(
  List<Plant> plants,
  String query, {
  PlantCategory? category,
}) {
  final terms = query.trim().toLowerCase().split(RegExp(r'\s+'));
  return plants.where((plant) {
    if (category != null && plant.category != category) return false;
    final text =
        '${plant.name} ${plant.scientificName} ${plant.categoryLabel} ${plant.taxonomy.fields['family'] ?? ''}'
            .toLowerCase();
    return terms.every(text.contains);
  }).toList(growable: false);
}
