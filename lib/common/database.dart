import 'dart:convert';
import 'dart:io' show Directory;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart'
    show getApplicationDocumentsDirectory;
import 'package:sqflite/sqflite.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/utils.dart';

class DatabaseHandler {
  static final DatabaseHandler _instance = DatabaseHandler._internal();
  static const int version = 1;
  static bool isDBAvailable = false;
  late Database _database;
  Future<void>? _opening;

  factory DatabaseHandler() {
    return _instance;
  }

  DatabaseHandler._internal();

  /// Open (or await the in-flight) database. Idempotent.
  ///
  /// Must be awaited before the first widget queries the database, so this is
  /// done at startup in main(). On failure the error is logged and the app
  /// starts anyway (degraded state), instead of crashing during init.
  Future<void> open() {
    return _opening ??= _init().catchError((Object error) {
      debugPrint("Failed to initialize database: $error");
      isDBAvailable = false;
    });
  }

  Future<void> _init() async {
    final Directory appDocumentsDir = await getApplicationDocumentsDirectory();

    //Create path for database
    String dbPath = join(appDocumentsDir.path, "take_your_meds.db");
    _database = await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: version,
        onCreate: (db, _) => _onCreate(db),
        onUpgrade: (db, oldVersion, newVersion) =>
            _onUpgrade(db, oldVersion),
      ),
    );

    isDBAvailable = _database.isOpen;
  }

  /// Migration entry point. Add one step per version bump here, e.g.
  /// case <= 1: await db.execute("ALTER TABLE meds ADD COLUMN ...");
  Future<void> _onUpgrade(Database db, int oldVersion) async {
    // Version 1 is the first managed version; older installs (unversioned
    // files left by previous releases) are reconciled by re-running the
    // idempotent table creation.
    await _onCreate(db);
  }

  Future<void> _onCreate(Database db) async {
    String medTableQuery = '''
        CREATE TABLE IF NOT EXISTS meds(
          id INTEGER PRIMARY KEY AUTOINCREMENT, 
          uid TEXT, 
          name TEXT, 
          dose INTEGER, 
          unit TEXT, 
          notes TEXT, 
          color INTEGER,
          favorite INTEGER DEFAULT 0 NOT NULL CHECK (favorite IN (0, 1)),
          /* When deleting med, only disable it to keep it in history */
          active INTEGER DEFAULT 1 NOT NULL CHECK (active IN (0, 1)),
          /* Order of med in med list (don't forget to insert ROWID by default) */
          order_int INTEGER NOT NULL DEFERRABLE INITIALLY DEFERRED
        );
      ''';

    String eventTableQuery = '''
        CREATE TABLE IF NOT EXISTS events(
          id INTEGER PRIMARY KEY AUTOINCREMENT, 
          date TEXT, 
          quantity INTEGER, 
          reason TEXT, 
          med_uid TEXT,
          FOREIGN KEY (med_uid) REFERENCES meds(uid)
        );
      ''';

    String moodTableQuery = '''
        CREATE TABLE IF NOT EXISTS moods(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          mood_int INTEGER,
          mood TEXT,
          date TEXT
        );
      ''';

    String reminderTable = '''
        CREATE TABLE IF NOT EXISTS reminders(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          enabled INTEGER DEFAULT 0 NOT NULL CHECK (enabled IN (0, 1)), 
          recurrent INTEGER DEFAULT 0 NOT NULL CHECK (enabled IN (0, 1)), 
          time TEXT,
          days TEXT,
          med_uid TEXT, 
          FOREIGN KEY (med_uid) REFERENCES meds(uid)
        );
      ''';

    await db.execute(medTableQuery);
    await db.execute(eventTableQuery);
    await db.execute(moodTableQuery);
    await db.execute(reminderTable);
  }

  Future<int> insert(String table, Map<String, dynamic> data) {
    return _database.insert(table, data);
  }

  Future<int> update(
    String table,
    Map<String, dynamic> data, {
    String? where,
    List? whereArgs,
  }) async {
    return _database.update(table, data, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(String table, String? where, List? whereArgs) async {
    return _database.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<List<Map<String, Object?>>> selectAll(
    String table, {
    String? orderBy,
    String? where,
    List<Object?>? whereArgs,
  }) {
    return _database.query(
      table,
      orderBy: orderBy,
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) {
    return _database.rawQuery(sql, arguments);
  }

  Batch batch() {
    return _database.batch();
  }

  void importData(List data, String table, {Database? db}) {
    db = db ?? _database;

    switch (table) {
      case "meds":
        {
          for (Map<String, dynamic> map in data) {
            if (map["dose"] is String) {
              map["dose"] = int.tryParse(map["dose"]) ?? 1;
            }

            Map<String, dynamic> filter = {
              "name": map["name"],
              "dose": map["dose"],
              "unit": map["unit"],
              "uid": map["uid"],
              "notes": map["notes"] ?? "/",
            };

            db.insert(table, filter);
          }
          break;
        }
      case "moods":
        {
          for (Map<String, dynamic> map in data) {
            Map<String, dynamic> filter = {
              "mood_int": map["mood"],
              "date": map["iso8601_date"],
            };

            db.insert("moods", filter);
          }

          break;
        }
      case "reminders":
        {
          for (Map<String, dynamic> map in data) {
            Map<String, dynamic> filter = {
              "enabled": map["enabled"] ? 1 : 0,
              "recurrent": map["recurrent"] ? 1 : 0,
              "time": map["time"],
              "days": map["days"] == null ? null : jsonEncode(map["days"]),
              "med_uid": map["med_uid"],
            };

            db.insert("reminders", filter);
          }
          break;
        }
      default:
        break;
    }
  }

  Future<void> importEvents(List<dynamic> meds, {Database? db}) async {
    db = db ?? _database;

    List<MedEvent> events = Utils.createEvents(meds);

    for (MedEvent event in events) {
      Map<String, dynamic> filter = {
        "date": event.datetime.toIso8601String(),
        "quantity": event.quantity,
        "reason": event.reason,
        "med_uid": event.uid,
      };

      await db.insert("events", filter);
    }
  }

  Future<void> importDataFromFiles({Database? db}) async {
    db = db ?? _database;

    List meds = await Utils.fetchMeds();
    List moods = await Utils.fetchMoods();
    List reminders = await Utils.fetchReminders();

    importData(meds, "meds", db: db);
    importData(moods, "moods", db: db);
    importData(reminders, "reminders", db: db);

    await importEvents(meds, db: db);
  }
}
