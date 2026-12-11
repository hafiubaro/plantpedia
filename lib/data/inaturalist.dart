import 'dart:convert';

import '../models/plant.dart';
import 'transport_stub.dart'
    if (dart.library.io) 'transport_io.dart'
    if (dart.library.js_interop) 'transport_web.dart' as transport;

typedef PhotoFetch = Future<String> Function(Uri uri);

class InaturalistPhotos {
  InaturalistPhotos({PhotoFetch? fetch})
      : _fetch = fetch ?? transport.fetchText;
  final PhotoFetch _fetch;
  final _cache = <String, PlantPhoto>{};

  static final _allowed = {'cc0', 'cc-by', 'cc-by-sa'};
  static String normalize(String s) => s
      .toLowerCase()
      .replaceAll('×', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  Future<List<dynamic>> _read(String path, Map<String, String> params) async {
    final decoded = jsonDecode(
        await _fetch(Uri.https('api.inaturalist.org', path, params)));
    if (decoded is Map && decoded['results'] is List)
      return decoded['results'] as List;
    throw const FormatException('Respons iNaturalist tidak valid.');
  }

  Future<PlantPhoto?> forSpecies(String scientificName) async {
    final key = normalize(scientificName);
    if (key.length < 3 || key.length > 120) return null;
    if (_cache.containsKey(key)) return _cache[key];
    final taxa = await _read('/v1/taxa/autocomplete', {
      'q': key,
      'taxon_id': '47126',
      'per_page': '12',
    });
    for (final item in taxa.whereType<Map>()) {
      final name = item['name'];
      final id = item['id'];
      if (name is! String ||
          normalize(name) != key ||
          id is! int ||
          item['iconic_taxon_name'] != 'Plantae') continue;
      final result = _photo(item['default_photo']);
      if (result != null) return _cache[key] = result;
      final observations = await _read('/v1/observations', {
        'taxon_id': '$id',
        'photo_license': 'cc0,cc-by,cc-by-sa',
        'photos': 'true',
        'per_page': '16',
      });
      for (final observation in observations.whereType<Map>()) {
        final taxon = observation['taxon'];
        final photos = observation['photos'];
        if (taxon is! Map || taxon['id'] != id || photos is! List) continue;
        for (final row in photos) {
          final photo = _photo(row);
          if (photo != null) return _cache[key] = photo;
        }
      }
    }
    return null;
  }

  PlantPhoto? _photo(Object? row) {
    if (row is! Map) return null;
    final id = row['id'];
    final license = row['license_code'];
    final credit = row['attribution'];
    final raw = row['medium_url'] ?? row['url'];
    if (id is! int ||
        license is! String ||
        !_allowed.contains(license) ||
        credit is! String ||
        credit.trim().isEmpty ||
        raw is! String) return null;
    final url = Uri.tryParse(raw.replaceFirst('/square.', '/medium.'));
    if (url == null ||
        url.scheme != 'https' ||
        !const {
          'static.inaturalist.org',
          'inaturalist-open-data.s3.amazonaws.com',
        }.contains(url.host)) return null;
    return PlantPhoto(
      url: url.toString(),
      credit: credit,
      license: license,
      source: 'https://www.inaturalist.org/photos/$id',
    );
  }
}
