import 'dart:convert';

import '../models/plant.dart';
import 'transport_stub.dart' if (dart.library.io) 'transport_io.dart'
    as transport;

typedef FetchText = Future<String> Function(Uri uri);

enum TaxonomySource { online, cached, local }

class TaxonomyResult {
  const TaxonomyResult(this.taxonomy, this.source);
  final Taxonomy taxonomy;
  final TaxonomySource source;
}

class GbifRepository {
  GbifRepository({FetchText? fetch, this.enabled = true})
      : _fetch = fetch ?? transport.fetchText;

  final FetchText _fetch;
  final bool enabled;
  final Map<String, Taxonomy> _session = {};

  Future<TaxonomyResult> classify(Plant plant, {bool refresh = false}) async {
    final saved = _session[plant.id];
    if (!enabled) return TaxonomyResult(plant.taxonomy, TaxonomySource.local);
    if (saved != null && !refresh)
      return TaxonomyResult(saved, TaxonomySource.cached);
    final uri = Uri.https('api.gbif.org', '/v1/species/match', {
      'name': plant.scientificName,
      'kingdom': 'Plantae',
      'strict': 'true',
    });
    try {
      final value = jsonDecode(await _fetch(uri));
      if (value is! Map<String, dynamic> || value['matchType'] != 'EXACT') {
        throw const FormatException('GBIF tidak memiliki kecocokan persis.');
      }
      final result = Taxonomy.fromGbif(value);
      _session[plant.id] = result;
      return TaxonomyResult(result, TaxonomySource.online);
    } on Exception {
      return _fallback(plant, saved);
    } on UnsupportedError {
      return _fallback(plant, saved);
    } on TypeError {
      return _fallback(plant, saved);
    }
  }

  TaxonomyResult _fallback(Plant plant, Taxonomy? saved) => saved == null
      ? TaxonomyResult(plant.taxonomy, TaxonomySource.local)
      : TaxonomyResult(saved, TaxonomySource.cached);

  Future<List<Taxonomy>> discover(String query) async {
    if (!enabled) throw UnsupportedError('Pencarian online tidak tersedia.');
    final text = query.trim();
    if (text.length < 2) return const [];
    final uri = Uri.https('api.gbif.org', '/v1/species/suggest', {
      'q': text,
      'rank': 'SPECIES',
      'higherTaxonKey': '6',
      'limit': '12',
    });
    final payload = jsonDecode(await _fetch(uri));
    if (payload is! List)
      throw const FormatException('Daftar GBIF tidak valid.');
    final results = <int, Taxonomy>{};
    for (final row in payload) {
      if (row is! Map<String, dynamic>) continue;
      try {
        final taxon = Taxonomy.fromGbif(row);
        results[taxon.key!] = taxon;
      } on FormatException {
        // Ignore records outside Plantae or missing species fields.
      } on TypeError {
        // Ignore a row with an invalid field type.
      }
    }
    return results.values.toList(growable: false);
  }
}
