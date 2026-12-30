import 'package:flutter/services.dart';

import 'package:easy_localization/easy_localization.dart';

import 'enums/unit.dart';

/// Formats a dose or a computed amount without trailing `.0` or floating-point
/// noise (for example `2.0` -> `2`, `0.1 * 3` -> `0.3`, `2.5` -> `2.5`).
String formatDose(num value) {
  final double asDouble = value.toDouble();
  if (!asDouble.isFinite) {
    return asDouble.toString();
  }
  if (asDouble == asDouble.truncateToDouble()) {
    return asDouble.toInt().toString();
  }
  return asDouble
      .toStringAsFixed(10)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

enum Field {
  name(string: "name", inputType: TextInputType.text),
  dose(
    string: "dose",
    inputType: TextInputType.numberWithOptions(decimal: true),
  ),
  unit(string: "unit", inputType: TextInputType.text),
  notes(string: "notes", inputType: TextInputType.text);

  const Field({required this.string, required this.inputType});
  final TextInputType inputType;
  final String string;

  @override
  String toString() => string.tr();
}

/// A medication as prescribed to the user.
///
/// Domain object validated at construction time: it replaces the untyped
/// `Map<String, dynamic>` rows that used to be passed around by hand and then
/// inserted directly into SQLite (see `lib/data/repositories.dart`). The
/// persistence-only fields ([id], [color], [favorite], [active], [orderInt])
/// are null/default before the first insert.
class Medication {
  static final List<String> keys = Field.values.map((e) => e.string).toList();

  /// Parses user input for a dose, accepting both `.` and `,` as decimal
  /// separator. Returns `null` when [input] is not a valid non-negative number.
  static double? parseDose(String? input) {
    final String text = (input ?? '').trim().replaceAll(',', '.');
    if (text.isEmpty) {
      return null;
    }
    final double? value = double.tryParse(text);
    if (value == null || !value.isFinite || value < 0) {
      return null;
    }
    return value;
  }

  final String name;
  final double dose;
  final Unit unit;
  final String notes;
  final String uid;

  /// Row primary key, `null` until inserted. All updates/deletes in the
  /// repository target this instead of matching on (name, dose) pairs.
  final int? id;

  /// ARGB32 color chosen by the user, `null` when no custom color is set.
  /// Previous releases stored `-1` for "unset"; rows are normalized here.
  final int? color;

  final bool favorite;

  /// Soft-delete flag: [active] = false keeps event history but hides the med
  /// from lists and reminders.
  final bool active;

  /// Position in the med list (maintained by reordering).
  final int orderInt;

  Medication(
    this.name,
    this.dose,
    this.unit,
    this.notes,
    this.uid, {
    this.id,
    this.color,
    this.favorite = false,
    this.active = true,
    this.orderInt = 0,
  }) {
    // Explicit checks instead of asserts: asserts are stripped in release
    // builds, and in debug they would throw an AssertionError instead of
    // the same ArgumentError in every build mode.
    if (name.isEmpty) {
      throw ArgumentError.value(
        name,
        'name',
        'A medication name can not be empty.',
      );
    }
    if (!dose.isFinite || dose < 0) {
      throw ArgumentError.value(dose, 'dose', 'A dose can not be negative.');
    }
    if (orderInt < 0) {
      throw ArgumentError.value(
        orderInt,
        'orderInt',
        'The list position can not be negative.',
      );
    }
  }

  String get formattedDose => formatDose(dose);

  Medication copyWith({
    int? id,
    String? name,
    double? dose,
    Unit? unit,
    String? notes,
    String? uid,
    int? color,
    bool? favorite,
    bool? active,
    int? orderInt,
  }) {
    return Medication(
      name ?? this.name,
      dose ?? this.dose,
      unit ?? this.unit,
      notes ?? this.notes,
      uid ?? this.uid,
      id: id ?? this.id,
      color: color ?? this.color,
      favorite: favorite ?? this.favorite,
      active: active ?? this.active,
      orderInt: orderInt ?? this.orderInt,
    );
  }

  /// Serialization used by JSON/CSV exports. [unit] is exported as its label
  /// (as previous releases did), and `color`/`favorite`/`active`/`order_int`
  /// are emitted in the exact shape the old raw-row exports produced.
  Map<String, dynamic> toJson() {
    return {
      "name": name,
      "dose": dose == dose.truncateToDouble() ? dose.toInt() : dose,
      "unit": unit.string,
      "notes": notes,
      "uid": uid,
      if (id != null) "id": id,
      if (color != null) "color": color,
      "favorite": favorite ? 1 : 0,
      "active": active ? 1 : 0,
      "order_int": orderInt,
    };
  }

  @override
  String toString() => "$name $formattedDose ${unit.string}";
}
