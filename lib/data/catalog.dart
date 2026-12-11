import 'dart:convert';

import '../models/plant.dart';

List<Plant> decodePlants(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! List)
    throw const FormatException('Katalog harus berupa daftar.');
  final plants = decoded
      .map((entry) => Plant.fromJson(entry as Map<String, dynamic>))
      .toList();
  if (plants.isEmpty ||
      plants.map((p) => p.id).toSet().length != plants.length) {
    throw const FormatException('Katalog kosong atau ID ganda.');
  }
  return List.unmodifiable(plants);
}
