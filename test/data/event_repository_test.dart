// Boundary coverage for the windowed event queries introduced with the
// per-consumer event providers (see lib/data/providers.dart): the inclusive
// ISO-8601 window of watchEventsBetween, the single-row watchLatest and the
// SQL MIN/MAX of watchDateRange. Uses the same real-database harness as
// last_med_taken_test.dart: path_provider is mocked to a temp directory and
// the global appDatabase is reset between tests.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart'
    show MethodCall, MethodChannel;
import 'package:flutter_test/flutter_test.dart';

import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/event_date_range.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/app_database.dart';
import 'package:take_your_meds/data/repositories.dart';

final Directory _tempDir = Directory.systemTemp.createTempSync(
  'tam_event_repo',
);

void _mockPathProvider() {
  const MethodChannel pathChannel = MethodChannel(
    'plugins.flutter.io/path_provider',
  );
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(pathChannel, (MethodCall call) async {
        if (call.method == 'getApplicationDocumentsDirectory') {
          return _tempDir.path;
        }
        return null;
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    _mockPathProvider();
    await initAppDatabase();
    expect(isDatabaseAvailable, isTrue);
    await DatabaseRepository.resetAll(appDatabase);
  });

  test('watchEventsBetween includes both bounds and drops orphan events', () async {
    final Medication med = await MedRepository.insert(
      Medication('Med A', 500, Unit.mg, '/', 'uid-a', orderInt: 0),
    );

    final DateTime from = DateTime(2026, 12, 19, 8);
    final DateTime to = DateTime(2026, 12, 20); // midnight, next day

    // Exactly at the lower bound.
    await EventRepository.insert(MedEvent(med, 1, from, 'start'));
    // Middle of the window.
    await EventRepository.insert(
      MedEvent(med, 2, DateTime(2026, 12, 19, 12, 30), 'middle'),
    );
    // Exactly at the upper bound (inclusive, like the legacy BETWEEN).
    await EventRepository.insert(MedEvent(med, 3, to, 'end'));
    // One millisecond past the upper bound.
    await EventRepository.insert(
      MedEvent(med, 4, to.add(const Duration(milliseconds: 1)), 'after'),
    );
    // Before the window.
    await EventRepository.insert(
      MedEvent(med, 5, from.subtract(const Duration(minutes: 1)), 'before'),
    );
    // Event referencing a medication that does not exist: the INNER JOIN
    // drops it, mirroring the legacy behaviour.
    await appDatabase
        .into(appDatabase.events)
        .insert(
          EventCompanion.insert(
            date: const Value('2026-12-19T10:00:00.000'),
            quantity: const Value(9),
            medUid: const Value('ghost-uid'),
          ),
        );

    final List<MedEvent> events = await EventRepository.watchEventsBetween(
      from,
      to,
    ).first;

    expect(
      events.map((MedEvent event) => event.reason).toList(),
      <String>['start', 'middle', 'end'], // SQL ordering, bounds included
    );
  });

  test('watchEventsBetween re-emits when an event lands in the window', () async {
    final Medication med = await MedRepository.insert(
      Medication('Med A', 500, Unit.mg, '/', 'uid-a', orderInt: 0),
    );

    final DateTime from = DateTime(2026, 12, 19);
    final DateTime to = DateTime(2026, 12, 20);

    final Completer<List<MedEvent>> firstEmitted =
        Completer<List<MedEvent>>();
    final Completer<List<MedEvent>> secondEmitted =
        Completer<List<MedEvent>>();
    final StreamSubscription<List<MedEvent>> subscription =
        EventRepository.watchEventsBetween(from, to).listen(
          (List<MedEvent> events) {
            if (!firstEmitted.isCompleted) {
              firstEmitted.complete(events);
            } else if (!secondEmitted.isCompleted) {
              secondEmitted.complete(events);
            }
          },
        );

    // Wait for the initial (empty) emission before writing, so the write is
    // guaranteed to arrive while the subscription is live.
    final List<MedEvent> initial = await firstEmitted.future.timeout(
      const Duration(seconds: 5),
    );
    expect(initial, isEmpty);

    await EventRepository.insert(
      MedEvent(med, 1, DateTime(2026, 12, 19, 8), '/'),
    );

    final List<MedEvent> updated = await secondEmitted.future.timeout(
      const Duration(seconds: 5),
    );
    expect(updated, hasLength(1));
    expect(updated.single.quantity, 1);

    await subscription.cancel();
  });

  test('watchLatest returns the top row, favorite variant respected', () async {
    final Medication normal = await MedRepository.insert(
      Medication('Med A', 500, Unit.mg, '/', 'uid-a', orderInt: 0),
    );
    final Medication favorite = await MedRepository.insert(
      Medication(
        'Med B',
        250,
        Unit.mg,
        '/',
        'uid-b',
        favorite: true,
        orderInt: 1,
      ),
    );

    expect(await EventRepository.watchLatest().first, isNull);

    // The normal med wins the overall ordering (later), the favorite med
    // wins the favorite-restricted one.
    await EventRepository.insert(
      MedEvent(normal, 1, DateTime(2026, 12, 19, 9), '/'),
    );
    await EventRepository.insert(
      MedEvent(favorite, 2, DateTime(2026, 12, 19, 8), '/'),
    );

    final MedEvent? latest = await EventRepository.watchLatest().first;
    expect(latest!.medication.uid, 'uid-a');

    final MedEvent? latestFavorite = await EventRepository
        .watchLatest(isFavorite: true)
        .first;
    expect(latestFavorite!.medication.uid, 'uid-b');
    expect(latestFavorite.quantity, 2);
  });

  test('watchDateRange emits null on an empty table and min/max otherwise', () async {
    expect(await EventRepository.watchDateRange().first, isNull);

    final Medication med = await MedRepository.insert(
      Medication('Med A', 500, Unit.mg, '/', 'uid-a', orderInt: 0),
    );
    await EventRepository.insert(
      MedEvent(med, 1, DateTime(2026, 1, 5, 8), '/'),
    );
    await EventRepository.insert(
      MedEvent(med, 1, DateTime(2026, 12, 19, 9), '/'),
    );

    final EventDateRange? range = await EventRepository.watchDateRange().first;
    expect(range!.oldest, DateTime(2026, 1, 5, 8));
    expect(range.newest, DateTime(2026, 12, 19, 9));
  });
}