import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:take_your_meds/data/app_database.dart';
import 'package:take_your_meds/data/repositories.dart';

/// Fills every table with one row so a reset has something to delete.
Future<void> _seed(AppDatabase database) async {
  await database
      .into(database.meds)
      .insert(
        MedCompanion.insert(
          uid: 'uid-1',
          name: 'Ibuprofen',
          dose: 500,
          unit: 'mg',
          orderInt: 0,
        ),
      );
  await database
      .into(database.events)
      .insert(
        EventCompanion.insert(
          date: const Value('2026-12-20T08:00:00.000'),
          quantity: const Value(1),
          medUid: const Value('uid-1'),
        ),
      );
  await database
      .into(database.moods)
      .insert(
        MoodCompanion.insert(
          moodInt: const Value(1),
          mood: const Value('good'),
          date: const Value('2026-12-20T09:00:00.000'),
        ),
      );
  await database
      .into(database.reminders)
      .insert(
        ReminderCompanion.insert(
          enabled: const Value(1),
          time: const Value('2026-12-21T08:00:00.000'),
          medUid: const Value('uid-1'),
        ),
      );
}

Future<int> _rowCounts(AppDatabase database) async {
  final List<MedRow> meds = await database.select(database.meds).get();
  final List<EventRow> events = await database.select(database.events).get();
  final List<MoodRow> moods = await database.select(database.moods).get();
  final List<ReminderRow> reminders = await database
      .select(database.reminders)
      .get();
  return meds.length + events.length + moods.length + reminders.length;
}

void main() {
  test('resetAll empties every table', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await _seed(database);
    expect(await _rowCounts(database), 4);

    await DatabaseRepository.resetAll(database);

    expect(await _rowCounts(database), 0);
  });

  test('resetAll is a no-op on an empty database', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await DatabaseRepository.resetAll(database);

    expect(await _rowCounts(database), 0);
  });

  test('the database stays writable after a reset', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await _seed(database);
    await DatabaseRepository.resetAll(database);

    // Schema untouched: new rows insert normally.
    await database
        .into(database.meds)
        .insert(
          MedCompanion.insert(
            uid: 'uid-2',
            name: 'Aspirin',
            dose: 100,
            unit: 'mg',
            orderInt: 0,
          ),
        );

    expect(await database.select(database.meds).get(), hasLength(1));
  });
}
