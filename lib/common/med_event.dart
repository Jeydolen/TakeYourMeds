import 'package:intl/intl.dart';

import 'package:take_your_meds/common/event.dart';
import 'package:take_your_meds/common/medication.dart';

class MedEvent extends Event {
  static final List<String> keys = [
    "quantity",
    "time",
    "date",
    "iso8601_date",
    "reason"
  ];
  static final List header = [...Medication.keys, ...MedEvent.keys];

  /// Row primary key, `null` until inserted. Updates and deletes in the
  /// repository target this instead of matching on (date, med_uid) pairs.
  final int? id;

  final int quantity;
  final DateTime _time;
  final String? reason;
  Medication medication;

  DateTime get datetime => _time;
  String get time => DateFormat.Hm().format(_time);
  String get uid => medication.uid;

  MedEvent(
    this.medication,
    this.quantity,
    this._time,
    this.reason, {
    this.id,
  }) {
    // Explicit check instead of an assert: asserts are stripped in release
    // builds, and in debug they would throw an AssertionError instead of
    // the same ArgumentError in every build mode.
    if (quantity < 0) {
      throw ArgumentError.value(
          quantity, 'quantity', 'An event quantity can never be negative.');
    }
  }

  @override
  Map<String, dynamic> toJson() {
    Map<String, dynamic> medicationObj = medication.toJson();
    medicationObj["time"] = time;
    medicationObj["date"] = DateFormat.yMd().format(_time);
    medicationObj["iso8601_date"] = _time.toIso8601String();
    medicationObj["quantity"] = quantity;
    medicationObj["reason"] = reason;
    return medicationObj;
  }

  MedEvent copyWithMedication(Medication med) {
    return MedEvent(med, quantity, _time, reason, id: id);
  }
}