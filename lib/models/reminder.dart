class CareReminder {
  const CareReminder({
    required this.id,
    required this.plantId,
    required this.plantName,
    required this.task,
    required this.dueAt,
  });

  final String id, plantId, plantName, task;
  final DateTime dueAt;

  factory CareReminder.fromMap(Map<Object?, Object?> map) => CareReminder(
        id: map['id'] as String,
        plantId: map['plantId'] as String,
        plantName: map['plantName'] as String,
        task: map['task'] as String,
        dueAt: DateTime.fromMillisecondsSinceEpoch(map['dueAt'] as int),
      );

  Map<String, Object> toMap() => {
        'id': id,
        'plantId': plantId,
        'plantName': plantName,
        'task': task,
        'dueAt': dueAt.millisecondsSinceEpoch,
      };
}

DateTime combineSchedule(DateTime date, int hour, int minute) =>
    DateTime(date.year, date.month, date.day, hour, minute);
