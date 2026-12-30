import 'med_event.dart';
import 'medication.dart';

abstract class Event {
  // Headers for csv export
  static final List<String> headers = [...Medication.keys, ...MedEvent.keys];

  /// CSV column order used when serializing this event to a row.
  /// Defaults to the medication/event headers; subclasses with their own
  /// column set override this (e.g. MoodEvent).
  List<String> get csvHeaders => headers;

  Map<String, dynamic> toJson() {
    return {};
  }

  /// Escapes one CSV field per RFC 4180: values containing the delimiter,
  /// double quotes or line breaks are wrapped in double quotes with
  /// internal quotes doubled. `null` becomes an empty field.
  static String escapeCsvField(Object? value) {
    if (value == null) {
      return "";
    }

    final text = value.toString();
    final needsQuotes =
        text.contains('"') ||
        text.contains(',') ||
        text.contains('\n') ||
        text.contains('\r');

    return needsQuotes ? '"${text.replaceAll('"', '""')}"' : text;
  }

  /// Serializes this event as a single CSV line (trailing newline included),
  /// with columns taken from [csvHeaders]. Shared by all subclasses to keep
  /// escaping and column mapping consistent.
  String toCSV() {
    final Map<String, dynamic> json = toJson();
    final List<String> fields = [
      for (final String header in csvHeaders) escapeCsvField(json[header]),
    ];

    return '${fields.join(",")}\n';
  }
}
