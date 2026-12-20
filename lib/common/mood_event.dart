import 'package:intl/intl.dart';
import 'package:take_your_meds/common/event.dart';
import 'package:take_your_meds/common/enums/mood.dart';

class MoodEvent extends Event {
  static final List<String> headers = [
    "mood",
    "mood_string",
    "date",
    "time",
    "iso8601_date",
  ];

  /// Row primary key, `null` until inserted. Used by [MoodRepository].
  final int? id;

  final Mood mood;
  final DateTime _time;

  MoodEvent(this.mood, this._time, {this.id});

  /// When the mood was logged (stored as `date` in the database).
  DateTime get datetime => _time;

  String get time => DateFormat.Hm().format(_time);

  @override
  Map<String, dynamic> toJson() {
    Map<String, dynamic> obj = {
      "date": DateFormat.yMd().format(_time),
      "time": DateFormat.Hm().format(_time),
      "iso8601_date": _time.toIso8601String(),
      "mood": mood.value,
      "mood_string": mood.string,
    };
    return obj;
  }

  @override
  List<String> get csvHeaders => headers;
}
