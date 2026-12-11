import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/plant.dart';
import 'profile_storage_stub.dart'
    if (dart.library.js_interop) 'profile_storage_web.dart' as web;

abstract interface class ProfileStorage {
  Future<String?> read();
  Future<void> write(String value);
}

class MemoryProfileStorage implements ProfileStorage {
  String? _value;
  @override
  Future<String?> read() async => _value;
  @override
  Future<void> write(String value) async {
    _value = value;
  }
}

class DeviceProfileStorage implements ProfileStorage {
  static const _android = MethodChannel('plantpedia/profiles');
  final _memory = MemoryProfileStorage();

  @override
  Future<String?> read() async {
    if (kIsWeb) return web.readBrowserProfile();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _android.invokeMethod<String>('read');
    }
    return _memory.read();
  }

  @override
  Future<void> write(String value) async {
    if (kIsWeb) {
      web.writeBrowserProfile(value);
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _android.invokeMethod<void>('write', value);
      return;
    }
    await _memory.write(value);
  }
}

class ProfileException implements Exception {
  const ProfileException(this.message);
  final String message;
}

typedef PasswordDeriver = Future<String> Function(String password, String salt);

Future<String> derivePassword(String password, String salt) =>
    compute(_derive, (password, salt));

String _derive((String, String) request) {
  final hmac = Hmac(sha256, utf8.encode(request.$1));
  final input = [...base64Decode(request.$2), 0, 0, 0, 1];
  var u = hmac.convert(input).bytes;
  final result = Uint8List.fromList(u);
  for (var i = 1; i < 600000; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= u[j];
    }
  }
  return base64Encode(result);
}

bool _sameHash(String left, String right) {
  if (left.length != right.length) return false;
  var diff = 0;
  for (var i = 0; i < left.length; i++) {
    diff |= left.codeUnitAt(i) ^ right.codeUnitAt(i);
  }
  return diff == 0;
}

class Profiles {
  Profiles(this.storage, {this.derive = derivePassword});
  final ProfileStorage storage;
  final PasswordDeriver derive;
  final Map<String, Map<String, dynamic>> _records = {};
  Future<void> _pending = Future.value();

  Future<void> open() async {
    final raw = await storage.read();
    if (raw == null) return;
    final saved = jsonDecode(raw);
    if (saved is! Map<String, dynamic>)
      throw const FormatException('Profil tidak valid');
    final parsed = saved.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value as Map)));
    _records
      ..clear()
      ..addAll(parsed);
  }

  Future<Profile> authenticate(String email, String password,
      {required bool register}) async {
    if (password.length > 128)
      throw const ProfileException('Kata sandi maksimal 128 karakter.');
    final key = email.trim().toLowerCase();
    final previous = _records[key];
    if (!register) {
      if (previous == null ||
          !_sameHash(
            await derive(password, previous['salt'] as String),
            previous['hash'] as String,
          )) throw const ProfileException('Email atau kata sandi salah.');
      return Profile._(key, this, previous);
    }
    if (_records.containsKey(key))
      throw const ProfileException(
          'Email ini sudah terdaftar di perangkat ini.');
    if (password.length < 8)
      throw const ProfileException('Kata sandi minimal 8 karakter.');
    if (key.length > 120 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(key)) {
      throw const ProfileException('Masukkan alamat email yang valid.');
    }
    final rng = Random.secure();
    final salt = base64Encode(List<int>.generate(16, (_) => rng.nextInt(256)));
    final entry = <String, dynamic>{
      'salt': salt,
      'hash': await derive(password, salt)
    };
    await _write(key, entry, create: true);
    return Profile._(key, this, entry);
  }

  Future<void> _write(String key, Map<String, dynamic> entry,
      {bool create = false}) {
    final next = _pending.then((_) async {
      if (create && _records.containsKey(key))
        throw const ProfileException('Email ini sudah terdaftar.');
      final records = {..._records, key: entry};
      await storage.write(jsonEncode(records));
      _records[key] = entry;
    });
    _pending = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}

class Profile extends ChangeNotifier {
  Profile._(this.email, this._owner, this._data);
  final String email;
  String get reminderScope =>
      sha256.convert(utf8.encode(email)).toString().substring(0, 16);
  bool get ownsLegacyReminders => _owner._records.keys.first == email;
  final Profiles _owner;
  Map<String, dynamic> _data;
  bool _saving = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  List<String> get categories =>
      List<String>.from(_data['categories'] as List? ?? []);
  List<Plant> get plants => (_data['plants'] as List? ?? [])
      .map(
        (row) => Plant.fromJson(Map<String, dynamic>.from(row as Map)),
      )
      .toList();
  Set<String> get favorites =>
      Set<String>.from(_data['favorites'] as List? ?? []);

  Future<void> _change(Map<String, dynamic> fields) async {
    if (_saving)
      throw const ProfileException('Perubahan sebelumnya masih disimpan.');
    _saving = true;
    try {
      final next = {..._data, ...fields};
      await _owner._write(email, next);
      _data = next;
      if (!_disposed) notifyListeners();
    } finally {
      _saving = false;
    }
  }

  Future<String> addCategory(String name, Iterable<String> existing) async {
    final value = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (value.length < 2 || value.length > 32)
      throw const ProfileException('Nama kategori harus 2–32 karakter.');
    if ([...existing, ...categories]
        .any((s) => s.toLowerCase() == value.toLowerCase())) {
      throw const ProfileException('Nama kategori sudah ada.');
    }
    await _change({
      'categories': [...categories, value]
    });
    return value;
  }

  Future<void> savePlant(Plant plant) async {
    final items = {
      for (final value in plants) value.id: value,
      plant.id: plant
    };
    await _change({'plants': items.values.map((p) => p.toJson()).toList()});
  }

  Future<void> toggleFavorite(String id) async {
    final next = favorites;
    if (!next.remove(id)) next.add(id);
    await _change({'favorites': next.toList()});
  }
}
