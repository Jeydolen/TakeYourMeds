import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:take_your_meds/common/event_date_range.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/data/repositories.dart';

/// Active medications, shared app-wide (home, med lists, dropdowns, exports).
///
/// Kept alive because several tabs and pushed routes read it; the underlying
/// drift stream only re-emits when the meds table actually changes.
final StreamProvider<List<Medication>> medsProvider =
    StreamProvider<List<Medication>>((Ref ref) => MedRepository.watchActive());

/// The most recently recorded medication event (home screen).
///
/// Scoped to a single row (`ORDER BY date DESC LIMIT 1`): recording a dose
/// re-runs that cheap query instead of re-joining and re-sorting the whole
/// event history. Kept alive because the home screen is always mounted in
/// the app's tab stack.
final StreamProvider<MedEvent?> lastEventProvider =
    StreamProvider<MedEvent?>((Ref ref) => EventRepository.watchLatest());

/// The most recently recorded event on a favorite medication (home screen),
/// same single-row scoping as [lastEventProvider].
final StreamProvider<MedEvent?> lastFavoriteEventProvider =
    StreamProvider<MedEvent?>((Ref ref) => EventRepository.watchLatest(isFavorite: true));

/// Medication events within an inclusive date window, keyed by the
/// `(start, end)` record — records compare structurally, so they are safe
/// family keys. Each consumer gets its own bounded query (a calendar month
/// grid, a week, a day…): every write only re-reads the visible window, and
/// `autoDispose` releases a window once the consumer moves on or is popped
/// off the stack.
final eventsWindowProvider =
    StreamProvider.autoDispose.family<List<MedEvent>, (DateTime, DateTime)>(
      (Ref ref, (DateTime, DateTime) window) =>
          EventRepository.watchEventsBetween(window.$1, window.$2),
    );

/// Oldest/newest stored event dates, used by the graphs page to populate its
/// year dropdown without loading the full history. `null` while no dated
/// event is stored.
final StreamProvider<EventDateRange?> eventDateRangeProvider =
    StreamProvider<EventDateRange?>((Ref ref) => EventRepository.watchDateRange());

final StreamProvider<List<Reminder>> remindersProvider =
    StreamProvider.autoDispose<List<Reminder>>(
      (Ref ref) => ReminderRepository.watchAll(),
    );

final StreamProvider<List<MoodEvent>> moodsProvider =
    StreamProvider.autoDispose<List<MoodEvent>>(
      (Ref ref) => MoodRepository.watchAll(),
    );
