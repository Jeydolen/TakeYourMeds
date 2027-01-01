import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Every medication event joined with its medication, shared app-wide
/// (summary, home, graphs, expanded summary).
final StreamProvider<List<MedEvent>> eventsProvider =
    StreamProvider<List<MedEvent>>(
      (Ref ref) => EventRepository.watchAllWithMedication(),
    );

/// Reminders list, page-scoped: closed when the reminders page leaves the tree.
final StreamProvider<List<Reminder>> remindersProvider =
    StreamProvider.autoDispose<List<Reminder>>(
      (Ref ref) => ReminderRepository.watchAll(),
    );

/// Mood logs, page-scoped: closed when the summary pages leave the tree.
final StreamProvider<List<MoodEvent>> moodsProvider =
    StreamProvider.autoDispose<List<MoodEvent>>(
      (Ref ref) => MoodRepository.watchAll(),
    );
