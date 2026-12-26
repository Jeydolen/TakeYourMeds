// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $MedsTable extends Meds with TableInfo<$MedsTable, MedRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MedsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _doseMeta = const VerificationMeta('dose');
  @override
  late final GeneratedColumn<double> dose = GeneratedColumn<double>(
    'dose',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta(
    'favorite',
  );
  @override
  late final GeneratedColumn<int> favorite = GeneratedColumn<int>(
    'favorite',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<int> active = GeneratedColumn<int>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _orderIntMeta = const VerificationMeta(
    'orderInt',
  );
  @override
  late final GeneratedColumn<int> orderInt = GeneratedColumn<int>(
    'order_int',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    uid,
    name,
    dose,
    unit,
    notes,
    color,
    favorite,
    active,
    orderInt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meds';
  @override
  VerificationContext validateIntegrity(
    Insertable<MedRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(
        _uidMeta,
        uid.isAcceptableOrUnknown(data['uid']!, _uidMeta),
      );
    } else if (isInserting) {
      context.missing(_uidMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('dose')) {
      context.handle(
        _doseMeta,
        dose.isAcceptableOrUnknown(data['dose']!, _doseMeta),
      );
    } else if (isInserting) {
      context.missing(_doseMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('favorite')) {
      context.handle(
        _favoriteMeta,
        favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta),
      );
    }
    if (data.containsKey('active')) {
      context.handle(
        _activeMeta,
        active.isAcceptableOrUnknown(data['active']!, _activeMeta),
      );
    }
    if (data.containsKey('order_int')) {
      context.handle(
        _orderIntMeta,
        orderInt.isAcceptableOrUnknown(data['order_int']!, _orderIntMeta),
      );
    } else if (isInserting) {
      context.missing(_orderIntMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MedRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MedRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      uid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uid'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      dose: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dose'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      ),
      favorite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}favorite'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}active'],
      )!,
      orderInt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}order_int'],
      )!,
    );
  }

  @override
  $MedsTable createAlias(String alias) {
    return $MedsTable(attachedDatabase, alias);
  }
}

class MedRow extends DataClass implements Insertable<MedRow> {
  final int id;

  /// UUID v4 generated on first insert. Other tables reference it, but the
  /// column intentionally has no UNIQUE constraint (as in previous releases)
  /// to stay schema-compatible with existing installs.
  final String uid;
  final String name;

  /// Prescribed dose. Stored as REAL so fractional amounts (e.g. 2.5 mg)
  /// survive round-trips; legacy INTEGER values migrate transparently.
  final double dose;
  final String unit;
  final String? notes;

  /// ARGB32 color chosen in the add-med form. Previous releases stored `-1`
  /// for "no custom color"; [MedRepository] normalizes that to `null`.
  final int? color;

  /// Stored as INTEGER 0/1 to remain compatible with legacy rows.
  final int favorite;

  /// Soft-delete flag: inactive meds keep their event history but leave the
  /// med lists (see [MedRepository.deactivate]).
  final int active;

  /// Position in the med list, kept in sync with UI order.
  final int orderInt;
  const MedRow({
    required this.id,
    required this.uid,
    required this.name,
    required this.dose,
    required this.unit,
    this.notes,
    this.color,
    required this.favorite,
    required this.active,
    required this.orderInt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['uid'] = Variable<String>(uid);
    map['name'] = Variable<String>(name);
    map['dose'] = Variable<double>(dose);
    map['unit'] = Variable<String>(unit);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<int>(color);
    }
    map['favorite'] = Variable<int>(favorite);
    map['active'] = Variable<int>(active);
    map['order_int'] = Variable<int>(orderInt);
    return map;
  }

  MedCompanion toCompanion(bool nullToAbsent) {
    return MedCompanion(
      id: Value(id),
      uid: Value(uid),
      name: Value(name),
      dose: Value(dose),
      unit: Value(unit),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      favorite: Value(favorite),
      active: Value(active),
      orderInt: Value(orderInt),
    );
  }

  factory MedRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MedRow(
      id: serializer.fromJson<int>(json['id']),
      uid: serializer.fromJson<String>(json['uid']),
      name: serializer.fromJson<String>(json['name']),
      dose: serializer.fromJson<double>(json['dose']),
      unit: serializer.fromJson<String>(json['unit']),
      notes: serializer.fromJson<String?>(json['notes']),
      color: serializer.fromJson<int?>(json['color']),
      favorite: serializer.fromJson<int>(json['favorite']),
      active: serializer.fromJson<int>(json['active']),
      orderInt: serializer.fromJson<int>(json['orderInt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'uid': serializer.toJson<String>(uid),
      'name': serializer.toJson<String>(name),
      'dose': serializer.toJson<double>(dose),
      'unit': serializer.toJson<String>(unit),
      'notes': serializer.toJson<String?>(notes),
      'color': serializer.toJson<int?>(color),
      'favorite': serializer.toJson<int>(favorite),
      'active': serializer.toJson<int>(active),
      'orderInt': serializer.toJson<int>(orderInt),
    };
  }

  MedRow copyWith({
    int? id,
    String? uid,
    String? name,
    double? dose,
    String? unit,
    Value<String?> notes = const Value.absent(),
    Value<int?> color = const Value.absent(),
    int? favorite,
    int? active,
    int? orderInt,
  }) => MedRow(
    id: id ?? this.id,
    uid: uid ?? this.uid,
    name: name ?? this.name,
    dose: dose ?? this.dose,
    unit: unit ?? this.unit,
    notes: notes.present ? notes.value : this.notes,
    color: color.present ? color.value : this.color,
    favorite: favorite ?? this.favorite,
    active: active ?? this.active,
    orderInt: orderInt ?? this.orderInt,
  );
  MedRow copyWithCompanion(MedCompanion data) {
    return MedRow(
      id: data.id.present ? data.id.value : this.id,
      uid: data.uid.present ? data.uid.value : this.uid,
      name: data.name.present ? data.name.value : this.name,
      dose: data.dose.present ? data.dose.value : this.dose,
      unit: data.unit.present ? data.unit.value : this.unit,
      notes: data.notes.present ? data.notes.value : this.notes,
      color: data.color.present ? data.color.value : this.color,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      active: data.active.present ? data.active.value : this.active,
      orderInt: data.orderInt.present ? data.orderInt.value : this.orderInt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MedRow(')
          ..write('id: $id, ')
          ..write('uid: $uid, ')
          ..write('name: $name, ')
          ..write('dose: $dose, ')
          ..write('unit: $unit, ')
          ..write('notes: $notes, ')
          ..write('color: $color, ')
          ..write('favorite: $favorite, ')
          ..write('active: $active, ')
          ..write('orderInt: $orderInt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    uid,
    name,
    dose,
    unit,
    notes,
    color,
    favorite,
    active,
    orderInt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MedRow &&
          other.id == this.id &&
          other.uid == this.uid &&
          other.name == this.name &&
          other.dose == this.dose &&
          other.unit == this.unit &&
          other.notes == this.notes &&
          other.color == this.color &&
          other.favorite == this.favorite &&
          other.active == this.active &&
          other.orderInt == this.orderInt);
}

class MedCompanion extends UpdateCompanion<MedRow> {
  final Value<int> id;
  final Value<String> uid;
  final Value<String> name;
  final Value<double> dose;
  final Value<String> unit;
  final Value<String?> notes;
  final Value<int?> color;
  final Value<int> favorite;
  final Value<int> active;
  final Value<int> orderInt;
  const MedCompanion({
    this.id = const Value.absent(),
    this.uid = const Value.absent(),
    this.name = const Value.absent(),
    this.dose = const Value.absent(),
    this.unit = const Value.absent(),
    this.notes = const Value.absent(),
    this.color = const Value.absent(),
    this.favorite = const Value.absent(),
    this.active = const Value.absent(),
    this.orderInt = const Value.absent(),
  });
  MedCompanion.insert({
    this.id = const Value.absent(),
    required String uid,
    required String name,
    required double dose,
    required String unit,
    this.notes = const Value.absent(),
    this.color = const Value.absent(),
    this.favorite = const Value.absent(),
    this.active = const Value.absent(),
    required int orderInt,
  }) : uid = Value(uid),
       name = Value(name),
       dose = Value(dose),
       unit = Value(unit),
       orderInt = Value(orderInt);
  static Insertable<MedRow> custom({
    Expression<int>? id,
    Expression<String>? uid,
    Expression<String>? name,
    Expression<double>? dose,
    Expression<String>? unit,
    Expression<String>? notes,
    Expression<int>? color,
    Expression<int>? favorite,
    Expression<int>? active,
    Expression<int>? orderInt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (uid != null) 'uid': uid,
      if (name != null) 'name': name,
      if (dose != null) 'dose': dose,
      if (unit != null) 'unit': unit,
      if (notes != null) 'notes': notes,
      if (color != null) 'color': color,
      if (favorite != null) 'favorite': favorite,
      if (active != null) 'active': active,
      if (orderInt != null) 'order_int': orderInt,
    });
  }

  MedCompanion copyWith({
    Value<int>? id,
    Value<String>? uid,
    Value<String>? name,
    Value<double>? dose,
    Value<String>? unit,
    Value<String?>? notes,
    Value<int?>? color,
    Value<int>? favorite,
    Value<int>? active,
    Value<int>? orderInt,
  }) {
    return MedCompanion(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      name: name ?? this.name,
      dose: dose ?? this.dose,
      unit: unit ?? this.unit,
      notes: notes ?? this.notes,
      color: color ?? this.color,
      favorite: favorite ?? this.favorite,
      active: active ?? this.active,
      orderInt: orderInt ?? this.orderInt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (dose.present) {
      map['dose'] = Variable<double>(dose.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<int>(favorite.value);
    }
    if (active.present) {
      map['active'] = Variable<int>(active.value);
    }
    if (orderInt.present) {
      map['order_int'] = Variable<int>(orderInt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MedCompanion(')
          ..write('id: $id, ')
          ..write('uid: $uid, ')
          ..write('name: $name, ')
          ..write('dose: $dose, ')
          ..write('unit: $unit, ')
          ..write('notes: $notes, ')
          ..write('color: $color, ')
          ..write('favorite: $favorite, ')
          ..write('active: $active, ')
          ..write('orderInt: $orderInt')
          ..write(')'))
        .toString();
  }
}

class $EventsTable extends Events with TableInfo<$EventsTable, EventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
    'quantity',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _medUidMeta = const VerificationMeta('medUid');
  @override
  late final GeneratedColumn<String> medUid = GeneratedColumn<String>(
    'med_uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES meds (uid)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [id, date, quantity, reason, medUid];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'events';
  @override
  VerificationContext validateIntegrity(
    Insertable<EventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('med_uid')) {
      context.handle(
        _medUidMeta,
        medUid.isAcceptableOrUnknown(data['med_uid']!, _medUidMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      ),
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity'],
      ),
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      medUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}med_uid'],
      ),
    );
  }

  @override
  $EventsTable createAlias(String alias) {
    return $EventsTable(attachedDatabase, alias);
  }
}

class EventRow extends DataClass implements Insertable<EventRow> {
  final int id;

  /// ISO-8601 datetime of the ingestion. Kept as TEXT (like previous releases)
  /// and nullable so that legacy rows with a missing date stay readable while
  /// being filtered out by [EventRepository].
  final String? date;
  final int? quantity;
  final String? reason;

  /// References [Meds.uid]; declared for schema parity only — enforcement was
  /// already off in previous releases (the referenced column is not unique).
  final String? medUid;
  const EventRow({
    required this.id,
    this.date,
    this.quantity,
    this.reason,
    this.medUid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || date != null) {
      map['date'] = Variable<String>(date);
    }
    if (!nullToAbsent || quantity != null) {
      map['quantity'] = Variable<int>(quantity);
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || medUid != null) {
      map['med_uid'] = Variable<String>(medUid);
    }
    return map;
  }

  EventCompanion toCompanion(bool nullToAbsent) {
    return EventCompanion(
      id: Value(id),
      date: date == null && nullToAbsent ? const Value.absent() : Value(date),
      quantity: quantity == null && nullToAbsent
          ? const Value.absent()
          : Value(quantity),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      medUid: medUid == null && nullToAbsent
          ? const Value.absent()
          : Value(medUid),
    );
  }

  factory EventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EventRow(
      id: serializer.fromJson<int>(json['id']),
      date: serializer.fromJson<String?>(json['date']),
      quantity: serializer.fromJson<int?>(json['quantity']),
      reason: serializer.fromJson<String?>(json['reason']),
      medUid: serializer.fromJson<String?>(json['medUid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'date': serializer.toJson<String?>(date),
      'quantity': serializer.toJson<int?>(quantity),
      'reason': serializer.toJson<String?>(reason),
      'medUid': serializer.toJson<String?>(medUid),
    };
  }

  EventRow copyWith({
    int? id,
    Value<String?> date = const Value.absent(),
    Value<int?> quantity = const Value.absent(),
    Value<String?> reason = const Value.absent(),
    Value<String?> medUid = const Value.absent(),
  }) => EventRow(
    id: id ?? this.id,
    date: date.present ? date.value : this.date,
    quantity: quantity.present ? quantity.value : this.quantity,
    reason: reason.present ? reason.value : this.reason,
    medUid: medUid.present ? medUid.value : this.medUid,
  );
  EventRow copyWithCompanion(EventCompanion data) {
    return EventRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      reason: data.reason.present ? data.reason.value : this.reason,
      medUid: data.medUid.present ? data.medUid.value : this.medUid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EventRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('quantity: $quantity, ')
          ..write('reason: $reason, ')
          ..write('medUid: $medUid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, date, quantity, reason, medUid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EventRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.quantity == this.quantity &&
          other.reason == this.reason &&
          other.medUid == this.medUid);
}

class EventCompanion extends UpdateCompanion<EventRow> {
  final Value<int> id;
  final Value<String?> date;
  final Value<int?> quantity;
  final Value<String?> reason;
  final Value<String?> medUid;
  const EventCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.quantity = const Value.absent(),
    this.reason = const Value.absent(),
    this.medUid = const Value.absent(),
  });
  EventCompanion.insert({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.quantity = const Value.absent(),
    this.reason = const Value.absent(),
    this.medUid = const Value.absent(),
  });
  static Insertable<EventRow> custom({
    Expression<int>? id,
    Expression<String>? date,
    Expression<int>? quantity,
    Expression<String>? reason,
    Expression<String>? medUid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (quantity != null) 'quantity': quantity,
      if (reason != null) 'reason': reason,
      if (medUid != null) 'med_uid': medUid,
    });
  }

  EventCompanion copyWith({
    Value<int>? id,
    Value<String?>? date,
    Value<int?>? quantity,
    Value<String?>? reason,
    Value<String?>? medUid,
  }) {
    return EventCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      quantity: quantity ?? this.quantity,
      reason: reason ?? this.reason,
      medUid: medUid ?? this.medUid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (medUid.present) {
      map['med_uid'] = Variable<String>(medUid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('quantity: $quantity, ')
          ..write('reason: $reason, ')
          ..write('medUid: $medUid')
          ..write(')'))
        .toString();
  }
}

class $MoodsTable extends Moods with TableInfo<$MoodsTable, MoodRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MoodsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _moodIntMeta = const VerificationMeta(
    'moodInt',
  );
  @override
  late final GeneratedColumn<int> moodInt = GeneratedColumn<int>(
    'mood_int',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _moodMeta = const VerificationMeta('mood');
  @override
  late final GeneratedColumn<String> mood = GeneratedColumn<String>(
    'mood',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, moodInt, mood, date];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'moods';
  @override
  VerificationContext validateIntegrity(
    Insertable<MoodRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('mood_int')) {
      context.handle(
        _moodIntMeta,
        moodInt.isAcceptableOrUnknown(data['mood_int']!, _moodIntMeta),
      );
    }
    if (data.containsKey('mood')) {
      context.handle(
        _moodMeta,
        mood.isAcceptableOrUnknown(data['mood']!, _moodMeta),
      );
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MoodRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MoodRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      moodInt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mood_int'],
      ),
      mood: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mood'],
      ),
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      ),
    );
  }

  @override
  $MoodsTable createAlias(String alias) {
    return $MoodsTable(attachedDatabase, alias);
  }
}

class MoodRow extends DataClass implements Insertable<MoodRow> {
  final int id;
  final int? moodInt;
  final String? mood;

  /// ISO-8601 datetime of the log (column is named `date` for parity).
  final String? date;
  const MoodRow({required this.id, this.moodInt, this.mood, this.date});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || moodInt != null) {
      map['mood_int'] = Variable<int>(moodInt);
    }
    if (!nullToAbsent || mood != null) {
      map['mood'] = Variable<String>(mood);
    }
    if (!nullToAbsent || date != null) {
      map['date'] = Variable<String>(date);
    }
    return map;
  }

  MoodCompanion toCompanion(bool nullToAbsent) {
    return MoodCompanion(
      id: Value(id),
      moodInt: moodInt == null && nullToAbsent
          ? const Value.absent()
          : Value(moodInt),
      mood: mood == null && nullToAbsent ? const Value.absent() : Value(mood),
      date: date == null && nullToAbsent ? const Value.absent() : Value(date),
    );
  }

  factory MoodRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MoodRow(
      id: serializer.fromJson<int>(json['id']),
      moodInt: serializer.fromJson<int?>(json['moodInt']),
      mood: serializer.fromJson<String?>(json['mood']),
      date: serializer.fromJson<String?>(json['date']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'moodInt': serializer.toJson<int?>(moodInt),
      'mood': serializer.toJson<String?>(mood),
      'date': serializer.toJson<String?>(date),
    };
  }

  MoodRow copyWith({
    int? id,
    Value<int?> moodInt = const Value.absent(),
    Value<String?> mood = const Value.absent(),
    Value<String?> date = const Value.absent(),
  }) => MoodRow(
    id: id ?? this.id,
    moodInt: moodInt.present ? moodInt.value : this.moodInt,
    mood: mood.present ? mood.value : this.mood,
    date: date.present ? date.value : this.date,
  );
  MoodRow copyWithCompanion(MoodCompanion data) {
    return MoodRow(
      id: data.id.present ? data.id.value : this.id,
      moodInt: data.moodInt.present ? data.moodInt.value : this.moodInt,
      mood: data.mood.present ? data.mood.value : this.mood,
      date: data.date.present ? data.date.value : this.date,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MoodRow(')
          ..write('id: $id, ')
          ..write('moodInt: $moodInt, ')
          ..write('mood: $mood, ')
          ..write('date: $date')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, moodInt, mood, date);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MoodRow &&
          other.id == this.id &&
          other.moodInt == this.moodInt &&
          other.mood == this.mood &&
          other.date == this.date);
}

class MoodCompanion extends UpdateCompanion<MoodRow> {
  final Value<int> id;
  final Value<int?> moodInt;
  final Value<String?> mood;
  final Value<String?> date;
  const MoodCompanion({
    this.id = const Value.absent(),
    this.moodInt = const Value.absent(),
    this.mood = const Value.absent(),
    this.date = const Value.absent(),
  });
  MoodCompanion.insert({
    this.id = const Value.absent(),
    this.moodInt = const Value.absent(),
    this.mood = const Value.absent(),
    this.date = const Value.absent(),
  });
  static Insertable<MoodRow> custom({
    Expression<int>? id,
    Expression<int>? moodInt,
    Expression<String>? mood,
    Expression<String>? date,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (moodInt != null) 'mood_int': moodInt,
      if (mood != null) 'mood': mood,
      if (date != null) 'date': date,
    });
  }

  MoodCompanion copyWith({
    Value<int>? id,
    Value<int?>? moodInt,
    Value<String?>? mood,
    Value<String?>? date,
  }) {
    return MoodCompanion(
      id: id ?? this.id,
      moodInt: moodInt ?? this.moodInt,
      mood: mood ?? this.mood,
      date: date ?? this.date,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (moodInt.present) {
      map['mood_int'] = Variable<int>(moodInt.value);
    }
    if (mood.present) {
      map['mood'] = Variable<String>(mood.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MoodCompanion(')
          ..write('id: $id, ')
          ..write('moodInt: $moodInt, ')
          ..write('mood: $mood, ')
          ..write('date: $date')
          ..write(')'))
        .toString();
  }
}

class $RemindersTable extends Reminders
    with TableInfo<$RemindersTable, ReminderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemindersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<int> enabled = GeneratedColumn<int>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _recurrentMeta = const VerificationMeta(
    'recurrent',
  );
  @override
  late final GeneratedColumn<int> recurrent = GeneratedColumn<int>(
    'recurrent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _daysMeta = const VerificationMeta('days');
  @override
  late final GeneratedColumn<String> days = GeneratedColumn<String>(
    'days',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _medUidMeta = const VerificationMeta('medUid');
  @override
  late final GeneratedColumn<String> medUid = GeneratedColumn<String>(
    'med_uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES meds (uid)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    enabled,
    recurrent,
    time,
    days,
    medUid,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminders';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('recurrent')) {
      context.handle(
        _recurrentMeta,
        recurrent.isAcceptableOrUnknown(data['recurrent']!, _recurrentMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('days')) {
      context.handle(
        _daysMeta,
        days.isAcceptableOrUnknown(data['days']!, _daysMeta),
      );
    }
    if (data.containsKey('med_uid')) {
      context.handle(
        _medUidMeta,
        medUid.isAcceptableOrUnknown(data['med_uid']!, _medUidMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}enabled'],
      )!,
      recurrent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recurrent'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time'],
      ),
      days: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}days'],
      ),
      medUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}med_uid'],
      ),
    );
  }

  @override
  $RemindersTable createAlias(String alias) {
    return $RemindersTable(attachedDatabase, alias);
  }
}

class ReminderRow extends DataClass implements Insertable<ReminderRow> {
  final int id;

  /// INTEGER 0/1 (legacy-compatible) — mapped to `bool` by [ReminderRepository].
  final int enabled;
  final int recurrent;

  /// ISO-8601 datetime (date + time), as written by previous releases.
  final String? time;

  /// JSON array of day keys ("mon", "tue", ...) — `null` when not recurrent.
  final String? days;
  final String? medUid;
  const ReminderRow({
    required this.id,
    required this.enabled,
    required this.recurrent,
    this.time,
    this.days,
    this.medUid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['enabled'] = Variable<int>(enabled);
    map['recurrent'] = Variable<int>(recurrent);
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    if (!nullToAbsent || days != null) {
      map['days'] = Variable<String>(days);
    }
    if (!nullToAbsent || medUid != null) {
      map['med_uid'] = Variable<String>(medUid);
    }
    return map;
  }

  ReminderCompanion toCompanion(bool nullToAbsent) {
    return ReminderCompanion(
      id: Value(id),
      enabled: Value(enabled),
      recurrent: Value(recurrent),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      days: days == null && nullToAbsent ? const Value.absent() : Value(days),
      medUid: medUid == null && nullToAbsent
          ? const Value.absent()
          : Value(medUid),
    );
  }

  factory ReminderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderRow(
      id: serializer.fromJson<int>(json['id']),
      enabled: serializer.fromJson<int>(json['enabled']),
      recurrent: serializer.fromJson<int>(json['recurrent']),
      time: serializer.fromJson<String?>(json['time']),
      days: serializer.fromJson<String?>(json['days']),
      medUid: serializer.fromJson<String?>(json['medUid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'enabled': serializer.toJson<int>(enabled),
      'recurrent': serializer.toJson<int>(recurrent),
      'time': serializer.toJson<String?>(time),
      'days': serializer.toJson<String?>(days),
      'medUid': serializer.toJson<String?>(medUid),
    };
  }

  ReminderRow copyWith({
    int? id,
    int? enabled,
    int? recurrent,
    Value<String?> time = const Value.absent(),
    Value<String?> days = const Value.absent(),
    Value<String?> medUid = const Value.absent(),
  }) => ReminderRow(
    id: id ?? this.id,
    enabled: enabled ?? this.enabled,
    recurrent: recurrent ?? this.recurrent,
    time: time.present ? time.value : this.time,
    days: days.present ? days.value : this.days,
    medUid: medUid.present ? medUid.value : this.medUid,
  );
  ReminderRow copyWithCompanion(ReminderCompanion data) {
    return ReminderRow(
      id: data.id.present ? data.id.value : this.id,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      recurrent: data.recurrent.present ? data.recurrent.value : this.recurrent,
      time: data.time.present ? data.time.value : this.time,
      days: data.days.present ? data.days.value : this.days,
      medUid: data.medUid.present ? data.medUid.value : this.medUid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderRow(')
          ..write('id: $id, ')
          ..write('enabled: $enabled, ')
          ..write('recurrent: $recurrent, ')
          ..write('time: $time, ')
          ..write('days: $days, ')
          ..write('medUid: $medUid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, enabled, recurrent, time, days, medUid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderRow &&
          other.id == this.id &&
          other.enabled == this.enabled &&
          other.recurrent == this.recurrent &&
          other.time == this.time &&
          other.days == this.days &&
          other.medUid == this.medUid);
}

class ReminderCompanion extends UpdateCompanion<ReminderRow> {
  final Value<int> id;
  final Value<int> enabled;
  final Value<int> recurrent;
  final Value<String?> time;
  final Value<String?> days;
  final Value<String?> medUid;
  const ReminderCompanion({
    this.id = const Value.absent(),
    this.enabled = const Value.absent(),
    this.recurrent = const Value.absent(),
    this.time = const Value.absent(),
    this.days = const Value.absent(),
    this.medUid = const Value.absent(),
  });
  ReminderCompanion.insert({
    this.id = const Value.absent(),
    this.enabled = const Value.absent(),
    this.recurrent = const Value.absent(),
    this.time = const Value.absent(),
    this.days = const Value.absent(),
    this.medUid = const Value.absent(),
  });
  static Insertable<ReminderRow> custom({
    Expression<int>? id,
    Expression<int>? enabled,
    Expression<int>? recurrent,
    Expression<String>? time,
    Expression<String>? days,
    Expression<String>? medUid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (enabled != null) 'enabled': enabled,
      if (recurrent != null) 'recurrent': recurrent,
      if (time != null) 'time': time,
      if (days != null) 'days': days,
      if (medUid != null) 'med_uid': medUid,
    });
  }

  ReminderCompanion copyWith({
    Value<int>? id,
    Value<int>? enabled,
    Value<int>? recurrent,
    Value<String?>? time,
    Value<String?>? days,
    Value<String?>? medUid,
  }) {
    return ReminderCompanion(
      id: id ?? this.id,
      enabled: enabled ?? this.enabled,
      recurrent: recurrent ?? this.recurrent,
      time: time ?? this.time,
      days: days ?? this.days,
      medUid: medUid ?? this.medUid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<int>(enabled.value);
    }
    if (recurrent.present) {
      map['recurrent'] = Variable<int>(recurrent.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (days.present) {
      map['days'] = Variable<String>(days.value);
    }
    if (medUid.present) {
      map['med_uid'] = Variable<String>(medUid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderCompanion(')
          ..write('id: $id, ')
          ..write('enabled: $enabled, ')
          ..write('recurrent: $recurrent, ')
          ..write('time: $time, ')
          ..write('days: $days, ')
          ..write('medUid: $medUid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $MedsTable meds = $MedsTable(this);
  late final $EventsTable events = $EventsTable(this);
  late final $MoodsTable moods = $MoodsTable(this);
  late final $RemindersTable reminders = $RemindersTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    meds,
    events,
    moods,
    reminders,
  ];
}

typedef $$MedsTableCreateCompanionBuilder =
    MedCompanion Function({
      Value<int> id,
      required String uid,
      required String name,
      required double dose,
      required String unit,
      Value<String?> notes,
      Value<int?> color,
      Value<int> favorite,
      Value<int> active,
      required int orderInt,
    });
typedef $$MedsTableUpdateCompanionBuilder =
    MedCompanion Function({
      Value<int> id,
      Value<String> uid,
      Value<String> name,
      Value<double> dose,
      Value<String> unit,
      Value<String?> notes,
      Value<int?> color,
      Value<int> favorite,
      Value<int> active,
      Value<int> orderInt,
    });

final class $$MedsTableReferences
    extends BaseReferences<_$AppDatabase, $MedsTable, MedRow> {
  $$MedsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$EventsTable, List<EventRow>> _eventsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.events,
    aliasName: 'meds__uid__events__med_uid',
  );

  $$EventsTableProcessedTableManager get eventsRefs {
    final manager = $$EventsTableTableManager(
      $_db,
      $_db.events,
    ).filter((f) => f.medUid.uid.sqlEquals($_itemColumn<String>('uid')!));

    final cache = $_typedResult.readTableOrNull(_eventsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RemindersTable, List<ReminderRow>>
  _remindersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reminders,
    aliasName: 'meds__uid__reminders__med_uid',
  );

  $$RemindersTableProcessedTableManager get remindersRefs {
    final manager = $$RemindersTableTableManager(
      $_db,
      $_db.reminders,
    ).filter((f) => f.medUid.uid.sqlEquals($_itemColumn<String>('uid')!));

    final cache = $_typedResult.readTableOrNull(_remindersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MedsTableFilterComposer extends Composer<_$AppDatabase, $MedsTable> {
  $$MedsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get dose => $composableBuilder(
    column: $table.dose,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orderInt => $composableBuilder(
    column: $table.orderInt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> eventsRefs(
    Expression<bool> Function($$EventsTableFilterComposer f) f,
  ) {
    final $$EventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.uid,
      referencedTable: $db.events,
      getReferencedColumn: (t) => t.medUid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventsTableFilterComposer(
            $db: $db,
            $table: $db.events,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> remindersRefs(
    Expression<bool> Function($$RemindersTableFilterComposer f) f,
  ) {
    final $$RemindersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.uid,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.medUid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableFilterComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MedsTableOrderingComposer extends Composer<_$AppDatabase, $MedsTable> {
  $$MedsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get dose => $composableBuilder(
    column: $table.dose,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orderInt => $composableBuilder(
    column: $table.orderInt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MedsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MedsTable> {
  $$MedsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get dose =>
      $composableBuilder(column: $table.dose, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => column);

  GeneratedColumn<int> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get orderInt =>
      $composableBuilder(column: $table.orderInt, builder: (column) => column);

  Expression<T> eventsRefs<T extends Object>(
    Expression<T> Function($$EventsTableAnnotationComposer a) f,
  ) {
    final $$EventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.uid,
      referencedTable: $db.events,
      getReferencedColumn: (t) => t.medUid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventsTableAnnotationComposer(
            $db: $db,
            $table: $db.events,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> remindersRefs<T extends Object>(
    Expression<T> Function($$RemindersTableAnnotationComposer a) f,
  ) {
    final $$RemindersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.uid,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.medUid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableAnnotationComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MedsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MedsTable,
          MedRow,
          $$MedsTableFilterComposer,
          $$MedsTableOrderingComposer,
          $$MedsTableAnnotationComposer,
          $$MedsTableCreateCompanionBuilder,
          $$MedsTableUpdateCompanionBuilder,
          (MedRow, $$MedsTableReferences),
          MedRow,
          PrefetchHooks Function({bool eventsRefs, bool remindersRefs})
        > {
  $$MedsTableTableManager(_$AppDatabase db, $MedsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MedsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MedsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MedsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> uid = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double> dose = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int?> color = const Value.absent(),
                Value<int> favorite = const Value.absent(),
                Value<int> active = const Value.absent(),
                Value<int> orderInt = const Value.absent(),
              }) => MedCompanion(
                id: id,
                uid: uid,
                name: name,
                dose: dose,
                unit: unit,
                notes: notes,
                color: color,
                favorite: favorite,
                active: active,
                orderInt: orderInt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String uid,
                required String name,
                required double dose,
                required String unit,
                Value<String?> notes = const Value.absent(),
                Value<int?> color = const Value.absent(),
                Value<int> favorite = const Value.absent(),
                Value<int> active = const Value.absent(),
                required int orderInt,
              }) => MedCompanion.insert(
                id: id,
                uid: uid,
                name: name,
                dose: dose,
                unit: unit,
                notes: notes,
                color: color,
                favorite: favorite,
                active: active,
                orderInt: orderInt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MedsTable, MedRow>(table),
                  $$MedsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({eventsRefs = false, remindersRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (eventsRefs) db.events,
                if (remindersRefs) db.reminders,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (eventsRefs)
                    await $_getPrefetchedDataByColumns<
                      MedRow,
                      $MedsTable,
                      EventRow,
                      $EventsTable
                    >(
                      currentTable: table,
                      referencedTable: $$MedsTableReferences._eventsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$MedsTableReferences(db, table, p0).eventsRefs,
                      currentColumn: 'uid',
                      referencedColumn: 'med_uid',
                      typedResults: items,
                    ),
                  if (remindersRefs)
                    await $_getPrefetchedDataByColumns<
                      MedRow,
                      $MedsTable,
                      ReminderRow,
                      $RemindersTable
                    >(
                      currentTable: table,
                      referencedTable: $$MedsTableReferences
                          ._remindersRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$MedsTableReferences(db, table, p0).remindersRefs,
                      currentColumn: 'uid',
                      referencedColumn: 'med_uid',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$MedsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MedsTable,
      MedRow,
      $$MedsTableFilterComposer,
      $$MedsTableOrderingComposer,
      $$MedsTableAnnotationComposer,
      $$MedsTableCreateCompanionBuilder,
      $$MedsTableUpdateCompanionBuilder,
      (MedRow, $$MedsTableReferences),
      MedRow,
      PrefetchHooks Function({bool eventsRefs, bool remindersRefs})
    >;
typedef $$EventsTableCreateCompanionBuilder =
    EventCompanion Function({
      Value<int> id,
      Value<String?> date,
      Value<int?> quantity,
      Value<String?> reason,
      Value<String?> medUid,
    });
typedef $$EventsTableUpdateCompanionBuilder =
    EventCompanion Function({
      Value<int> id,
      Value<String?> date,
      Value<int?> quantity,
      Value<String?> reason,
      Value<String?> medUid,
    });

final class $$EventsTableReferences
    extends BaseReferences<_$AppDatabase, $EventsTable, EventRow> {
  $$EventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MedsTable _medUidTable(_$AppDatabase db) =>
      db.meds.createAlias('events__med_uid__meds__uid');

  $$MedsTableProcessedTableManager? get medUid {
    final $_column = $_itemColumn<String>('med_uid');
    if ($_column == null) return null;
    final manager = $$MedsTableTableManager(
      $_db,
      $_db.meds,
    ).filter((f) => f.uid.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_medUidTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$EventsTableFilterComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  $$MedsTableFilterComposer get medUid {
    final $$MedsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medUid,
      referencedTable: $db.meds,
      getReferencedColumn: (t) => t.uid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedsTableFilterComposer(
            $db: $db,
            $table: $db.meds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EventsTableOrderingComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  $$MedsTableOrderingComposer get medUid {
    final $$MedsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medUid,
      referencedTable: $db.meds,
      getReferencedColumn: (t) => t.uid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedsTableOrderingComposer(
            $db: $db,
            $table: $db.meds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  $$MedsTableAnnotationComposer get medUid {
    final $$MedsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medUid,
      referencedTable: $db.meds,
      getReferencedColumn: (t) => t.uid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedsTableAnnotationComposer(
            $db: $db,
            $table: $db.meds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventsTable,
          EventRow,
          $$EventsTableFilterComposer,
          $$EventsTableOrderingComposer,
          $$EventsTableAnnotationComposer,
          $$EventsTableCreateCompanionBuilder,
          $$EventsTableUpdateCompanionBuilder,
          (EventRow, $$EventsTableReferences),
          EventRow,
          PrefetchHooks Function({bool medUid})
        > {
  $$EventsTableTableManager(_$AppDatabase db, $EventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> date = const Value.absent(),
                Value<int?> quantity = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> medUid = const Value.absent(),
              }) => EventCompanion(
                id: id,
                date: date,
                quantity: quantity,
                reason: reason,
                medUid: medUid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> date = const Value.absent(),
                Value<int?> quantity = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> medUid = const Value.absent(),
              }) => EventCompanion.insert(
                id: id,
                date: date,
                quantity: quantity,
                reason: reason,
                medUid: medUid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EventsTable, EventRow>(table),
                  $$EventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({medUid = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (medUid) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.medUid,
                                referencedTable: $$EventsTableReferences
                                    ._medUidTable(db),
                                referencedColumn: $$EventsTableReferences
                                    ._medUidTable(db)
                                    .uid,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$EventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventsTable,
      EventRow,
      $$EventsTableFilterComposer,
      $$EventsTableOrderingComposer,
      $$EventsTableAnnotationComposer,
      $$EventsTableCreateCompanionBuilder,
      $$EventsTableUpdateCompanionBuilder,
      (EventRow, $$EventsTableReferences),
      EventRow,
      PrefetchHooks Function({bool medUid})
    >;
typedef $$MoodsTableCreateCompanionBuilder =
    MoodCompanion Function({
      Value<int> id,
      Value<int?> moodInt,
      Value<String?> mood,
      Value<String?> date,
    });
typedef $$MoodsTableUpdateCompanionBuilder =
    MoodCompanion Function({
      Value<int> id,
      Value<int?> moodInt,
      Value<String?> mood,
      Value<String?> date,
    });

class $$MoodsTableFilterComposer extends Composer<_$AppDatabase, $MoodsTable> {
  $$MoodsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get moodInt => $composableBuilder(
    column: $table.moodInt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mood => $composableBuilder(
    column: $table.mood,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MoodsTableOrderingComposer
    extends Composer<_$AppDatabase, $MoodsTable> {
  $$MoodsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get moodInt => $composableBuilder(
    column: $table.moodInt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mood => $composableBuilder(
    column: $table.mood,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MoodsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MoodsTable> {
  $$MoodsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get moodInt =>
      $composableBuilder(column: $table.moodInt, builder: (column) => column);

  GeneratedColumn<String> get mood =>
      $composableBuilder(column: $table.mood, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);
}

class $$MoodsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MoodsTable,
          MoodRow,
          $$MoodsTableFilterComposer,
          $$MoodsTableOrderingComposer,
          $$MoodsTableAnnotationComposer,
          $$MoodsTableCreateCompanionBuilder,
          $$MoodsTableUpdateCompanionBuilder,
          (MoodRow, BaseReferences<_$AppDatabase, $MoodsTable, MoodRow>),
          MoodRow,
          PrefetchHooks Function()
        > {
  $$MoodsTableTableManager(_$AppDatabase db, $MoodsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MoodsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MoodsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MoodsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> moodInt = const Value.absent(),
                Value<String?> mood = const Value.absent(),
                Value<String?> date = const Value.absent(),
              }) => MoodCompanion(
                id: id,
                moodInt: moodInt,
                mood: mood,
                date: date,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> moodInt = const Value.absent(),
                Value<String?> mood = const Value.absent(),
                Value<String?> date = const Value.absent(),
              }) => MoodCompanion.insert(
                id: id,
                moodInt: moodInt,
                mood: mood,
                date: date,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MoodsTable, MoodRow>(table),
                  BaseReferences<_$AppDatabase, $MoodsTable, MoodRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MoodsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MoodsTable,
      MoodRow,
      $$MoodsTableFilterComposer,
      $$MoodsTableOrderingComposer,
      $$MoodsTableAnnotationComposer,
      $$MoodsTableCreateCompanionBuilder,
      $$MoodsTableUpdateCompanionBuilder,
      (MoodRow, BaseReferences<_$AppDatabase, $MoodsTable, MoodRow>),
      MoodRow,
      PrefetchHooks Function()
    >;
typedef $$RemindersTableCreateCompanionBuilder =
    ReminderCompanion Function({
      Value<int> id,
      Value<int> enabled,
      Value<int> recurrent,
      Value<String?> time,
      Value<String?> days,
      Value<String?> medUid,
    });
typedef $$RemindersTableUpdateCompanionBuilder =
    ReminderCompanion Function({
      Value<int> id,
      Value<int> enabled,
      Value<int> recurrent,
      Value<String?> time,
      Value<String?> days,
      Value<String?> medUid,
    });

final class $$RemindersTableReferences
    extends BaseReferences<_$AppDatabase, $RemindersTable, ReminderRow> {
  $$RemindersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MedsTable _medUidTable(_$AppDatabase db) =>
      db.meds.createAlias('reminders__med_uid__meds__uid');

  $$MedsTableProcessedTableManager? get medUid {
    final $_column = $_itemColumn<String>('med_uid');
    if ($_column == null) return null;
    final manager = $$MedsTableTableManager(
      $_db,
      $_db.meds,
    ).filter((f) => f.uid.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_medUidTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RemindersTableFilterComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recurrent => $composableBuilder(
    column: $table.recurrent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get days => $composableBuilder(
    column: $table.days,
    builder: (column) => ColumnFilters(column),
  );

  $$MedsTableFilterComposer get medUid {
    final $$MedsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medUid,
      referencedTable: $db.meds,
      getReferencedColumn: (t) => t.uid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedsTableFilterComposer(
            $db: $db,
            $table: $db.meds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemindersTableOrderingComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recurrent => $composableBuilder(
    column: $table.recurrent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get days => $composableBuilder(
    column: $table.days,
    builder: (column) => ColumnOrderings(column),
  );

  $$MedsTableOrderingComposer get medUid {
    final $$MedsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medUid,
      referencedTable: $db.meds,
      getReferencedColumn: (t) => t.uid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedsTableOrderingComposer(
            $db: $db,
            $table: $db.meds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemindersTableAnnotationComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<int> get recurrent =>
      $composableBuilder(column: $table.recurrent, builder: (column) => column);

  GeneratedColumn<String> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get days =>
      $composableBuilder(column: $table.days, builder: (column) => column);

  $$MedsTableAnnotationComposer get medUid {
    final $$MedsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medUid,
      referencedTable: $db.meds,
      getReferencedColumn: (t) => t.uid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedsTableAnnotationComposer(
            $db: $db,
            $table: $db.meds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemindersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RemindersTable,
          ReminderRow,
          $$RemindersTableFilterComposer,
          $$RemindersTableOrderingComposer,
          $$RemindersTableAnnotationComposer,
          $$RemindersTableCreateCompanionBuilder,
          $$RemindersTableUpdateCompanionBuilder,
          (ReminderRow, $$RemindersTableReferences),
          ReminderRow,
          PrefetchHooks Function({bool medUid})
        > {
  $$RemindersTableTableManager(_$AppDatabase db, $RemindersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RemindersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RemindersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RemindersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> enabled = const Value.absent(),
                Value<int> recurrent = const Value.absent(),
                Value<String?> time = const Value.absent(),
                Value<String?> days = const Value.absent(),
                Value<String?> medUid = const Value.absent(),
              }) => ReminderCompanion(
                id: id,
                enabled: enabled,
                recurrent: recurrent,
                time: time,
                days: days,
                medUid: medUid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> enabled = const Value.absent(),
                Value<int> recurrent = const Value.absent(),
                Value<String?> time = const Value.absent(),
                Value<String?> days = const Value.absent(),
                Value<String?> medUid = const Value.absent(),
              }) => ReminderCompanion.insert(
                id: id,
                enabled: enabled,
                recurrent: recurrent,
                time: time,
                days: days,
                medUid: medUid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RemindersTable, ReminderRow>(table),
                  $$RemindersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({medUid = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (medUid) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.medUid,
                                referencedTable: $$RemindersTableReferences
                                    ._medUidTable(db),
                                referencedColumn: $$RemindersTableReferences
                                    ._medUidTable(db)
                                    .uid,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RemindersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RemindersTable,
      ReminderRow,
      $$RemindersTableFilterComposer,
      $$RemindersTableOrderingComposer,
      $$RemindersTableAnnotationComposer,
      $$RemindersTableCreateCompanionBuilder,
      $$RemindersTableUpdateCompanionBuilder,
      (ReminderRow, $$RemindersTableReferences),
      ReminderRow,
      PrefetchHooks Function({bool medUid})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$MedsTableTableManager get meds => $$MedsTableTableManager(_db, _db.meds);
  $$EventsTableTableManager get events =>
      $$EventsTableTableManager(_db, _db.events);
  $$MoodsTableTableManager get moods =>
      $$MoodsTableTableManager(_db, _db.moods);
  $$RemindersTableTableManager get reminders =>
      $$RemindersTableTableManager(_db, _db.reminders);
}
