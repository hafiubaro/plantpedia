import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/reminder.dart';

abstract interface class ReminderStore {
  bool get supportsNotifications;
  Future<List<CareReminder>> list();
  Future<void> save(CareReminder reminder);
  Future<void> remove(String id);
  Future<bool> notificationsAllowed();
  Future<bool> enableNotifications();
  Future<bool> sendTestNotification();
}

class SessionReminderStore implements ReminderStore {
  final Map<String, CareReminder> _items = {};

  @override
  bool get supportsNotifications => false;
  @override
  Future<List<CareReminder>> list() async => _items.values.toList();
  @override
  Future<void> save(CareReminder reminder) async {
    _items[reminder.id] = reminder;
  }

  @override
  Future<void> remove(String id) async {
    _items.remove(id);
  }

  @override
  Future<bool> notificationsAllowed() async => false;
  @override
  Future<bool> enableNotifications() async => false;
  @override
  Future<bool> sendTestNotification() async => false;
}

class AndroidReminderStore implements ReminderStore {
  static const _channel = MethodChannel('plantpedia/reminders');

  static ReminderStore platformDefault() =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? AndroidReminderStore()
          : SessionReminderStore();

  @override
  bool get supportsNotifications => true;

  @override
  Future<List<CareReminder>> list() async {
    final rows = await _channel.invokeListMethod<Object?>('list') ?? const [];
    return rows
        .map((row) => CareReminder.fromMap(row as Map<Object?, Object?>))
        .toList();
  }

  @override
  Future<void> save(CareReminder reminder) =>
      _channel.invokeMethod<void>('save', reminder.toMap());
  @override
  Future<void> remove(String id) =>
      _channel.invokeMethod<void>('remove', {'id': id});
  @override
  Future<bool> notificationsAllowed() async =>
      await _channel.invokeMethod<bool>('allowed') ?? false;
  @override
  Future<bool> enableNotifications() async =>
      await _channel.invokeMethod<bool>('enable') ?? false;
  @override
  Future<bool> sendTestNotification() async =>
      await _channel.invokeMethod<bool>('test') ?? false;
}

class ScopedReminderStore implements ReminderStore {
  ScopedReminderStore(this._store, String scope, {this.includeLegacy = false})
      : _prefix = '$scope-';

  final ReminderStore _store;
  final String _prefix;
  final bool includeLegacy;
  final _legacyIds = <String>{};

  bool _owns(String id) => id.startsWith(_prefix) || _legacyIds.contains(id);

  @override
  bool get supportsNotifications => _store.supportsNotifications;

  @override
  Future<List<CareReminder>> list() async {
    final rows = await _store.list();
    _legacyIds.clear();
    if (includeLegacy) {
      _legacyIds.addAll(rows
          .where((r) => RegExp(r'^[0-9]{1,20}$').hasMatch(r.id))
          .map((r) => r.id));
    }
    return rows.where((r) => _owns(r.id)).toList();
  }

  @override
  Future<void> save(CareReminder r) {
    final id = _owns(r.id) ? r.id : '$_prefix${r.id}';
    return _store.save(CareReminder(
      id: id,
      plantId: r.plantId,
      plantName: r.plantName,
      task: r.task,
      dueAt: r.dueAt,
    ));
  }

  @override
  Future<void> remove(String id) async {
    if (_owns(id)) await _store.remove(id);
  }

  @override
  Future<bool> notificationsAllowed() => _store.notificationsAllowed();
  @override
  Future<bool> enableNotifications() => _store.enableNotifications();
  @override
  Future<bool> sendTestNotification() => _store.sendTestNotification();
}
