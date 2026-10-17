// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ledger_database.dart';

// ignore_for_file: type=lint
class $DatasetMetaTable extends DatasetMeta
    with TableInfo<$DatasetMetaTable, DatasetMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DatasetMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _singletonMeta = const VerificationMeta(
    'singleton',
  );
  @override
  late final GeneratedColumn<int> singleton = GeneratedColumn<int>(
    'singleton',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _datasetIdMeta = const VerificationMeta(
    'datasetId',
  );
  @override
  late final GeneratedColumn<String> datasetId = GeneratedColumn<String>(
    'dataset_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _generationMeta = const VerificationMeta(
    'generation',
  );
  @override
  late final GeneratedColumn<int> generation = GeneratedColumn<int>(
    'generation',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta(
    'schemaVersion',
  );
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ledgerRevisionMeta = const VerificationMeta(
    'ledgerRevision',
  );
  @override
  late final GeneratedColumn<int> ledgerRevision = GeneratedColumn<int>(
    'ledger_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<int> createdAtUtc = GeneratedColumn<int>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    singleton,
    datasetId,
    generation,
    schemaVersion,
    ledgerRevision,
    createdAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dataset_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<DatasetMetaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('singleton')) {
      context.handle(
        _singletonMeta,
        singleton.isAcceptableOrUnknown(data['singleton']!, _singletonMeta),
      );
    }
    if (data.containsKey('dataset_id')) {
      context.handle(
        _datasetIdMeta,
        datasetId.isAcceptableOrUnknown(data['dataset_id']!, _datasetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_datasetIdMeta);
    }
    if (data.containsKey('generation')) {
      context.handle(
        _generationMeta,
        generation.isAcceptableOrUnknown(data['generation']!, _generationMeta),
      );
    } else if (isInserting) {
      context.missing(_generationMeta);
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(
          data['schema_version']!,
          _schemaVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_schemaVersionMeta);
    }
    if (data.containsKey('ledger_revision')) {
      context.handle(
        _ledgerRevisionMeta,
        ledgerRevision.isAcceptableOrUnknown(
          data['ledger_revision']!,
          _ledgerRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ledgerRevisionMeta);
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {singleton};
  @override
  DatasetMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DatasetMetaRow(
      singleton: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}singleton'],
      )!,
      datasetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dataset_id'],
      )!,
      generation: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}generation'],
      )!,
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
      ledgerRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ledger_revision'],
      )!,
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_utc'],
      )!,
    );
  }

  @override
  $DatasetMetaTable createAlias(String alias) {
    return $DatasetMetaTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class DatasetMetaRow extends DataClass implements Insertable<DatasetMetaRow> {
  final int singleton;
  final String datasetId;
  final int generation;
  final int schemaVersion;
  final int ledgerRevision;
  final int createdAtUtc;
  const DatasetMetaRow({
    required this.singleton,
    required this.datasetId,
    required this.generation,
    required this.schemaVersion,
    required this.ledgerRevision,
    required this.createdAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['singleton'] = Variable<int>(singleton);
    map['dataset_id'] = Variable<String>(datasetId);
    map['generation'] = Variable<int>(generation);
    map['schema_version'] = Variable<int>(schemaVersion);
    map['ledger_revision'] = Variable<int>(ledgerRevision);
    map['created_at_utc'] = Variable<int>(createdAtUtc);
    return map;
  }

  DatasetMetaCompanion toCompanion(bool nullToAbsent) {
    return DatasetMetaCompanion(
      singleton: Value(singleton),
      datasetId: Value(datasetId),
      generation: Value(generation),
      schemaVersion: Value(schemaVersion),
      ledgerRevision: Value(ledgerRevision),
      createdAtUtc: Value(createdAtUtc),
    );
  }

  factory DatasetMetaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DatasetMetaRow(
      singleton: serializer.fromJson<int>(json['singleton']),
      datasetId: serializer.fromJson<String>(json['datasetId']),
      generation: serializer.fromJson<int>(json['generation']),
      schemaVersion: serializer.fromJson<int>(json['schemaVersion']),
      ledgerRevision: serializer.fromJson<int>(json['ledgerRevision']),
      createdAtUtc: serializer.fromJson<int>(json['createdAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'singleton': serializer.toJson<int>(singleton),
      'datasetId': serializer.toJson<String>(datasetId),
      'generation': serializer.toJson<int>(generation),
      'schemaVersion': serializer.toJson<int>(schemaVersion),
      'ledgerRevision': serializer.toJson<int>(ledgerRevision),
      'createdAtUtc': serializer.toJson<int>(createdAtUtc),
    };
  }

  DatasetMetaRow copyWith({
    int? singleton,
    String? datasetId,
    int? generation,
    int? schemaVersion,
    int? ledgerRevision,
    int? createdAtUtc,
  }) => DatasetMetaRow(
    singleton: singleton ?? this.singleton,
    datasetId: datasetId ?? this.datasetId,
    generation: generation ?? this.generation,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    ledgerRevision: ledgerRevision ?? this.ledgerRevision,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
  );
  DatasetMetaRow copyWithCompanion(DatasetMetaCompanion data) {
    return DatasetMetaRow(
      singleton: data.singleton.present ? data.singleton.value : this.singleton,
      datasetId: data.datasetId.present ? data.datasetId.value : this.datasetId,
      generation: data.generation.present
          ? data.generation.value
          : this.generation,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
      ledgerRevision: data.ledgerRevision.present
          ? data.ledgerRevision.value
          : this.ledgerRevision,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DatasetMetaRow(')
          ..write('singleton: $singleton, ')
          ..write('datasetId: $datasetId, ')
          ..write('generation: $generation, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('ledgerRevision: $ledgerRevision, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    singleton,
    datasetId,
    generation,
    schemaVersion,
    ledgerRevision,
    createdAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DatasetMetaRow &&
          other.singleton == this.singleton &&
          other.datasetId == this.datasetId &&
          other.generation == this.generation &&
          other.schemaVersion == this.schemaVersion &&
          other.ledgerRevision == this.ledgerRevision &&
          other.createdAtUtc == this.createdAtUtc);
}

class DatasetMetaCompanion extends UpdateCompanion<DatasetMetaRow> {
  final Value<int> singleton;
  final Value<String> datasetId;
  final Value<int> generation;
  final Value<int> schemaVersion;
  final Value<int> ledgerRevision;
  final Value<int> createdAtUtc;
  const DatasetMetaCompanion({
    this.singleton = const Value.absent(),
    this.datasetId = const Value.absent(),
    this.generation = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.ledgerRevision = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
  });
  DatasetMetaCompanion.insert({
    this.singleton = const Value.absent(),
    required String datasetId,
    required int generation,
    required int schemaVersion,
    required int ledgerRevision,
    required int createdAtUtc,
  }) : datasetId = Value(datasetId),
       generation = Value(generation),
       schemaVersion = Value(schemaVersion),
       ledgerRevision = Value(ledgerRevision),
       createdAtUtc = Value(createdAtUtc);
  static Insertable<DatasetMetaRow> custom({
    Expression<int>? singleton,
    Expression<String>? datasetId,
    Expression<int>? generation,
    Expression<int>? schemaVersion,
    Expression<int>? ledgerRevision,
    Expression<int>? createdAtUtc,
  }) {
    return RawValuesInsertable({
      if (singleton != null) 'singleton': singleton,
      if (datasetId != null) 'dataset_id': datasetId,
      if (generation != null) 'generation': generation,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (ledgerRevision != null) 'ledger_revision': ledgerRevision,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
    });
  }

  DatasetMetaCompanion copyWith({
    Value<int>? singleton,
    Value<String>? datasetId,
    Value<int>? generation,
    Value<int>? schemaVersion,
    Value<int>? ledgerRevision,
    Value<int>? createdAtUtc,
  }) {
    return DatasetMetaCompanion(
      singleton: singleton ?? this.singleton,
      datasetId: datasetId ?? this.datasetId,
      generation: generation ?? this.generation,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      ledgerRevision: ledgerRevision ?? this.ledgerRevision,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (singleton.present) {
      map['singleton'] = Variable<int>(singleton.value);
    }
    if (datasetId.present) {
      map['dataset_id'] = Variable<String>(datasetId.value);
    }
    if (generation.present) {
      map['generation'] = Variable<int>(generation.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (ledgerRevision.present) {
      map['ledger_revision'] = Variable<int>(ledgerRevision.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<int>(createdAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DatasetMetaCompanion(')
          ..write('singleton: $singleton, ')
          ..write('datasetId: $datasetId, ')
          ..write('generation: $generation, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('ledgerRevision: $ledgerRevision, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }
}

class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
  );
  static const VerificationMeta _investmentSubtypeMeta = const VerificationMeta(
    'investmentSubtype',
  );
  @override
  late final GeneratedColumn<String> investmentSubtype =
      GeneratedColumn<String>(
        'investment_subtype',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _tickerLabelMeta = const VerificationMeta(
    'tickerLabel',
  );
  @override
  late final GeneratedColumn<String> tickerLabel = GeneratedColumn<String>(
    'ticker_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currentRevisionMeta = const VerificationMeta(
    'currentRevision',
  );
  @override
  late final GeneratedColumn<int> currentRevision = GeneratedColumn<int>(
    'current_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    currency,
    archived,
    investmentSubtype,
    tickerLabel,
    currentRevision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    } else if (isInserting) {
      context.missing(_archivedMeta);
    }
    if (data.containsKey('investment_subtype')) {
      context.handle(
        _investmentSubtypeMeta,
        investmentSubtype.isAcceptableOrUnknown(
          data['investment_subtype']!,
          _investmentSubtypeMeta,
        ),
      );
    }
    if (data.containsKey('ticker_label')) {
      context.handle(
        _tickerLabelMeta,
        tickerLabel.isAcceptableOrUnknown(
          data['ticker_label']!,
          _tickerLabelMeta,
        ),
      );
    }
    if (data.containsKey('current_revision')) {
      context.handle(
        _currentRevisionMeta,
        currentRevision.isAcceptableOrUnknown(
          data['current_revision']!,
          _currentRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currentRevisionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      investmentSubtype: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}investment_subtype'],
      ),
      tickerLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ticker_label'],
      ),
      currentRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_revision'],
      )!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String id;
  final String name;
  final String type;
  final String currency;
  final bool archived;
  final String? investmentSubtype;
  final String? tickerLabel;
  final int currentRevision;
  const AccountRow({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.archived,
    this.investmentSubtype,
    this.tickerLabel,
    required this.currentRevision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['currency'] = Variable<String>(currency);
    map['archived'] = Variable<bool>(archived);
    if (!nullToAbsent || investmentSubtype != null) {
      map['investment_subtype'] = Variable<String>(investmentSubtype);
    }
    if (!nullToAbsent || tickerLabel != null) {
      map['ticker_label'] = Variable<String>(tickerLabel);
    }
    map['current_revision'] = Variable<int>(currentRevision);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      currency: Value(currency),
      archived: Value(archived),
      investmentSubtype: investmentSubtype == null && nullToAbsent
          ? const Value.absent()
          : Value(investmentSubtype),
      tickerLabel: tickerLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(tickerLabel),
      currentRevision: Value(currentRevision),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      currency: serializer.fromJson<String>(json['currency']),
      archived: serializer.fromJson<bool>(json['archived']),
      investmentSubtype: serializer.fromJson<String?>(
        json['investmentSubtype'],
      ),
      tickerLabel: serializer.fromJson<String?>(json['tickerLabel']),
      currentRevision: serializer.fromJson<int>(json['currentRevision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'currency': serializer.toJson<String>(currency),
      'archived': serializer.toJson<bool>(archived),
      'investmentSubtype': serializer.toJson<String?>(investmentSubtype),
      'tickerLabel': serializer.toJson<String?>(tickerLabel),
      'currentRevision': serializer.toJson<int>(currentRevision),
    };
  }

  AccountRow copyWith({
    String? id,
    String? name,
    String? type,
    String? currency,
    bool? archived,
    Value<String?> investmentSubtype = const Value.absent(),
    Value<String?> tickerLabel = const Value.absent(),
    int? currentRevision,
  }) => AccountRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    currency: currency ?? this.currency,
    archived: archived ?? this.archived,
    investmentSubtype: investmentSubtype.present
        ? investmentSubtype.value
        : this.investmentSubtype,
    tickerLabel: tickerLabel.present ? tickerLabel.value : this.tickerLabel,
    currentRevision: currentRevision ?? this.currentRevision,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      currency: data.currency.present ? data.currency.value : this.currency,
      archived: data.archived.present ? data.archived.value : this.archived,
      investmentSubtype: data.investmentSubtype.present
          ? data.investmentSubtype.value
          : this.investmentSubtype,
      tickerLabel: data.tickerLabel.present
          ? data.tickerLabel.value
          : this.tickerLabel,
      currentRevision: data.currentRevision.present
          ? data.currentRevision.value
          : this.currentRevision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('currency: $currency, ')
          ..write('archived: $archived, ')
          ..write('investmentSubtype: $investmentSubtype, ')
          ..write('tickerLabel: $tickerLabel, ')
          ..write('currentRevision: $currentRevision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    currency,
    archived,
    investmentSubtype,
    tickerLabel,
    currentRevision,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.currency == this.currency &&
          other.archived == this.archived &&
          other.investmentSubtype == this.investmentSubtype &&
          other.tickerLabel == this.tickerLabel &&
          other.currentRevision == this.currentRevision);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> type;
  final Value<String> currency;
  final Value<bool> archived;
  final Value<String?> investmentSubtype;
  final Value<String?> tickerLabel;
  final Value<int> currentRevision;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.currency = const Value.absent(),
    this.archived = const Value.absent(),
    this.investmentSubtype = const Value.absent(),
    this.tickerLabel = const Value.absent(),
    this.currentRevision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String name,
    required String type,
    required String currency,
    required bool archived,
    this.investmentSubtype = const Value.absent(),
    this.tickerLabel = const Value.absent(),
    required int currentRevision,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       type = Value(type),
       currency = Value(currency),
       archived = Value(archived),
       currentRevision = Value(currentRevision);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? currency,
    Expression<bool>? archived,
    Expression<String>? investmentSubtype,
    Expression<String>? tickerLabel,
    Expression<int>? currentRevision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (currency != null) 'currency': currency,
      if (archived != null) 'archived': archived,
      if (investmentSubtype != null) 'investment_subtype': investmentSubtype,
      if (tickerLabel != null) 'ticker_label': tickerLabel,
      if (currentRevision != null) 'current_revision': currentRevision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? type,
    Value<String>? currency,
    Value<bool>? archived,
    Value<String?>? investmentSubtype,
    Value<String?>? tickerLabel,
    Value<int>? currentRevision,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      currency: currency ?? this.currency,
      archived: archived ?? this.archived,
      investmentSubtype: investmentSubtype ?? this.investmentSubtype,
      tickerLabel: tickerLabel ?? this.tickerLabel,
      currentRevision: currentRevision ?? this.currentRevision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (investmentSubtype.present) {
      map['investment_subtype'] = Variable<String>(investmentSubtype.value);
    }
    if (tickerLabel.present) {
      map['ticker_label'] = Variable<String>(tickerLabel.value);
    }
    if (currentRevision.present) {
      map['current_revision'] = Variable<int>(currentRevision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('currency: $currency, ')
          ..write('archived: $archived, ')
          ..write('investmentSubtype: $investmentSubtype, ')
          ..write('tickerLabel: $tickerLabel, ')
          ..write('currentRevision: $currentRevision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CommandReceiptsTable extends CommandReceipts
    with TableInfo<$CommandReceiptsTable, CommandReceiptRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CommandReceiptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _commandIdMeta = const VerificationMeta(
    'commandId',
  );
  @override
  late final GeneratedColumn<String> commandId = GeneratedColumn<String>(
    'command_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadDigestMeta = const VerificationMeta(
    'payloadDigest',
  );
  @override
  late final GeneratedColumn<String> payloadDigest = GeneratedColumn<String>(
    'payload_digest',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultingRevisionMeta = const VerificationMeta(
    'resultingRevision',
  );
  @override
  late final GeneratedColumn<int> resultingRevision = GeneratedColumn<int>(
    'resulting_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _committedAtUtcMeta = const VerificationMeta(
    'committedAtUtc',
  );
  @override
  late final GeneratedColumn<int> committedAtUtc = GeneratedColumn<int>(
    'committed_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    commandId,
    kind,
    payloadDigest,
    resultingRevision,
    committedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'command_receipts';
  @override
  VerificationContext validateIntegrity(
    Insertable<CommandReceiptRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('command_id')) {
      context.handle(
        _commandIdMeta,
        commandId.isAcceptableOrUnknown(data['command_id']!, _commandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('payload_digest')) {
      context.handle(
        _payloadDigestMeta,
        payloadDigest.isAcceptableOrUnknown(
          data['payload_digest']!,
          _payloadDigestMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadDigestMeta);
    }
    if (data.containsKey('resulting_revision')) {
      context.handle(
        _resultingRevisionMeta,
        resultingRevision.isAcceptableOrUnknown(
          data['resulting_revision']!,
          _resultingRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_resultingRevisionMeta);
    }
    if (data.containsKey('committed_at_utc')) {
      context.handle(
        _committedAtUtcMeta,
        committedAtUtc.isAcceptableOrUnknown(
          data['committed_at_utc']!,
          _committedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_committedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {commandId};
  @override
  CommandReceiptRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CommandReceiptRow(
      commandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      payloadDigest: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_digest'],
      )!,
      resultingRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resulting_revision'],
      )!,
      committedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}committed_at_utc'],
      )!,
    );
  }

  @override
  $CommandReceiptsTable createAlias(String alias) {
    return $CommandReceiptsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class CommandReceiptRow extends DataClass
    implements Insertable<CommandReceiptRow> {
  final String commandId;
  final String kind;
  final String payloadDigest;
  final int resultingRevision;
  final int committedAtUtc;
  const CommandReceiptRow({
    required this.commandId,
    required this.kind,
    required this.payloadDigest,
    required this.resultingRevision,
    required this.committedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['command_id'] = Variable<String>(commandId);
    map['kind'] = Variable<String>(kind);
    map['payload_digest'] = Variable<String>(payloadDigest);
    map['resulting_revision'] = Variable<int>(resultingRevision);
    map['committed_at_utc'] = Variable<int>(committedAtUtc);
    return map;
  }

  CommandReceiptsCompanion toCompanion(bool nullToAbsent) {
    return CommandReceiptsCompanion(
      commandId: Value(commandId),
      kind: Value(kind),
      payloadDigest: Value(payloadDigest),
      resultingRevision: Value(resultingRevision),
      committedAtUtc: Value(committedAtUtc),
    );
  }

  factory CommandReceiptRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CommandReceiptRow(
      commandId: serializer.fromJson<String>(json['commandId']),
      kind: serializer.fromJson<String>(json['kind']),
      payloadDigest: serializer.fromJson<String>(json['payloadDigest']),
      resultingRevision: serializer.fromJson<int>(json['resultingRevision']),
      committedAtUtc: serializer.fromJson<int>(json['committedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'commandId': serializer.toJson<String>(commandId),
      'kind': serializer.toJson<String>(kind),
      'payloadDigest': serializer.toJson<String>(payloadDigest),
      'resultingRevision': serializer.toJson<int>(resultingRevision),
      'committedAtUtc': serializer.toJson<int>(committedAtUtc),
    };
  }

  CommandReceiptRow copyWith({
    String? commandId,
    String? kind,
    String? payloadDigest,
    int? resultingRevision,
    int? committedAtUtc,
  }) => CommandReceiptRow(
    commandId: commandId ?? this.commandId,
    kind: kind ?? this.kind,
    payloadDigest: payloadDigest ?? this.payloadDigest,
    resultingRevision: resultingRevision ?? this.resultingRevision,
    committedAtUtc: committedAtUtc ?? this.committedAtUtc,
  );
  CommandReceiptRow copyWithCompanion(CommandReceiptsCompanion data) {
    return CommandReceiptRow(
      commandId: data.commandId.present ? data.commandId.value : this.commandId,
      kind: data.kind.present ? data.kind.value : this.kind,
      payloadDigest: data.payloadDigest.present
          ? data.payloadDigest.value
          : this.payloadDigest,
      resultingRevision: data.resultingRevision.present
          ? data.resultingRevision.value
          : this.resultingRevision,
      committedAtUtc: data.committedAtUtc.present
          ? data.committedAtUtc.value
          : this.committedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CommandReceiptRow(')
          ..write('commandId: $commandId, ')
          ..write('kind: $kind, ')
          ..write('payloadDigest: $payloadDigest, ')
          ..write('resultingRevision: $resultingRevision, ')
          ..write('committedAtUtc: $committedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    commandId,
    kind,
    payloadDigest,
    resultingRevision,
    committedAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CommandReceiptRow &&
          other.commandId == this.commandId &&
          other.kind == this.kind &&
          other.payloadDigest == this.payloadDigest &&
          other.resultingRevision == this.resultingRevision &&
          other.committedAtUtc == this.committedAtUtc);
}

class CommandReceiptsCompanion extends UpdateCompanion<CommandReceiptRow> {
  final Value<String> commandId;
  final Value<String> kind;
  final Value<String> payloadDigest;
  final Value<int> resultingRevision;
  final Value<int> committedAtUtc;
  final Value<int> rowid;
  const CommandReceiptsCompanion({
    this.commandId = const Value.absent(),
    this.kind = const Value.absent(),
    this.payloadDigest = const Value.absent(),
    this.resultingRevision = const Value.absent(),
    this.committedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CommandReceiptsCompanion.insert({
    required String commandId,
    required String kind,
    required String payloadDigest,
    required int resultingRevision,
    required int committedAtUtc,
    this.rowid = const Value.absent(),
  }) : commandId = Value(commandId),
       kind = Value(kind),
       payloadDigest = Value(payloadDigest),
       resultingRevision = Value(resultingRevision),
       committedAtUtc = Value(committedAtUtc);
  static Insertable<CommandReceiptRow> custom({
    Expression<String>? commandId,
    Expression<String>? kind,
    Expression<String>? payloadDigest,
    Expression<int>? resultingRevision,
    Expression<int>? committedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (commandId != null) 'command_id': commandId,
      if (kind != null) 'kind': kind,
      if (payloadDigest != null) 'payload_digest': payloadDigest,
      if (resultingRevision != null) 'resulting_revision': resultingRevision,
      if (committedAtUtc != null) 'committed_at_utc': committedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CommandReceiptsCompanion copyWith({
    Value<String>? commandId,
    Value<String>? kind,
    Value<String>? payloadDigest,
    Value<int>? resultingRevision,
    Value<int>? committedAtUtc,
    Value<int>? rowid,
  }) {
    return CommandReceiptsCompanion(
      commandId: commandId ?? this.commandId,
      kind: kind ?? this.kind,
      payloadDigest: payloadDigest ?? this.payloadDigest,
      resultingRevision: resultingRevision ?? this.resultingRevision,
      committedAtUtc: committedAtUtc ?? this.committedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (commandId.present) {
      map['command_id'] = Variable<String>(commandId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (payloadDigest.present) {
      map['payload_digest'] = Variable<String>(payloadDigest.value);
    }
    if (resultingRevision.present) {
      map['resulting_revision'] = Variable<int>(resultingRevision.value);
    }
    if (committedAtUtc.present) {
      map['committed_at_utc'] = Variable<int>(committedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CommandReceiptsCompanion(')
          ..write('commandId: $commandId, ')
          ..write('kind: $kind, ')
          ..write('payloadDigest: $payloadDigest, ')
          ..write('resultingRevision: $resultingRevision, ')
          ..write('committedAtUtc: $committedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccountRevisionsTable extends AccountRevisions
    with TableInfo<$AccountRevisionsTable, AccountRevisionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountRevisionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previousRevisionMeta = const VerificationMeta(
    'previousRevision',
  );
  @override
  late final GeneratedColumn<int> previousRevision = GeneratedColumn<int>(
    'previous_revision',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _commandIdMeta = const VerificationMeta(
    'commandId',
  );
  @override
  late final GeneratedColumn<String> commandId = GeneratedColumn<String>(
    'command_id',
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
  );
  static const VerificationMeta _investmentSubtypeMeta = const VerificationMeta(
    'investmentSubtype',
  );
  @override
  late final GeneratedColumn<String> investmentSubtype =
      GeneratedColumn<String>(
        'investment_subtype',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _tickerLabelMeta = const VerificationMeta(
    'tickerLabel',
  );
  @override
  late final GeneratedColumn<String> tickerLabel = GeneratedColumn<String>(
    'ticker_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
  static const VerificationMeta _recordedAtUtcMeta = const VerificationMeta(
    'recordedAtUtc',
  );
  @override
  late final GeneratedColumn<int> recordedAtUtc = GeneratedColumn<int>(
    'recorded_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    revision,
    previousRevision,
    commandId,
    name,
    type,
    currency,
    archived,
    investmentSubtype,
    tickerLabel,
    reason,
    recordedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'account_revisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRevisionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('previous_revision')) {
      context.handle(
        _previousRevisionMeta,
        previousRevision.isAcceptableOrUnknown(
          data['previous_revision']!,
          _previousRevisionMeta,
        ),
      );
    }
    if (data.containsKey('command_id')) {
      context.handle(
        _commandIdMeta,
        commandId.isAcceptableOrUnknown(data['command_id']!, _commandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    } else if (isInserting) {
      context.missing(_archivedMeta);
    }
    if (data.containsKey('investment_subtype')) {
      context.handle(
        _investmentSubtypeMeta,
        investmentSubtype.isAcceptableOrUnknown(
          data['investment_subtype']!,
          _investmentSubtypeMeta,
        ),
      );
    }
    if (data.containsKey('ticker_label')) {
      context.handle(
        _tickerLabelMeta,
        tickerLabel.isAcceptableOrUnknown(
          data['ticker_label']!,
          _tickerLabelMeta,
        ),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('recorded_at_utc')) {
      context.handle(
        _recordedAtUtcMeta,
        recordedAtUtc.isAcceptableOrUnknown(
          data['recorded_at_utc']!,
          _recordedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, revision};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {commandId, accountId},
  ];
  @override
  AccountRevisionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRevisionRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      previousRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}previous_revision'],
      ),
      commandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      investmentSubtype: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}investment_subtype'],
      ),
      tickerLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ticker_label'],
      ),
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      recordedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_utc'],
      )!,
    );
  }

  @override
  $AccountRevisionsTable createAlias(String alias) {
    return $AccountRevisionsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class AccountRevisionRow extends DataClass
    implements Insertable<AccountRevisionRow> {
  final String accountId;
  final int revision;
  final int? previousRevision;
  final String commandId;
  final String name;
  final String type;
  final String currency;
  final bool archived;
  final String? investmentSubtype;
  final String? tickerLabel;
  final String? reason;
  final int recordedAtUtc;
  const AccountRevisionRow({
    required this.accountId,
    required this.revision,
    this.previousRevision,
    required this.commandId,
    required this.name,
    required this.type,
    required this.currency,
    required this.archived,
    this.investmentSubtype,
    this.tickerLabel,
    this.reason,
    required this.recordedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || previousRevision != null) {
      map['previous_revision'] = Variable<int>(previousRevision);
    }
    map['command_id'] = Variable<String>(commandId);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['currency'] = Variable<String>(currency);
    map['archived'] = Variable<bool>(archived);
    if (!nullToAbsent || investmentSubtype != null) {
      map['investment_subtype'] = Variable<String>(investmentSubtype);
    }
    if (!nullToAbsent || tickerLabel != null) {
      map['ticker_label'] = Variable<String>(tickerLabel);
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    map['recorded_at_utc'] = Variable<int>(recordedAtUtc);
    return map;
  }

  AccountRevisionsCompanion toCompanion(bool nullToAbsent) {
    return AccountRevisionsCompanion(
      accountId: Value(accountId),
      revision: Value(revision),
      previousRevision: previousRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(previousRevision),
      commandId: Value(commandId),
      name: Value(name),
      type: Value(type),
      currency: Value(currency),
      archived: Value(archived),
      investmentSubtype: investmentSubtype == null && nullToAbsent
          ? const Value.absent()
          : Value(investmentSubtype),
      tickerLabel: tickerLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(tickerLabel),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      recordedAtUtc: Value(recordedAtUtc),
    );
  }

  factory AccountRevisionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRevisionRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      revision: serializer.fromJson<int>(json['revision']),
      previousRevision: serializer.fromJson<int?>(json['previousRevision']),
      commandId: serializer.fromJson<String>(json['commandId']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      currency: serializer.fromJson<String>(json['currency']),
      archived: serializer.fromJson<bool>(json['archived']),
      investmentSubtype: serializer.fromJson<String?>(
        json['investmentSubtype'],
      ),
      tickerLabel: serializer.fromJson<String?>(json['tickerLabel']),
      reason: serializer.fromJson<String?>(json['reason']),
      recordedAtUtc: serializer.fromJson<int>(json['recordedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'revision': serializer.toJson<int>(revision),
      'previousRevision': serializer.toJson<int?>(previousRevision),
      'commandId': serializer.toJson<String>(commandId),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'currency': serializer.toJson<String>(currency),
      'archived': serializer.toJson<bool>(archived),
      'investmentSubtype': serializer.toJson<String?>(investmentSubtype),
      'tickerLabel': serializer.toJson<String?>(tickerLabel),
      'reason': serializer.toJson<String?>(reason),
      'recordedAtUtc': serializer.toJson<int>(recordedAtUtc),
    };
  }

  AccountRevisionRow copyWith({
    String? accountId,
    int? revision,
    Value<int?> previousRevision = const Value.absent(),
    String? commandId,
    String? name,
    String? type,
    String? currency,
    bool? archived,
    Value<String?> investmentSubtype = const Value.absent(),
    Value<String?> tickerLabel = const Value.absent(),
    Value<String?> reason = const Value.absent(),
    int? recordedAtUtc,
  }) => AccountRevisionRow(
    accountId: accountId ?? this.accountId,
    revision: revision ?? this.revision,
    previousRevision: previousRevision.present
        ? previousRevision.value
        : this.previousRevision,
    commandId: commandId ?? this.commandId,
    name: name ?? this.name,
    type: type ?? this.type,
    currency: currency ?? this.currency,
    archived: archived ?? this.archived,
    investmentSubtype: investmentSubtype.present
        ? investmentSubtype.value
        : this.investmentSubtype,
    tickerLabel: tickerLabel.present ? tickerLabel.value : this.tickerLabel,
    reason: reason.present ? reason.value : this.reason,
    recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
  );
  AccountRevisionRow copyWithCompanion(AccountRevisionsCompanion data) {
    return AccountRevisionRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      revision: data.revision.present ? data.revision.value : this.revision,
      previousRevision: data.previousRevision.present
          ? data.previousRevision.value
          : this.previousRevision,
      commandId: data.commandId.present ? data.commandId.value : this.commandId,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      currency: data.currency.present ? data.currency.value : this.currency,
      archived: data.archived.present ? data.archived.value : this.archived,
      investmentSubtype: data.investmentSubtype.present
          ? data.investmentSubtype.value
          : this.investmentSubtype,
      tickerLabel: data.tickerLabel.present
          ? data.tickerLabel.value
          : this.tickerLabel,
      reason: data.reason.present ? data.reason.value : this.reason,
      recordedAtUtc: data.recordedAtUtc.present
          ? data.recordedAtUtc.value
          : this.recordedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRevisionRow(')
          ..write('accountId: $accountId, ')
          ..write('revision: $revision, ')
          ..write('previousRevision: $previousRevision, ')
          ..write('commandId: $commandId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('currency: $currency, ')
          ..write('archived: $archived, ')
          ..write('investmentSubtype: $investmentSubtype, ')
          ..write('tickerLabel: $tickerLabel, ')
          ..write('reason: $reason, ')
          ..write('recordedAtUtc: $recordedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    revision,
    previousRevision,
    commandId,
    name,
    type,
    currency,
    archived,
    investmentSubtype,
    tickerLabel,
    reason,
    recordedAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRevisionRow &&
          other.accountId == this.accountId &&
          other.revision == this.revision &&
          other.previousRevision == this.previousRevision &&
          other.commandId == this.commandId &&
          other.name == this.name &&
          other.type == this.type &&
          other.currency == this.currency &&
          other.archived == this.archived &&
          other.investmentSubtype == this.investmentSubtype &&
          other.tickerLabel == this.tickerLabel &&
          other.reason == this.reason &&
          other.recordedAtUtc == this.recordedAtUtc);
}

class AccountRevisionsCompanion extends UpdateCompanion<AccountRevisionRow> {
  final Value<String> accountId;
  final Value<int> revision;
  final Value<int?> previousRevision;
  final Value<String> commandId;
  final Value<String> name;
  final Value<String> type;
  final Value<String> currency;
  final Value<bool> archived;
  final Value<String?> investmentSubtype;
  final Value<String?> tickerLabel;
  final Value<String?> reason;
  final Value<int> recordedAtUtc;
  final Value<int> rowid;
  const AccountRevisionsCompanion({
    this.accountId = const Value.absent(),
    this.revision = const Value.absent(),
    this.previousRevision = const Value.absent(),
    this.commandId = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.currency = const Value.absent(),
    this.archived = const Value.absent(),
    this.investmentSubtype = const Value.absent(),
    this.tickerLabel = const Value.absent(),
    this.reason = const Value.absent(),
    this.recordedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountRevisionsCompanion.insert({
    required String accountId,
    required int revision,
    this.previousRevision = const Value.absent(),
    required String commandId,
    required String name,
    required String type,
    required String currency,
    required bool archived,
    this.investmentSubtype = const Value.absent(),
    this.tickerLabel = const Value.absent(),
    this.reason = const Value.absent(),
    required int recordedAtUtc,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       revision = Value(revision),
       commandId = Value(commandId),
       name = Value(name),
       type = Value(type),
       currency = Value(currency),
       archived = Value(archived),
       recordedAtUtc = Value(recordedAtUtc);
  static Insertable<AccountRevisionRow> custom({
    Expression<String>? accountId,
    Expression<int>? revision,
    Expression<int>? previousRevision,
    Expression<String>? commandId,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? currency,
    Expression<bool>? archived,
    Expression<String>? investmentSubtype,
    Expression<String>? tickerLabel,
    Expression<String>? reason,
    Expression<int>? recordedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (revision != null) 'revision': revision,
      if (previousRevision != null) 'previous_revision': previousRevision,
      if (commandId != null) 'command_id': commandId,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (currency != null) 'currency': currency,
      if (archived != null) 'archived': archived,
      if (investmentSubtype != null) 'investment_subtype': investmentSubtype,
      if (tickerLabel != null) 'ticker_label': tickerLabel,
      if (reason != null) 'reason': reason,
      if (recordedAtUtc != null) 'recorded_at_utc': recordedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountRevisionsCompanion copyWith({
    Value<String>? accountId,
    Value<int>? revision,
    Value<int?>? previousRevision,
    Value<String>? commandId,
    Value<String>? name,
    Value<String>? type,
    Value<String>? currency,
    Value<bool>? archived,
    Value<String?>? investmentSubtype,
    Value<String?>? tickerLabel,
    Value<String?>? reason,
    Value<int>? recordedAtUtc,
    Value<int>? rowid,
  }) {
    return AccountRevisionsCompanion(
      accountId: accountId ?? this.accountId,
      revision: revision ?? this.revision,
      previousRevision: previousRevision ?? this.previousRevision,
      commandId: commandId ?? this.commandId,
      name: name ?? this.name,
      type: type ?? this.type,
      currency: currency ?? this.currency,
      archived: archived ?? this.archived,
      investmentSubtype: investmentSubtype ?? this.investmentSubtype,
      tickerLabel: tickerLabel ?? this.tickerLabel,
      reason: reason ?? this.reason,
      recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (previousRevision.present) {
      map['previous_revision'] = Variable<int>(previousRevision.value);
    }
    if (commandId.present) {
      map['command_id'] = Variable<String>(commandId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (investmentSubtype.present) {
      map['investment_subtype'] = Variable<String>(investmentSubtype.value);
    }
    if (tickerLabel.present) {
      map['ticker_label'] = Variable<String>(tickerLabel.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (recordedAtUtc.present) {
      map['recorded_at_utc'] = Variable<int>(recordedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountRevisionsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('revision: $revision, ')
          ..write('previousRevision: $previousRevision, ')
          ..write('commandId: $commandId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('currency: $currency, ')
          ..write('archived: $archived, ')
          ..write('investmentSubtype: $investmentSubtype, ')
          ..write('tickerLabel: $tickerLabel, ')
          ..write('reason: $reason, ')
          ..write('recordedAtUtc: $recordedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OperationsTable extends Operations
    with TableInfo<$OperationsTable, OperationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currentRevisionMeta = const VerificationMeta(
    'currentRevision',
  );
  @override
  late final GeneratedColumn<int> currentRevision = GeneratedColumn<int>(
    'current_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, currentRevision];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<OperationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('current_revision')) {
      context.handle(
        _currentRevisionMeta,
        currentRevision.isAcceptableOrUnknown(
          data['current_revision']!,
          _currentRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currentRevisionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OperationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OperationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      currentRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_revision'],
      )!,
    );
  }

  @override
  $OperationsTable createAlias(String alias) {
    return $OperationsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class OperationRow extends DataClass implements Insertable<OperationRow> {
  final String id;
  final int currentRevision;
  const OperationRow({required this.id, required this.currentRevision});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['current_revision'] = Variable<int>(currentRevision);
    return map;
  }

  OperationsCompanion toCompanion(bool nullToAbsent) {
    return OperationsCompanion(
      id: Value(id),
      currentRevision: Value(currentRevision),
    );
  }

  factory OperationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OperationRow(
      id: serializer.fromJson<String>(json['id']),
      currentRevision: serializer.fromJson<int>(json['currentRevision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'currentRevision': serializer.toJson<int>(currentRevision),
    };
  }

  OperationRow copyWith({String? id, int? currentRevision}) => OperationRow(
    id: id ?? this.id,
    currentRevision: currentRevision ?? this.currentRevision,
  );
  OperationRow copyWithCompanion(OperationsCompanion data) {
    return OperationRow(
      id: data.id.present ? data.id.value : this.id,
      currentRevision: data.currentRevision.present
          ? data.currentRevision.value
          : this.currentRevision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OperationRow(')
          ..write('id: $id, ')
          ..write('currentRevision: $currentRevision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, currentRevision);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OperationRow &&
          other.id == this.id &&
          other.currentRevision == this.currentRevision);
}

class OperationsCompanion extends UpdateCompanion<OperationRow> {
  final Value<String> id;
  final Value<int> currentRevision;
  final Value<int> rowid;
  const OperationsCompanion({
    this.id = const Value.absent(),
    this.currentRevision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OperationsCompanion.insert({
    required String id,
    required int currentRevision,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       currentRevision = Value(currentRevision);
  static Insertable<OperationRow> custom({
    Expression<String>? id,
    Expression<int>? currentRevision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (currentRevision != null) 'current_revision': currentRevision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OperationsCompanion copyWith({
    Value<String>? id,
    Value<int>? currentRevision,
    Value<int>? rowid,
  }) {
    return OperationsCompanion(
      id: id ?? this.id,
      currentRevision: currentRevision ?? this.currentRevision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (currentRevision.present) {
      map['current_revision'] = Variable<int>(currentRevision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OperationsCompanion(')
          ..write('id: $id, ')
          ..write('currentRevision: $currentRevision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
  );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<int> createdAtUtc = GeneratedColumn<int>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, archived, createdAtUtc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    } else if (isInserting) {
      context.missing(_archivedMeta);
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_utc'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String id;
  final String name;
  final bool archived;
  final int createdAtUtc;
  const CategoryRow({
    required this.id,
    required this.name,
    required this.archived,
    required this.createdAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['archived'] = Variable<bool>(archived);
    map['created_at_utc'] = Variable<int>(createdAtUtc);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      archived: Value(archived),
      createdAtUtc: Value(createdAtUtc),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      archived: serializer.fromJson<bool>(json['archived']),
      createdAtUtc: serializer.fromJson<int>(json['createdAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'archived': serializer.toJson<bool>(archived),
      'createdAtUtc': serializer.toJson<int>(createdAtUtc),
    };
  }

  CategoryRow copyWith({
    String? id,
    String? name,
    bool? archived,
    int? createdAtUtc,
  }) => CategoryRow(
    id: id ?? this.id,
    name: name ?? this.name,
    archived: archived ?? this.archived,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
  );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      archived: data.archived.present ? data.archived.value : this.archived,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('archived: $archived, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, archived, createdAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.archived == this.archived &&
          other.createdAtUtc == this.createdAtUtc);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<bool> archived;
  final Value<int> createdAtUtc;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.archived = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String name,
    required bool archived,
    required int createdAtUtc,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       archived = Value(archived),
       createdAtUtc = Value(createdAtUtc);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<bool>? archived,
    Expression<int>? createdAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (archived != null) 'archived': archived,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<bool>? archived,
    Value<int>? createdAtUtc,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      archived: archived ?? this.archived,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<int>(createdAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('archived: $archived, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OperationRevisionsTable extends OperationRevisions
    with TableInfo<$OperationRevisionsTable, OperationRevisionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OperationRevisionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentRevisionMeta = const VerificationMeta(
    'parentRevision',
  );
  @override
  late final GeneratedColumn<int> parentRevision = GeneratedColumn<int>(
    'parent_revision',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _commandIdMeta = const VerificationMeta(
    'commandId',
  );
  @override
  late final GeneratedColumn<String> commandId = GeneratedColumn<String>(
    'command_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _effectiveDateMeta = const VerificationMeta(
    'effectiveDate',
  );
  @override
  late final GeneratedColumn<String> effectiveDate = GeneratedColumn<String>(
    'effective_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeZoneIdMeta = const VerificationMeta(
    'timeZoneId',
  );
  @override
  late final GeneratedColumn<String> timeZoneId = GeneratedColumn<String>(
    'time_zone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateSourceMeta = const VerificationMeta(
    'dateSource',
  );
  @override
  late final GeneratedColumn<String> dateSource = GeneratedColumn<String>(
    'date_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timePrecisionMeta = const VerificationMeta(
    'timePrecision',
  );
  @override
  late final GeneratedColumn<String> timePrecision = GeneratedColumn<String>(
    'time_precision',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localTimeSecondsMeta = const VerificationMeta(
    'localTimeSeconds',
  );
  @override
  late final GeneratedColumn<int> localTimeSeconds = GeneratedColumn<int>(
    'local_time_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _utcOffsetMinutesMeta = const VerificationMeta(
    'utcOffsetMinutes',
  );
  @override
  late final GeneratedColumn<int> utcOffsetMinutes = GeneratedColumn<int>(
    'utc_offset_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _instantUtcMicrosMeta = const VerificationMeta(
    'instantUtcMicros',
  );
  @override
  late final GeneratedColumn<int> instantUtcMicros = GeneratedColumn<int>(
    'instant_utc_micros',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _interpretationCalendarMeta =
      const VerificationMeta('interpretationCalendar');
  @override
  late final GeneratedColumn<String> interpretationCalendar =
      GeneratedColumn<String>(
        'interpretation_calendar',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _interpretationOrderMeta =
      const VerificationMeta('interpretationOrder');
  @override
  late final GeneratedColumn<String> interpretationOrder =
      GeneratedColumn<String>(
        'interpretation_order',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _interpretationTextMeta =
      const VerificationMeta('interpretationText');
  @override
  late final GeneratedColumn<String> interpretationText =
      GeneratedColumn<String>(
        'interpretation_text',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _displayKeyMeta = const VerificationMeta(
    'displayKey',
  );
  @override
  late final GeneratedColumn<String> displayKey = GeneratedColumn<String>(
    'display_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entrySourceMeta = const VerificationMeta(
    'entrySource',
  );
  @override
  late final GeneratedColumn<String> entrySource = GeneratedColumn<String>(
    'entry_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
  static const VerificationMeta _recordedAtUtcMeta = const VerificationMeta(
    'recordedAtUtc',
  );
  @override
  late final GeneratedColumn<int> recordedAtUtc = GeneratedColumn<int>(
    'recorded_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _linkedOperationIdMeta = const VerificationMeta(
    'linkedOperationId',
  );
  @override
  late final GeneratedColumn<String> linkedOperationId =
      GeneratedColumn<String>(
        'linked_operation_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _offsetsEntryTypeMeta = const VerificationMeta(
    'offsetsEntryType',
  );
  @override
  late final GeneratedColumn<String> offsetsEntryType = GeneratedColumn<String>(
    'offsets_entry_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasOpeningCoverageMeta =
      const VerificationMeta('hasOpeningCoverage');
  @override
  late final GeneratedColumn<bool> hasOpeningCoverage = GeneratedColumn<bool>(
    'has_opening_coverage',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_opening_coverage" IN (0, 1))',
    ),
  );
  static const VerificationMeta _openingPriorObservationIdMeta =
      const VerificationMeta('openingPriorObservationId');
  @override
  late final GeneratedColumn<String> openingPriorObservationId =
      GeneratedColumn<String>(
        'opening_prior_observation_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _basisMinorMeta = const VerificationMeta(
    'basisMinor',
  );
  @override
  late final GeneratedColumn<int> basisMinor = GeneratedColumn<int>(
    'basis_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _basisCurrencyMeta = const VerificationMeta(
    'basisCurrency',
  );
  @override
  late final GeneratedColumn<String> basisCurrency = GeneratedColumn<String>(
    'basis_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    operationId,
    revision,
    parentRevision,
    commandId,
    type,
    state,
    effectiveDate,
    timeZoneId,
    dateSource,
    timePrecision,
    localTimeSeconds,
    utcOffsetMinutes,
    instantUtcMicros,
    interpretationCalendar,
    interpretationOrder,
    interpretationText,
    displayKey,
    entrySource,
    categoryId,
    note,
    reason,
    recordedAtUtc,
    linkedOperationId,
    offsetsEntryType,
    hasOpeningCoverage,
    openingPriorObservationId,
    basisMinor,
    basisCurrency,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'operation_revisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<OperationRevisionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('parent_revision')) {
      context.handle(
        _parentRevisionMeta,
        parentRevision.isAcceptableOrUnknown(
          data['parent_revision']!,
          _parentRevisionMeta,
        ),
      );
    }
    if (data.containsKey('command_id')) {
      context.handle(
        _commandIdMeta,
        commandId.isAcceptableOrUnknown(data['command_id']!, _commandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('effective_date')) {
      context.handle(
        _effectiveDateMeta,
        effectiveDate.isAcceptableOrUnknown(
          data['effective_date']!,
          _effectiveDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveDateMeta);
    }
    if (data.containsKey('time_zone_id')) {
      context.handle(
        _timeZoneIdMeta,
        timeZoneId.isAcceptableOrUnknown(
          data['time_zone_id']!,
          _timeZoneIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timeZoneIdMeta);
    }
    if (data.containsKey('date_source')) {
      context.handle(
        _dateSourceMeta,
        dateSource.isAcceptableOrUnknown(data['date_source']!, _dateSourceMeta),
      );
    } else if (isInserting) {
      context.missing(_dateSourceMeta);
    }
    if (data.containsKey('time_precision')) {
      context.handle(
        _timePrecisionMeta,
        timePrecision.isAcceptableOrUnknown(
          data['time_precision']!,
          _timePrecisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timePrecisionMeta);
    }
    if (data.containsKey('local_time_seconds')) {
      context.handle(
        _localTimeSecondsMeta,
        localTimeSeconds.isAcceptableOrUnknown(
          data['local_time_seconds']!,
          _localTimeSecondsMeta,
        ),
      );
    }
    if (data.containsKey('utc_offset_minutes')) {
      context.handle(
        _utcOffsetMinutesMeta,
        utcOffsetMinutes.isAcceptableOrUnknown(
          data['utc_offset_minutes']!,
          _utcOffsetMinutesMeta,
        ),
      );
    }
    if (data.containsKey('instant_utc_micros')) {
      context.handle(
        _instantUtcMicrosMeta,
        instantUtcMicros.isAcceptableOrUnknown(
          data['instant_utc_micros']!,
          _instantUtcMicrosMeta,
        ),
      );
    }
    if (data.containsKey('interpretation_calendar')) {
      context.handle(
        _interpretationCalendarMeta,
        interpretationCalendar.isAcceptableOrUnknown(
          data['interpretation_calendar']!,
          _interpretationCalendarMeta,
        ),
      );
    }
    if (data.containsKey('interpretation_order')) {
      context.handle(
        _interpretationOrderMeta,
        interpretationOrder.isAcceptableOrUnknown(
          data['interpretation_order']!,
          _interpretationOrderMeta,
        ),
      );
    }
    if (data.containsKey('interpretation_text')) {
      context.handle(
        _interpretationTextMeta,
        interpretationText.isAcceptableOrUnknown(
          data['interpretation_text']!,
          _interpretationTextMeta,
        ),
      );
    }
    if (data.containsKey('display_key')) {
      context.handle(
        _displayKeyMeta,
        displayKey.isAcceptableOrUnknown(data['display_key']!, _displayKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_displayKeyMeta);
    }
    if (data.containsKey('entry_source')) {
      context.handle(
        _entrySourceMeta,
        entrySource.isAcceptableOrUnknown(
          data['entry_source']!,
          _entrySourceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_entrySourceMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('recorded_at_utc')) {
      context.handle(
        _recordedAtUtcMeta,
        recordedAtUtc.isAcceptableOrUnknown(
          data['recorded_at_utc']!,
          _recordedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtUtcMeta);
    }
    if (data.containsKey('linked_operation_id')) {
      context.handle(
        _linkedOperationIdMeta,
        linkedOperationId.isAcceptableOrUnknown(
          data['linked_operation_id']!,
          _linkedOperationIdMeta,
        ),
      );
    }
    if (data.containsKey('offsets_entry_type')) {
      context.handle(
        _offsetsEntryTypeMeta,
        offsetsEntryType.isAcceptableOrUnknown(
          data['offsets_entry_type']!,
          _offsetsEntryTypeMeta,
        ),
      );
    }
    if (data.containsKey('has_opening_coverage')) {
      context.handle(
        _hasOpeningCoverageMeta,
        hasOpeningCoverage.isAcceptableOrUnknown(
          data['has_opening_coverage']!,
          _hasOpeningCoverageMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_hasOpeningCoverageMeta);
    }
    if (data.containsKey('opening_prior_observation_id')) {
      context.handle(
        _openingPriorObservationIdMeta,
        openingPriorObservationId.isAcceptableOrUnknown(
          data['opening_prior_observation_id']!,
          _openingPriorObservationIdMeta,
        ),
      );
    }
    if (data.containsKey('basis_minor')) {
      context.handle(
        _basisMinorMeta,
        basisMinor.isAcceptableOrUnknown(data['basis_minor']!, _basisMinorMeta),
      );
    }
    if (data.containsKey('basis_currency')) {
      context.handle(
        _basisCurrencyMeta,
        basisCurrency.isAcceptableOrUnknown(
          data['basis_currency']!,
          _basisCurrencyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {operationId, revision};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {commandId, operationId},
  ];
  @override
  OperationRevisionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OperationRevisionRow(
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      parentRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_revision'],
      ),
      commandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      effectiveDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_date'],
      )!,
      timeZoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_zone_id'],
      )!,
      dateSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_source'],
      )!,
      timePrecision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_precision'],
      )!,
      localTimeSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_time_seconds'],
      ),
      utcOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}utc_offset_minutes'],
      ),
      instantUtcMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}instant_utc_micros'],
      ),
      interpretationCalendar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interpretation_calendar'],
      ),
      interpretationOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interpretation_order'],
      ),
      interpretationText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interpretation_text'],
      ),
      displayKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_key'],
      )!,
      entrySource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_source'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      recordedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_utc'],
      )!,
      linkedOperationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}linked_operation_id'],
      ),
      offsetsEntryType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}offsets_entry_type'],
      ),
      hasOpeningCoverage: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_opening_coverage'],
      )!,
      openingPriorObservationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}opening_prior_observation_id'],
      ),
      basisMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}basis_minor'],
      ),
      basisCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}basis_currency'],
      ),
    );
  }

  @override
  $OperationRevisionsTable createAlias(String alias) {
    return $OperationRevisionsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class OperationRevisionRow extends DataClass
    implements Insertable<OperationRevisionRow> {
  final String operationId;
  final int revision;
  final int? parentRevision;
  final String commandId;
  final String type;
  final String state;
  final String effectiveDate;
  final String timeZoneId;
  final String dateSource;
  final String timePrecision;
  final int? localTimeSeconds;
  final int? utcOffsetMinutes;
  final int? instantUtcMicros;
  final String? interpretationCalendar;
  final String? interpretationOrder;
  final String? interpretationText;
  final String displayKey;
  final String entrySource;
  final String? categoryId;
  final String? note;
  final String? reason;
  final int recordedAtUtc;
  final String? linkedOperationId;
  final String? offsetsEntryType;
  final bool hasOpeningCoverage;
  final String? openingPriorObservationId;

  /// Confirmed basis balance of an ownership adjustment.
  final int? basisMinor;
  final String? basisCurrency;
  const OperationRevisionRow({
    required this.operationId,
    required this.revision,
    this.parentRevision,
    required this.commandId,
    required this.type,
    required this.state,
    required this.effectiveDate,
    required this.timeZoneId,
    required this.dateSource,
    required this.timePrecision,
    this.localTimeSeconds,
    this.utcOffsetMinutes,
    this.instantUtcMicros,
    this.interpretationCalendar,
    this.interpretationOrder,
    this.interpretationText,
    required this.displayKey,
    required this.entrySource,
    this.categoryId,
    this.note,
    this.reason,
    required this.recordedAtUtc,
    this.linkedOperationId,
    this.offsetsEntryType,
    required this.hasOpeningCoverage,
    this.openingPriorObservationId,
    this.basisMinor,
    this.basisCurrency,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || parentRevision != null) {
      map['parent_revision'] = Variable<int>(parentRevision);
    }
    map['command_id'] = Variable<String>(commandId);
    map['type'] = Variable<String>(type);
    map['state'] = Variable<String>(state);
    map['effective_date'] = Variable<String>(effectiveDate);
    map['time_zone_id'] = Variable<String>(timeZoneId);
    map['date_source'] = Variable<String>(dateSource);
    map['time_precision'] = Variable<String>(timePrecision);
    if (!nullToAbsent || localTimeSeconds != null) {
      map['local_time_seconds'] = Variable<int>(localTimeSeconds);
    }
    if (!nullToAbsent || utcOffsetMinutes != null) {
      map['utc_offset_minutes'] = Variable<int>(utcOffsetMinutes);
    }
    if (!nullToAbsent || instantUtcMicros != null) {
      map['instant_utc_micros'] = Variable<int>(instantUtcMicros);
    }
    if (!nullToAbsent || interpretationCalendar != null) {
      map['interpretation_calendar'] = Variable<String>(interpretationCalendar);
    }
    if (!nullToAbsent || interpretationOrder != null) {
      map['interpretation_order'] = Variable<String>(interpretationOrder);
    }
    if (!nullToAbsent || interpretationText != null) {
      map['interpretation_text'] = Variable<String>(interpretationText);
    }
    map['display_key'] = Variable<String>(displayKey);
    map['entry_source'] = Variable<String>(entrySource);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    map['recorded_at_utc'] = Variable<int>(recordedAtUtc);
    if (!nullToAbsent || linkedOperationId != null) {
      map['linked_operation_id'] = Variable<String>(linkedOperationId);
    }
    if (!nullToAbsent || offsetsEntryType != null) {
      map['offsets_entry_type'] = Variable<String>(offsetsEntryType);
    }
    map['has_opening_coverage'] = Variable<bool>(hasOpeningCoverage);
    if (!nullToAbsent || openingPriorObservationId != null) {
      map['opening_prior_observation_id'] = Variable<String>(
        openingPriorObservationId,
      );
    }
    if (!nullToAbsent || basisMinor != null) {
      map['basis_minor'] = Variable<int>(basisMinor);
    }
    if (!nullToAbsent || basisCurrency != null) {
      map['basis_currency'] = Variable<String>(basisCurrency);
    }
    return map;
  }

  OperationRevisionsCompanion toCompanion(bool nullToAbsent) {
    return OperationRevisionsCompanion(
      operationId: Value(operationId),
      revision: Value(revision),
      parentRevision: parentRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(parentRevision),
      commandId: Value(commandId),
      type: Value(type),
      state: Value(state),
      effectiveDate: Value(effectiveDate),
      timeZoneId: Value(timeZoneId),
      dateSource: Value(dateSource),
      timePrecision: Value(timePrecision),
      localTimeSeconds: localTimeSeconds == null && nullToAbsent
          ? const Value.absent()
          : Value(localTimeSeconds),
      utcOffsetMinutes: utcOffsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(utcOffsetMinutes),
      instantUtcMicros: instantUtcMicros == null && nullToAbsent
          ? const Value.absent()
          : Value(instantUtcMicros),
      interpretationCalendar: interpretationCalendar == null && nullToAbsent
          ? const Value.absent()
          : Value(interpretationCalendar),
      interpretationOrder: interpretationOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(interpretationOrder),
      interpretationText: interpretationText == null && nullToAbsent
          ? const Value.absent()
          : Value(interpretationText),
      displayKey: Value(displayKey),
      entrySource: Value(entrySource),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      recordedAtUtc: Value(recordedAtUtc),
      linkedOperationId: linkedOperationId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedOperationId),
      offsetsEntryType: offsetsEntryType == null && nullToAbsent
          ? const Value.absent()
          : Value(offsetsEntryType),
      hasOpeningCoverage: Value(hasOpeningCoverage),
      openingPriorObservationId:
          openingPriorObservationId == null && nullToAbsent
          ? const Value.absent()
          : Value(openingPriorObservationId),
      basisMinor: basisMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(basisMinor),
      basisCurrency: basisCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(basisCurrency),
    );
  }

  factory OperationRevisionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OperationRevisionRow(
      operationId: serializer.fromJson<String>(json['operationId']),
      revision: serializer.fromJson<int>(json['revision']),
      parentRevision: serializer.fromJson<int?>(json['parentRevision']),
      commandId: serializer.fromJson<String>(json['commandId']),
      type: serializer.fromJson<String>(json['type']),
      state: serializer.fromJson<String>(json['state']),
      effectiveDate: serializer.fromJson<String>(json['effectiveDate']),
      timeZoneId: serializer.fromJson<String>(json['timeZoneId']),
      dateSource: serializer.fromJson<String>(json['dateSource']),
      timePrecision: serializer.fromJson<String>(json['timePrecision']),
      localTimeSeconds: serializer.fromJson<int?>(json['localTimeSeconds']),
      utcOffsetMinutes: serializer.fromJson<int?>(json['utcOffsetMinutes']),
      instantUtcMicros: serializer.fromJson<int?>(json['instantUtcMicros']),
      interpretationCalendar: serializer.fromJson<String?>(
        json['interpretationCalendar'],
      ),
      interpretationOrder: serializer.fromJson<String?>(
        json['interpretationOrder'],
      ),
      interpretationText: serializer.fromJson<String?>(
        json['interpretationText'],
      ),
      displayKey: serializer.fromJson<String>(json['displayKey']),
      entrySource: serializer.fromJson<String>(json['entrySource']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      note: serializer.fromJson<String?>(json['note']),
      reason: serializer.fromJson<String?>(json['reason']),
      recordedAtUtc: serializer.fromJson<int>(json['recordedAtUtc']),
      linkedOperationId: serializer.fromJson<String?>(
        json['linkedOperationId'],
      ),
      offsetsEntryType: serializer.fromJson<String?>(json['offsetsEntryType']),
      hasOpeningCoverage: serializer.fromJson<bool>(json['hasOpeningCoverage']),
      openingPriorObservationId: serializer.fromJson<String?>(
        json['openingPriorObservationId'],
      ),
      basisMinor: serializer.fromJson<int?>(json['basisMinor']),
      basisCurrency: serializer.fromJson<String?>(json['basisCurrency']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'revision': serializer.toJson<int>(revision),
      'parentRevision': serializer.toJson<int?>(parentRevision),
      'commandId': serializer.toJson<String>(commandId),
      'type': serializer.toJson<String>(type),
      'state': serializer.toJson<String>(state),
      'effectiveDate': serializer.toJson<String>(effectiveDate),
      'timeZoneId': serializer.toJson<String>(timeZoneId),
      'dateSource': serializer.toJson<String>(dateSource),
      'timePrecision': serializer.toJson<String>(timePrecision),
      'localTimeSeconds': serializer.toJson<int?>(localTimeSeconds),
      'utcOffsetMinutes': serializer.toJson<int?>(utcOffsetMinutes),
      'instantUtcMicros': serializer.toJson<int?>(instantUtcMicros),
      'interpretationCalendar': serializer.toJson<String?>(
        interpretationCalendar,
      ),
      'interpretationOrder': serializer.toJson<String?>(interpretationOrder),
      'interpretationText': serializer.toJson<String?>(interpretationText),
      'displayKey': serializer.toJson<String>(displayKey),
      'entrySource': serializer.toJson<String>(entrySource),
      'categoryId': serializer.toJson<String?>(categoryId),
      'note': serializer.toJson<String?>(note),
      'reason': serializer.toJson<String?>(reason),
      'recordedAtUtc': serializer.toJson<int>(recordedAtUtc),
      'linkedOperationId': serializer.toJson<String?>(linkedOperationId),
      'offsetsEntryType': serializer.toJson<String?>(offsetsEntryType),
      'hasOpeningCoverage': serializer.toJson<bool>(hasOpeningCoverage),
      'openingPriorObservationId': serializer.toJson<String?>(
        openingPriorObservationId,
      ),
      'basisMinor': serializer.toJson<int?>(basisMinor),
      'basisCurrency': serializer.toJson<String?>(basisCurrency),
    };
  }

  OperationRevisionRow copyWith({
    String? operationId,
    int? revision,
    Value<int?> parentRevision = const Value.absent(),
    String? commandId,
    String? type,
    String? state,
    String? effectiveDate,
    String? timeZoneId,
    String? dateSource,
    String? timePrecision,
    Value<int?> localTimeSeconds = const Value.absent(),
    Value<int?> utcOffsetMinutes = const Value.absent(),
    Value<int?> instantUtcMicros = const Value.absent(),
    Value<String?> interpretationCalendar = const Value.absent(),
    Value<String?> interpretationOrder = const Value.absent(),
    Value<String?> interpretationText = const Value.absent(),
    String? displayKey,
    String? entrySource,
    Value<String?> categoryId = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<String?> reason = const Value.absent(),
    int? recordedAtUtc,
    Value<String?> linkedOperationId = const Value.absent(),
    Value<String?> offsetsEntryType = const Value.absent(),
    bool? hasOpeningCoverage,
    Value<String?> openingPriorObservationId = const Value.absent(),
    Value<int?> basisMinor = const Value.absent(),
    Value<String?> basisCurrency = const Value.absent(),
  }) => OperationRevisionRow(
    operationId: operationId ?? this.operationId,
    revision: revision ?? this.revision,
    parentRevision: parentRevision.present
        ? parentRevision.value
        : this.parentRevision,
    commandId: commandId ?? this.commandId,
    type: type ?? this.type,
    state: state ?? this.state,
    effectiveDate: effectiveDate ?? this.effectiveDate,
    timeZoneId: timeZoneId ?? this.timeZoneId,
    dateSource: dateSource ?? this.dateSource,
    timePrecision: timePrecision ?? this.timePrecision,
    localTimeSeconds: localTimeSeconds.present
        ? localTimeSeconds.value
        : this.localTimeSeconds,
    utcOffsetMinutes: utcOffsetMinutes.present
        ? utcOffsetMinutes.value
        : this.utcOffsetMinutes,
    instantUtcMicros: instantUtcMicros.present
        ? instantUtcMicros.value
        : this.instantUtcMicros,
    interpretationCalendar: interpretationCalendar.present
        ? interpretationCalendar.value
        : this.interpretationCalendar,
    interpretationOrder: interpretationOrder.present
        ? interpretationOrder.value
        : this.interpretationOrder,
    interpretationText: interpretationText.present
        ? interpretationText.value
        : this.interpretationText,
    displayKey: displayKey ?? this.displayKey,
    entrySource: entrySource ?? this.entrySource,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    note: note.present ? note.value : this.note,
    reason: reason.present ? reason.value : this.reason,
    recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
    linkedOperationId: linkedOperationId.present
        ? linkedOperationId.value
        : this.linkedOperationId,
    offsetsEntryType: offsetsEntryType.present
        ? offsetsEntryType.value
        : this.offsetsEntryType,
    hasOpeningCoverage: hasOpeningCoverage ?? this.hasOpeningCoverage,
    openingPriorObservationId: openingPriorObservationId.present
        ? openingPriorObservationId.value
        : this.openingPriorObservationId,
    basisMinor: basisMinor.present ? basisMinor.value : this.basisMinor,
    basisCurrency: basisCurrency.present
        ? basisCurrency.value
        : this.basisCurrency,
  );
  OperationRevisionRow copyWithCompanion(OperationRevisionsCompanion data) {
    return OperationRevisionRow(
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      revision: data.revision.present ? data.revision.value : this.revision,
      parentRevision: data.parentRevision.present
          ? data.parentRevision.value
          : this.parentRevision,
      commandId: data.commandId.present ? data.commandId.value : this.commandId,
      type: data.type.present ? data.type.value : this.type,
      state: data.state.present ? data.state.value : this.state,
      effectiveDate: data.effectiveDate.present
          ? data.effectiveDate.value
          : this.effectiveDate,
      timeZoneId: data.timeZoneId.present
          ? data.timeZoneId.value
          : this.timeZoneId,
      dateSource: data.dateSource.present
          ? data.dateSource.value
          : this.dateSource,
      timePrecision: data.timePrecision.present
          ? data.timePrecision.value
          : this.timePrecision,
      localTimeSeconds: data.localTimeSeconds.present
          ? data.localTimeSeconds.value
          : this.localTimeSeconds,
      utcOffsetMinutes: data.utcOffsetMinutes.present
          ? data.utcOffsetMinutes.value
          : this.utcOffsetMinutes,
      instantUtcMicros: data.instantUtcMicros.present
          ? data.instantUtcMicros.value
          : this.instantUtcMicros,
      interpretationCalendar: data.interpretationCalendar.present
          ? data.interpretationCalendar.value
          : this.interpretationCalendar,
      interpretationOrder: data.interpretationOrder.present
          ? data.interpretationOrder.value
          : this.interpretationOrder,
      interpretationText: data.interpretationText.present
          ? data.interpretationText.value
          : this.interpretationText,
      displayKey: data.displayKey.present
          ? data.displayKey.value
          : this.displayKey,
      entrySource: data.entrySource.present
          ? data.entrySource.value
          : this.entrySource,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      note: data.note.present ? data.note.value : this.note,
      reason: data.reason.present ? data.reason.value : this.reason,
      recordedAtUtc: data.recordedAtUtc.present
          ? data.recordedAtUtc.value
          : this.recordedAtUtc,
      linkedOperationId: data.linkedOperationId.present
          ? data.linkedOperationId.value
          : this.linkedOperationId,
      offsetsEntryType: data.offsetsEntryType.present
          ? data.offsetsEntryType.value
          : this.offsetsEntryType,
      hasOpeningCoverage: data.hasOpeningCoverage.present
          ? data.hasOpeningCoverage.value
          : this.hasOpeningCoverage,
      openingPriorObservationId: data.openingPriorObservationId.present
          ? data.openingPriorObservationId.value
          : this.openingPriorObservationId,
      basisMinor: data.basisMinor.present
          ? data.basisMinor.value
          : this.basisMinor,
      basisCurrency: data.basisCurrency.present
          ? data.basisCurrency.value
          : this.basisCurrency,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OperationRevisionRow(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('parentRevision: $parentRevision, ')
          ..write('commandId: $commandId, ')
          ..write('type: $type, ')
          ..write('state: $state, ')
          ..write('effectiveDate: $effectiveDate, ')
          ..write('timeZoneId: $timeZoneId, ')
          ..write('dateSource: $dateSource, ')
          ..write('timePrecision: $timePrecision, ')
          ..write('localTimeSeconds: $localTimeSeconds, ')
          ..write('utcOffsetMinutes: $utcOffsetMinutes, ')
          ..write('instantUtcMicros: $instantUtcMicros, ')
          ..write('interpretationCalendar: $interpretationCalendar, ')
          ..write('interpretationOrder: $interpretationOrder, ')
          ..write('interpretationText: $interpretationText, ')
          ..write('displayKey: $displayKey, ')
          ..write('entrySource: $entrySource, ')
          ..write('categoryId: $categoryId, ')
          ..write('note: $note, ')
          ..write('reason: $reason, ')
          ..write('recordedAtUtc: $recordedAtUtc, ')
          ..write('linkedOperationId: $linkedOperationId, ')
          ..write('offsetsEntryType: $offsetsEntryType, ')
          ..write('hasOpeningCoverage: $hasOpeningCoverage, ')
          ..write('openingPriorObservationId: $openingPriorObservationId, ')
          ..write('basisMinor: $basisMinor, ')
          ..write('basisCurrency: $basisCurrency')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    operationId,
    revision,
    parentRevision,
    commandId,
    type,
    state,
    effectiveDate,
    timeZoneId,
    dateSource,
    timePrecision,
    localTimeSeconds,
    utcOffsetMinutes,
    instantUtcMicros,
    interpretationCalendar,
    interpretationOrder,
    interpretationText,
    displayKey,
    entrySource,
    categoryId,
    note,
    reason,
    recordedAtUtc,
    linkedOperationId,
    offsetsEntryType,
    hasOpeningCoverage,
    openingPriorObservationId,
    basisMinor,
    basisCurrency,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OperationRevisionRow &&
          other.operationId == this.operationId &&
          other.revision == this.revision &&
          other.parentRevision == this.parentRevision &&
          other.commandId == this.commandId &&
          other.type == this.type &&
          other.state == this.state &&
          other.effectiveDate == this.effectiveDate &&
          other.timeZoneId == this.timeZoneId &&
          other.dateSource == this.dateSource &&
          other.timePrecision == this.timePrecision &&
          other.localTimeSeconds == this.localTimeSeconds &&
          other.utcOffsetMinutes == this.utcOffsetMinutes &&
          other.instantUtcMicros == this.instantUtcMicros &&
          other.interpretationCalendar == this.interpretationCalendar &&
          other.interpretationOrder == this.interpretationOrder &&
          other.interpretationText == this.interpretationText &&
          other.displayKey == this.displayKey &&
          other.entrySource == this.entrySource &&
          other.categoryId == this.categoryId &&
          other.note == this.note &&
          other.reason == this.reason &&
          other.recordedAtUtc == this.recordedAtUtc &&
          other.linkedOperationId == this.linkedOperationId &&
          other.offsetsEntryType == this.offsetsEntryType &&
          other.hasOpeningCoverage == this.hasOpeningCoverage &&
          other.openingPriorObservationId == this.openingPriorObservationId &&
          other.basisMinor == this.basisMinor &&
          other.basisCurrency == this.basisCurrency);
}

class OperationRevisionsCompanion
    extends UpdateCompanion<OperationRevisionRow> {
  final Value<String> operationId;
  final Value<int> revision;
  final Value<int?> parentRevision;
  final Value<String> commandId;
  final Value<String> type;
  final Value<String> state;
  final Value<String> effectiveDate;
  final Value<String> timeZoneId;
  final Value<String> dateSource;
  final Value<String> timePrecision;
  final Value<int?> localTimeSeconds;
  final Value<int?> utcOffsetMinutes;
  final Value<int?> instantUtcMicros;
  final Value<String?> interpretationCalendar;
  final Value<String?> interpretationOrder;
  final Value<String?> interpretationText;
  final Value<String> displayKey;
  final Value<String> entrySource;
  final Value<String?> categoryId;
  final Value<String?> note;
  final Value<String?> reason;
  final Value<int> recordedAtUtc;
  final Value<String?> linkedOperationId;
  final Value<String?> offsetsEntryType;
  final Value<bool> hasOpeningCoverage;
  final Value<String?> openingPriorObservationId;
  final Value<int?> basisMinor;
  final Value<String?> basisCurrency;
  final Value<int> rowid;
  const OperationRevisionsCompanion({
    this.operationId = const Value.absent(),
    this.revision = const Value.absent(),
    this.parentRevision = const Value.absent(),
    this.commandId = const Value.absent(),
    this.type = const Value.absent(),
    this.state = const Value.absent(),
    this.effectiveDate = const Value.absent(),
    this.timeZoneId = const Value.absent(),
    this.dateSource = const Value.absent(),
    this.timePrecision = const Value.absent(),
    this.localTimeSeconds = const Value.absent(),
    this.utcOffsetMinutes = const Value.absent(),
    this.instantUtcMicros = const Value.absent(),
    this.interpretationCalendar = const Value.absent(),
    this.interpretationOrder = const Value.absent(),
    this.interpretationText = const Value.absent(),
    this.displayKey = const Value.absent(),
    this.entrySource = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.note = const Value.absent(),
    this.reason = const Value.absent(),
    this.recordedAtUtc = const Value.absent(),
    this.linkedOperationId = const Value.absent(),
    this.offsetsEntryType = const Value.absent(),
    this.hasOpeningCoverage = const Value.absent(),
    this.openingPriorObservationId = const Value.absent(),
    this.basisMinor = const Value.absent(),
    this.basisCurrency = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OperationRevisionsCompanion.insert({
    required String operationId,
    required int revision,
    this.parentRevision = const Value.absent(),
    required String commandId,
    required String type,
    required String state,
    required String effectiveDate,
    required String timeZoneId,
    required String dateSource,
    required String timePrecision,
    this.localTimeSeconds = const Value.absent(),
    this.utcOffsetMinutes = const Value.absent(),
    this.instantUtcMicros = const Value.absent(),
    this.interpretationCalendar = const Value.absent(),
    this.interpretationOrder = const Value.absent(),
    this.interpretationText = const Value.absent(),
    required String displayKey,
    required String entrySource,
    this.categoryId = const Value.absent(),
    this.note = const Value.absent(),
    this.reason = const Value.absent(),
    required int recordedAtUtc,
    this.linkedOperationId = const Value.absent(),
    this.offsetsEntryType = const Value.absent(),
    required bool hasOpeningCoverage,
    this.openingPriorObservationId = const Value.absent(),
    this.basisMinor = const Value.absent(),
    this.basisCurrency = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : operationId = Value(operationId),
       revision = Value(revision),
       commandId = Value(commandId),
       type = Value(type),
       state = Value(state),
       effectiveDate = Value(effectiveDate),
       timeZoneId = Value(timeZoneId),
       dateSource = Value(dateSource),
       timePrecision = Value(timePrecision),
       displayKey = Value(displayKey),
       entrySource = Value(entrySource),
       recordedAtUtc = Value(recordedAtUtc),
       hasOpeningCoverage = Value(hasOpeningCoverage);
  static Insertable<OperationRevisionRow> custom({
    Expression<String>? operationId,
    Expression<int>? revision,
    Expression<int>? parentRevision,
    Expression<String>? commandId,
    Expression<String>? type,
    Expression<String>? state,
    Expression<String>? effectiveDate,
    Expression<String>? timeZoneId,
    Expression<String>? dateSource,
    Expression<String>? timePrecision,
    Expression<int>? localTimeSeconds,
    Expression<int>? utcOffsetMinutes,
    Expression<int>? instantUtcMicros,
    Expression<String>? interpretationCalendar,
    Expression<String>? interpretationOrder,
    Expression<String>? interpretationText,
    Expression<String>? displayKey,
    Expression<String>? entrySource,
    Expression<String>? categoryId,
    Expression<String>? note,
    Expression<String>? reason,
    Expression<int>? recordedAtUtc,
    Expression<String>? linkedOperationId,
    Expression<String>? offsetsEntryType,
    Expression<bool>? hasOpeningCoverage,
    Expression<String>? openingPriorObservationId,
    Expression<int>? basisMinor,
    Expression<String>? basisCurrency,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (revision != null) 'revision': revision,
      if (parentRevision != null) 'parent_revision': parentRevision,
      if (commandId != null) 'command_id': commandId,
      if (type != null) 'type': type,
      if (state != null) 'state': state,
      if (effectiveDate != null) 'effective_date': effectiveDate,
      if (timeZoneId != null) 'time_zone_id': timeZoneId,
      if (dateSource != null) 'date_source': dateSource,
      if (timePrecision != null) 'time_precision': timePrecision,
      if (localTimeSeconds != null) 'local_time_seconds': localTimeSeconds,
      if (utcOffsetMinutes != null) 'utc_offset_minutes': utcOffsetMinutes,
      if (instantUtcMicros != null) 'instant_utc_micros': instantUtcMicros,
      if (interpretationCalendar != null)
        'interpretation_calendar': interpretationCalendar,
      if (interpretationOrder != null)
        'interpretation_order': interpretationOrder,
      if (interpretationText != null) 'interpretation_text': interpretationText,
      if (displayKey != null) 'display_key': displayKey,
      if (entrySource != null) 'entry_source': entrySource,
      if (categoryId != null) 'category_id': categoryId,
      if (note != null) 'note': note,
      if (reason != null) 'reason': reason,
      if (recordedAtUtc != null) 'recorded_at_utc': recordedAtUtc,
      if (linkedOperationId != null) 'linked_operation_id': linkedOperationId,
      if (offsetsEntryType != null) 'offsets_entry_type': offsetsEntryType,
      if (hasOpeningCoverage != null)
        'has_opening_coverage': hasOpeningCoverage,
      if (openingPriorObservationId != null)
        'opening_prior_observation_id': openingPriorObservationId,
      if (basisMinor != null) 'basis_minor': basisMinor,
      if (basisCurrency != null) 'basis_currency': basisCurrency,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OperationRevisionsCompanion copyWith({
    Value<String>? operationId,
    Value<int>? revision,
    Value<int?>? parentRevision,
    Value<String>? commandId,
    Value<String>? type,
    Value<String>? state,
    Value<String>? effectiveDate,
    Value<String>? timeZoneId,
    Value<String>? dateSource,
    Value<String>? timePrecision,
    Value<int?>? localTimeSeconds,
    Value<int?>? utcOffsetMinutes,
    Value<int?>? instantUtcMicros,
    Value<String?>? interpretationCalendar,
    Value<String?>? interpretationOrder,
    Value<String?>? interpretationText,
    Value<String>? displayKey,
    Value<String>? entrySource,
    Value<String?>? categoryId,
    Value<String?>? note,
    Value<String?>? reason,
    Value<int>? recordedAtUtc,
    Value<String?>? linkedOperationId,
    Value<String?>? offsetsEntryType,
    Value<bool>? hasOpeningCoverage,
    Value<String?>? openingPriorObservationId,
    Value<int?>? basisMinor,
    Value<String?>? basisCurrency,
    Value<int>? rowid,
  }) {
    return OperationRevisionsCompanion(
      operationId: operationId ?? this.operationId,
      revision: revision ?? this.revision,
      parentRevision: parentRevision ?? this.parentRevision,
      commandId: commandId ?? this.commandId,
      type: type ?? this.type,
      state: state ?? this.state,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      timeZoneId: timeZoneId ?? this.timeZoneId,
      dateSource: dateSource ?? this.dateSource,
      timePrecision: timePrecision ?? this.timePrecision,
      localTimeSeconds: localTimeSeconds ?? this.localTimeSeconds,
      utcOffsetMinutes: utcOffsetMinutes ?? this.utcOffsetMinutes,
      instantUtcMicros: instantUtcMicros ?? this.instantUtcMicros,
      interpretationCalendar:
          interpretationCalendar ?? this.interpretationCalendar,
      interpretationOrder: interpretationOrder ?? this.interpretationOrder,
      interpretationText: interpretationText ?? this.interpretationText,
      displayKey: displayKey ?? this.displayKey,
      entrySource: entrySource ?? this.entrySource,
      categoryId: categoryId ?? this.categoryId,
      note: note ?? this.note,
      reason: reason ?? this.reason,
      recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
      linkedOperationId: linkedOperationId ?? this.linkedOperationId,
      offsetsEntryType: offsetsEntryType ?? this.offsetsEntryType,
      hasOpeningCoverage: hasOpeningCoverage ?? this.hasOpeningCoverage,
      openingPriorObservationId:
          openingPriorObservationId ?? this.openingPriorObservationId,
      basisMinor: basisMinor ?? this.basisMinor,
      basisCurrency: basisCurrency ?? this.basisCurrency,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (parentRevision.present) {
      map['parent_revision'] = Variable<int>(parentRevision.value);
    }
    if (commandId.present) {
      map['command_id'] = Variable<String>(commandId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (effectiveDate.present) {
      map['effective_date'] = Variable<String>(effectiveDate.value);
    }
    if (timeZoneId.present) {
      map['time_zone_id'] = Variable<String>(timeZoneId.value);
    }
    if (dateSource.present) {
      map['date_source'] = Variable<String>(dateSource.value);
    }
    if (timePrecision.present) {
      map['time_precision'] = Variable<String>(timePrecision.value);
    }
    if (localTimeSeconds.present) {
      map['local_time_seconds'] = Variable<int>(localTimeSeconds.value);
    }
    if (utcOffsetMinutes.present) {
      map['utc_offset_minutes'] = Variable<int>(utcOffsetMinutes.value);
    }
    if (instantUtcMicros.present) {
      map['instant_utc_micros'] = Variable<int>(instantUtcMicros.value);
    }
    if (interpretationCalendar.present) {
      map['interpretation_calendar'] = Variable<String>(
        interpretationCalendar.value,
      );
    }
    if (interpretationOrder.present) {
      map['interpretation_order'] = Variable<String>(interpretationOrder.value);
    }
    if (interpretationText.present) {
      map['interpretation_text'] = Variable<String>(interpretationText.value);
    }
    if (displayKey.present) {
      map['display_key'] = Variable<String>(displayKey.value);
    }
    if (entrySource.present) {
      map['entry_source'] = Variable<String>(entrySource.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (recordedAtUtc.present) {
      map['recorded_at_utc'] = Variable<int>(recordedAtUtc.value);
    }
    if (linkedOperationId.present) {
      map['linked_operation_id'] = Variable<String>(linkedOperationId.value);
    }
    if (offsetsEntryType.present) {
      map['offsets_entry_type'] = Variable<String>(offsetsEntryType.value);
    }
    if (hasOpeningCoverage.present) {
      map['has_opening_coverage'] = Variable<bool>(hasOpeningCoverage.value);
    }
    if (openingPriorObservationId.present) {
      map['opening_prior_observation_id'] = Variable<String>(
        openingPriorObservationId.value,
      );
    }
    if (basisMinor.present) {
      map['basis_minor'] = Variable<int>(basisMinor.value);
    }
    if (basisCurrency.present) {
      map['basis_currency'] = Variable<String>(basisCurrency.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OperationRevisionsCompanion(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('parentRevision: $parentRevision, ')
          ..write('commandId: $commandId, ')
          ..write('type: $type, ')
          ..write('state: $state, ')
          ..write('effectiveDate: $effectiveDate, ')
          ..write('timeZoneId: $timeZoneId, ')
          ..write('dateSource: $dateSource, ')
          ..write('timePrecision: $timePrecision, ')
          ..write('localTimeSeconds: $localTimeSeconds, ')
          ..write('utcOffsetMinutes: $utcOffsetMinutes, ')
          ..write('instantUtcMicros: $instantUtcMicros, ')
          ..write('interpretationCalendar: $interpretationCalendar, ')
          ..write('interpretationOrder: $interpretationOrder, ')
          ..write('interpretationText: $interpretationText, ')
          ..write('displayKey: $displayKey, ')
          ..write('entrySource: $entrySource, ')
          ..write('categoryId: $categoryId, ')
          ..write('note: $note, ')
          ..write('reason: $reason, ')
          ..write('recordedAtUtc: $recordedAtUtc, ')
          ..write('linkedOperationId: $linkedOperationId, ')
          ..write('offsetsEntryType: $offsetsEntryType, ')
          ..write('hasOpeningCoverage: $hasOpeningCoverage, ')
          ..write('openingPriorObservationId: $openingPriorObservationId, ')
          ..write('basisMinor: $basisMinor, ')
          ..write('basisCurrency: $basisCurrency, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MovementsTable extends Movements
    with TableInfo<$MovementsTable, MovementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MovementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountCurrencyMeta = const VerificationMeta(
    'amountCurrency',
  );
  @override
  late final GeneratedColumn<String> amountCurrency = GeneratedColumn<String>(
    'amount_currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    operationId,
    revision,
    position,
    accountId,
    amountMinor,
    amountCurrency,
    role,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'movements';
  @override
  VerificationContext validateIntegrity(
    Insertable<MovementRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('amount_currency')) {
      context.handle(
        _amountCurrencyMeta,
        amountCurrency.isAcceptableOrUnknown(
          data['amount_currency']!,
          _amountCurrencyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCurrencyMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {operationId, revision, position};
  @override
  MovementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MovementRow(
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      amountCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}amount_currency'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
    );
  }

  @override
  $MovementsTable createAlias(String alias) {
    return $MovementsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class MovementRow extends DataClass implements Insertable<MovementRow> {
  final String operationId;
  final int revision;
  final int position;
  final String accountId;
  final int amountMinor;
  final String amountCurrency;
  final String role;
  const MovementRow({
    required this.operationId,
    required this.revision,
    required this.position,
    required this.accountId,
    required this.amountMinor,
    required this.amountCurrency,
    required this.role,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['revision'] = Variable<int>(revision);
    map['position'] = Variable<int>(position);
    map['account_id'] = Variable<String>(accountId);
    map['amount_minor'] = Variable<int>(amountMinor);
    map['amount_currency'] = Variable<String>(amountCurrency);
    map['role'] = Variable<String>(role);
    return map;
  }

  MovementsCompanion toCompanion(bool nullToAbsent) {
    return MovementsCompanion(
      operationId: Value(operationId),
      revision: Value(revision),
      position: Value(position),
      accountId: Value(accountId),
      amountMinor: Value(amountMinor),
      amountCurrency: Value(amountCurrency),
      role: Value(role),
    );
  }

  factory MovementRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MovementRow(
      operationId: serializer.fromJson<String>(json['operationId']),
      revision: serializer.fromJson<int>(json['revision']),
      position: serializer.fromJson<int>(json['position']),
      accountId: serializer.fromJson<String>(json['accountId']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      amountCurrency: serializer.fromJson<String>(json['amountCurrency']),
      role: serializer.fromJson<String>(json['role']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'revision': serializer.toJson<int>(revision),
      'position': serializer.toJson<int>(position),
      'accountId': serializer.toJson<String>(accountId),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'amountCurrency': serializer.toJson<String>(amountCurrency),
      'role': serializer.toJson<String>(role),
    };
  }

  MovementRow copyWith({
    String? operationId,
    int? revision,
    int? position,
    String? accountId,
    int? amountMinor,
    String? amountCurrency,
    String? role,
  }) => MovementRow(
    operationId: operationId ?? this.operationId,
    revision: revision ?? this.revision,
    position: position ?? this.position,
    accountId: accountId ?? this.accountId,
    amountMinor: amountMinor ?? this.amountMinor,
    amountCurrency: amountCurrency ?? this.amountCurrency,
    role: role ?? this.role,
  );
  MovementRow copyWithCompanion(MovementsCompanion data) {
    return MovementRow(
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      revision: data.revision.present ? data.revision.value : this.revision,
      position: data.position.present ? data.position.value : this.position,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      amountCurrency: data.amountCurrency.present
          ? data.amountCurrency.value
          : this.amountCurrency,
      role: data.role.present ? data.role.value : this.role,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MovementRow(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('position: $position, ')
          ..write('accountId: $accountId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('amountCurrency: $amountCurrency, ')
          ..write('role: $role')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    operationId,
    revision,
    position,
    accountId,
    amountMinor,
    amountCurrency,
    role,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MovementRow &&
          other.operationId == this.operationId &&
          other.revision == this.revision &&
          other.position == this.position &&
          other.accountId == this.accountId &&
          other.amountMinor == this.amountMinor &&
          other.amountCurrency == this.amountCurrency &&
          other.role == this.role);
}

class MovementsCompanion extends UpdateCompanion<MovementRow> {
  final Value<String> operationId;
  final Value<int> revision;
  final Value<int> position;
  final Value<String> accountId;
  final Value<int> amountMinor;
  final Value<String> amountCurrency;
  final Value<String> role;
  final Value<int> rowid;
  const MovementsCompanion({
    this.operationId = const Value.absent(),
    this.revision = const Value.absent(),
    this.position = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.amountCurrency = const Value.absent(),
    this.role = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MovementsCompanion.insert({
    required String operationId,
    required int revision,
    required int position,
    required String accountId,
    required int amountMinor,
    required String amountCurrency,
    required String role,
    this.rowid = const Value.absent(),
  }) : operationId = Value(operationId),
       revision = Value(revision),
       position = Value(position),
       accountId = Value(accountId),
       amountMinor = Value(amountMinor),
       amountCurrency = Value(amountCurrency),
       role = Value(role);
  static Insertable<MovementRow> custom({
    Expression<String>? operationId,
    Expression<int>? revision,
    Expression<int>? position,
    Expression<String>? accountId,
    Expression<int>? amountMinor,
    Expression<String>? amountCurrency,
    Expression<String>? role,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (revision != null) 'revision': revision,
      if (position != null) 'position': position,
      if (accountId != null) 'account_id': accountId,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (amountCurrency != null) 'amount_currency': amountCurrency,
      if (role != null) 'role': role,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MovementsCompanion copyWith({
    Value<String>? operationId,
    Value<int>? revision,
    Value<int>? position,
    Value<String>? accountId,
    Value<int>? amountMinor,
    Value<String>? amountCurrency,
    Value<String>? role,
    Value<int>? rowid,
  }) {
    return MovementsCompanion(
      operationId: operationId ?? this.operationId,
      revision: revision ?? this.revision,
      position: position ?? this.position,
      accountId: accountId ?? this.accountId,
      amountMinor: amountMinor ?? this.amountMinor,
      amountCurrency: amountCurrency ?? this.amountCurrency,
      role: role ?? this.role,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (amountCurrency.present) {
      map['amount_currency'] = Variable<String>(amountCurrency.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MovementsCompanion(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('position: $position, ')
          ..write('accountId: $accountId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('amountCurrency: $amountCurrency, ')
          ..write('role: $role, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FxEvidenceTable extends FxEvidence
    with TableInfo<$FxEvidenceTable, FxEvidenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FxEvidenceTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseMeta = const VerificationMeta('base');
  @override
  late final GeneratedColumn<String> base = GeneratedColumn<String>(
    'base',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quoteMeta = const VerificationMeta('quote');
  @override
  late final GeneratedColumn<String> quote = GeneratedColumn<String>(
    'quote',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rateNumeratorMeta = const VerificationMeta(
    'rateNumerator',
  );
  @override
  late final GeneratedColumn<String> rateNumerator = GeneratedColumn<String>(
    'rate_numerator',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rateDenominatorMeta = const VerificationMeta(
    'rateDenominator',
  );
  @override
  late final GeneratedColumn<String> rateDenominator = GeneratedColumn<String>(
    'rate_denominator',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _asOfMeta = const VerificationMeta('asOf');
  @override
  late final GeneratedColumn<String> asOf = GeneratedColumn<String>(
    'as_of',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userSuppliedMeta = const VerificationMeta(
    'userSupplied',
  );
  @override
  late final GeneratedColumn<bool> userSupplied = GeneratedColumn<bool>(
    'user_supplied',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("user_supplied" IN (0, 1))',
    ),
  );
  static const VerificationMeta _recordedAtUtcMeta = const VerificationMeta(
    'recordedAtUtc',
  );
  @override
  late final GeneratedColumn<int> recordedAtUtc = GeneratedColumn<int>(
    'recorded_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ledgerRevisionMeta = const VerificationMeta(
    'ledgerRevision',
  );
  @override
  late final GeneratedColumn<int> ledgerRevision = GeneratedColumn<int>(
    'ledger_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _replacesIdMeta = const VerificationMeta(
    'replacesId',
  );
  @override
  late final GeneratedColumn<String> replacesId = GeneratedColumn<String>(
    'replaces_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    base,
    quote,
    rateNumerator,
    rateDenominator,
    asOf,
    origin,
    source,
    userSupplied,
    recordedAtUtc,
    ledgerRevision,
    replacesId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fx_evidence';
  @override
  VerificationContext validateIntegrity(
    Insertable<FxEvidenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('base')) {
      context.handle(
        _baseMeta,
        base.isAcceptableOrUnknown(data['base']!, _baseMeta),
      );
    } else if (isInserting) {
      context.missing(_baseMeta);
    }
    if (data.containsKey('quote')) {
      context.handle(
        _quoteMeta,
        quote.isAcceptableOrUnknown(data['quote']!, _quoteMeta),
      );
    } else if (isInserting) {
      context.missing(_quoteMeta);
    }
    if (data.containsKey('rate_numerator')) {
      context.handle(
        _rateNumeratorMeta,
        rateNumerator.isAcceptableOrUnknown(
          data['rate_numerator']!,
          _rateNumeratorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rateNumeratorMeta);
    }
    if (data.containsKey('rate_denominator')) {
      context.handle(
        _rateDenominatorMeta,
        rateDenominator.isAcceptableOrUnknown(
          data['rate_denominator']!,
          _rateDenominatorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rateDenominatorMeta);
    }
    if (data.containsKey('as_of')) {
      context.handle(
        _asOfMeta,
        asOf.isAcceptableOrUnknown(data['as_of']!, _asOfMeta),
      );
    } else if (isInserting) {
      context.missing(_asOfMeta);
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    } else if (isInserting) {
      context.missing(_originMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('user_supplied')) {
      context.handle(
        _userSuppliedMeta,
        userSupplied.isAcceptableOrUnknown(
          data['user_supplied']!,
          _userSuppliedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_userSuppliedMeta);
    }
    if (data.containsKey('recorded_at_utc')) {
      context.handle(
        _recordedAtUtcMeta,
        recordedAtUtc.isAcceptableOrUnknown(
          data['recorded_at_utc']!,
          _recordedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtUtcMeta);
    }
    if (data.containsKey('ledger_revision')) {
      context.handle(
        _ledgerRevisionMeta,
        ledgerRevision.isAcceptableOrUnknown(
          data['ledger_revision']!,
          _ledgerRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ledgerRevisionMeta);
    }
    if (data.containsKey('replaces_id')) {
      context.handle(
        _replacesIdMeta,
        replacesId.isAcceptableOrUnknown(data['replaces_id']!, _replacesIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FxEvidenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FxEvidenceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      base: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base'],
      )!,
      quote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quote'],
      )!,
      rateNumerator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rate_numerator'],
      )!,
      rateDenominator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rate_denominator'],
      )!,
      asOf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}as_of'],
      )!,
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      userSupplied: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}user_supplied'],
      )!,
      recordedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_utc'],
      )!,
      ledgerRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ledger_revision'],
      )!,
      replacesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}replaces_id'],
      ),
    );
  }

  @override
  $FxEvidenceTable createAlias(String alias) {
    return $FxEvidenceTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class FxEvidenceRow extends DataClass implements Insertable<FxEvidenceRow> {
  final String id;
  final String base;
  final String quote;
  final String rateNumerator;
  final String rateDenominator;
  final String asOf;
  final String origin;
  final String source;
  final bool userSupplied;
  final int recordedAtUtc;
  final int ledgerRevision;

  /// Earlier standalone evidence this row replaces (a mistaken rate). The
  /// replaced row is kept for audit but no longer used for reporting.
  final String? replacesId;
  const FxEvidenceRow({
    required this.id,
    required this.base,
    required this.quote,
    required this.rateNumerator,
    required this.rateDenominator,
    required this.asOf,
    required this.origin,
    required this.source,
    required this.userSupplied,
    required this.recordedAtUtc,
    required this.ledgerRevision,
    this.replacesId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['base'] = Variable<String>(base);
    map['quote'] = Variable<String>(quote);
    map['rate_numerator'] = Variable<String>(rateNumerator);
    map['rate_denominator'] = Variable<String>(rateDenominator);
    map['as_of'] = Variable<String>(asOf);
    map['origin'] = Variable<String>(origin);
    map['source'] = Variable<String>(source);
    map['user_supplied'] = Variable<bool>(userSupplied);
    map['recorded_at_utc'] = Variable<int>(recordedAtUtc);
    map['ledger_revision'] = Variable<int>(ledgerRevision);
    if (!nullToAbsent || replacesId != null) {
      map['replaces_id'] = Variable<String>(replacesId);
    }
    return map;
  }

  FxEvidenceCompanion toCompanion(bool nullToAbsent) {
    return FxEvidenceCompanion(
      id: Value(id),
      base: Value(base),
      quote: Value(quote),
      rateNumerator: Value(rateNumerator),
      rateDenominator: Value(rateDenominator),
      asOf: Value(asOf),
      origin: Value(origin),
      source: Value(source),
      userSupplied: Value(userSupplied),
      recordedAtUtc: Value(recordedAtUtc),
      ledgerRevision: Value(ledgerRevision),
      replacesId: replacesId == null && nullToAbsent
          ? const Value.absent()
          : Value(replacesId),
    );
  }

  factory FxEvidenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FxEvidenceRow(
      id: serializer.fromJson<String>(json['id']),
      base: serializer.fromJson<String>(json['base']),
      quote: serializer.fromJson<String>(json['quote']),
      rateNumerator: serializer.fromJson<String>(json['rateNumerator']),
      rateDenominator: serializer.fromJson<String>(json['rateDenominator']),
      asOf: serializer.fromJson<String>(json['asOf']),
      origin: serializer.fromJson<String>(json['origin']),
      source: serializer.fromJson<String>(json['source']),
      userSupplied: serializer.fromJson<bool>(json['userSupplied']),
      recordedAtUtc: serializer.fromJson<int>(json['recordedAtUtc']),
      ledgerRevision: serializer.fromJson<int>(json['ledgerRevision']),
      replacesId: serializer.fromJson<String?>(json['replacesId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'base': serializer.toJson<String>(base),
      'quote': serializer.toJson<String>(quote),
      'rateNumerator': serializer.toJson<String>(rateNumerator),
      'rateDenominator': serializer.toJson<String>(rateDenominator),
      'asOf': serializer.toJson<String>(asOf),
      'origin': serializer.toJson<String>(origin),
      'source': serializer.toJson<String>(source),
      'userSupplied': serializer.toJson<bool>(userSupplied),
      'recordedAtUtc': serializer.toJson<int>(recordedAtUtc),
      'ledgerRevision': serializer.toJson<int>(ledgerRevision),
      'replacesId': serializer.toJson<String?>(replacesId),
    };
  }

  FxEvidenceRow copyWith({
    String? id,
    String? base,
    String? quote,
    String? rateNumerator,
    String? rateDenominator,
    String? asOf,
    String? origin,
    String? source,
    bool? userSupplied,
    int? recordedAtUtc,
    int? ledgerRevision,
    Value<String?> replacesId = const Value.absent(),
  }) => FxEvidenceRow(
    id: id ?? this.id,
    base: base ?? this.base,
    quote: quote ?? this.quote,
    rateNumerator: rateNumerator ?? this.rateNumerator,
    rateDenominator: rateDenominator ?? this.rateDenominator,
    asOf: asOf ?? this.asOf,
    origin: origin ?? this.origin,
    source: source ?? this.source,
    userSupplied: userSupplied ?? this.userSupplied,
    recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
    ledgerRevision: ledgerRevision ?? this.ledgerRevision,
    replacesId: replacesId.present ? replacesId.value : this.replacesId,
  );
  FxEvidenceRow copyWithCompanion(FxEvidenceCompanion data) {
    return FxEvidenceRow(
      id: data.id.present ? data.id.value : this.id,
      base: data.base.present ? data.base.value : this.base,
      quote: data.quote.present ? data.quote.value : this.quote,
      rateNumerator: data.rateNumerator.present
          ? data.rateNumerator.value
          : this.rateNumerator,
      rateDenominator: data.rateDenominator.present
          ? data.rateDenominator.value
          : this.rateDenominator,
      asOf: data.asOf.present ? data.asOf.value : this.asOf,
      origin: data.origin.present ? data.origin.value : this.origin,
      source: data.source.present ? data.source.value : this.source,
      userSupplied: data.userSupplied.present
          ? data.userSupplied.value
          : this.userSupplied,
      recordedAtUtc: data.recordedAtUtc.present
          ? data.recordedAtUtc.value
          : this.recordedAtUtc,
      ledgerRevision: data.ledgerRevision.present
          ? data.ledgerRevision.value
          : this.ledgerRevision,
      replacesId: data.replacesId.present
          ? data.replacesId.value
          : this.replacesId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FxEvidenceRow(')
          ..write('id: $id, ')
          ..write('base: $base, ')
          ..write('quote: $quote, ')
          ..write('rateNumerator: $rateNumerator, ')
          ..write('rateDenominator: $rateDenominator, ')
          ..write('asOf: $asOf, ')
          ..write('origin: $origin, ')
          ..write('source: $source, ')
          ..write('userSupplied: $userSupplied, ')
          ..write('recordedAtUtc: $recordedAtUtc, ')
          ..write('ledgerRevision: $ledgerRevision, ')
          ..write('replacesId: $replacesId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    base,
    quote,
    rateNumerator,
    rateDenominator,
    asOf,
    origin,
    source,
    userSupplied,
    recordedAtUtc,
    ledgerRevision,
    replacesId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FxEvidenceRow &&
          other.id == this.id &&
          other.base == this.base &&
          other.quote == this.quote &&
          other.rateNumerator == this.rateNumerator &&
          other.rateDenominator == this.rateDenominator &&
          other.asOf == this.asOf &&
          other.origin == this.origin &&
          other.source == this.source &&
          other.userSupplied == this.userSupplied &&
          other.recordedAtUtc == this.recordedAtUtc &&
          other.ledgerRevision == this.ledgerRevision &&
          other.replacesId == this.replacesId);
}

class FxEvidenceCompanion extends UpdateCompanion<FxEvidenceRow> {
  final Value<String> id;
  final Value<String> base;
  final Value<String> quote;
  final Value<String> rateNumerator;
  final Value<String> rateDenominator;
  final Value<String> asOf;
  final Value<String> origin;
  final Value<String> source;
  final Value<bool> userSupplied;
  final Value<int> recordedAtUtc;
  final Value<int> ledgerRevision;
  final Value<String?> replacesId;
  final Value<int> rowid;
  const FxEvidenceCompanion({
    this.id = const Value.absent(),
    this.base = const Value.absent(),
    this.quote = const Value.absent(),
    this.rateNumerator = const Value.absent(),
    this.rateDenominator = const Value.absent(),
    this.asOf = const Value.absent(),
    this.origin = const Value.absent(),
    this.source = const Value.absent(),
    this.userSupplied = const Value.absent(),
    this.recordedAtUtc = const Value.absent(),
    this.ledgerRevision = const Value.absent(),
    this.replacesId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FxEvidenceCompanion.insert({
    required String id,
    required String base,
    required String quote,
    required String rateNumerator,
    required String rateDenominator,
    required String asOf,
    required String origin,
    required String source,
    required bool userSupplied,
    required int recordedAtUtc,
    required int ledgerRevision,
    this.replacesId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       base = Value(base),
       quote = Value(quote),
       rateNumerator = Value(rateNumerator),
       rateDenominator = Value(rateDenominator),
       asOf = Value(asOf),
       origin = Value(origin),
       source = Value(source),
       userSupplied = Value(userSupplied),
       recordedAtUtc = Value(recordedAtUtc),
       ledgerRevision = Value(ledgerRevision);
  static Insertable<FxEvidenceRow> custom({
    Expression<String>? id,
    Expression<String>? base,
    Expression<String>? quote,
    Expression<String>? rateNumerator,
    Expression<String>? rateDenominator,
    Expression<String>? asOf,
    Expression<String>? origin,
    Expression<String>? source,
    Expression<bool>? userSupplied,
    Expression<int>? recordedAtUtc,
    Expression<int>? ledgerRevision,
    Expression<String>? replacesId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (base != null) 'base': base,
      if (quote != null) 'quote': quote,
      if (rateNumerator != null) 'rate_numerator': rateNumerator,
      if (rateDenominator != null) 'rate_denominator': rateDenominator,
      if (asOf != null) 'as_of': asOf,
      if (origin != null) 'origin': origin,
      if (source != null) 'source': source,
      if (userSupplied != null) 'user_supplied': userSupplied,
      if (recordedAtUtc != null) 'recorded_at_utc': recordedAtUtc,
      if (ledgerRevision != null) 'ledger_revision': ledgerRevision,
      if (replacesId != null) 'replaces_id': replacesId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FxEvidenceCompanion copyWith({
    Value<String>? id,
    Value<String>? base,
    Value<String>? quote,
    Value<String>? rateNumerator,
    Value<String>? rateDenominator,
    Value<String>? asOf,
    Value<String>? origin,
    Value<String>? source,
    Value<bool>? userSupplied,
    Value<int>? recordedAtUtc,
    Value<int>? ledgerRevision,
    Value<String?>? replacesId,
    Value<int>? rowid,
  }) {
    return FxEvidenceCompanion(
      id: id ?? this.id,
      base: base ?? this.base,
      quote: quote ?? this.quote,
      rateNumerator: rateNumerator ?? this.rateNumerator,
      rateDenominator: rateDenominator ?? this.rateDenominator,
      asOf: asOf ?? this.asOf,
      origin: origin ?? this.origin,
      source: source ?? this.source,
      userSupplied: userSupplied ?? this.userSupplied,
      recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
      ledgerRevision: ledgerRevision ?? this.ledgerRevision,
      replacesId: replacesId ?? this.replacesId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (base.present) {
      map['base'] = Variable<String>(base.value);
    }
    if (quote.present) {
      map['quote'] = Variable<String>(quote.value);
    }
    if (rateNumerator.present) {
      map['rate_numerator'] = Variable<String>(rateNumerator.value);
    }
    if (rateDenominator.present) {
      map['rate_denominator'] = Variable<String>(rateDenominator.value);
    }
    if (asOf.present) {
      map['as_of'] = Variable<String>(asOf.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (userSupplied.present) {
      map['user_supplied'] = Variable<bool>(userSupplied.value);
    }
    if (recordedAtUtc.present) {
      map['recorded_at_utc'] = Variable<int>(recordedAtUtc.value);
    }
    if (ledgerRevision.present) {
      map['ledger_revision'] = Variable<int>(ledgerRevision.value);
    }
    if (replacesId.present) {
      map['replaces_id'] = Variable<String>(replacesId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FxEvidenceCompanion(')
          ..write('id: $id, ')
          ..write('base: $base, ')
          ..write('quote: $quote, ')
          ..write('rateNumerator: $rateNumerator, ')
          ..write('rateDenominator: $rateDenominator, ')
          ..write('asOf: $asOf, ')
          ..write('origin: $origin, ')
          ..write('source: $source, ')
          ..write('userSupplied: $userSupplied, ')
          ..write('recordedAtUtc: $recordedAtUtc, ')
          ..write('ledgerRevision: $ledgerRevision, ')
          ..write('replacesId: $replacesId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransferDetailsTableTable extends TransferDetailsTable
    with TableInfo<$TransferDetailsTableTable, TransferDetailRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransferDetailsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceAccountIdMeta = const VerificationMeta(
    'sourceAccountId',
  );
  @override
  late final GeneratedColumn<String> sourceAccountId = GeneratedColumn<String>(
    'source_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceUntrackedLabelMeta =
      const VerificationMeta('sourceUntrackedLabel');
  @override
  late final GeneratedColumn<String> sourceUntrackedLabel =
      GeneratedColumn<String>(
        'source_untracked_label',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _destinationAccountIdMeta =
      const VerificationMeta('destinationAccountId');
  @override
  late final GeneratedColumn<String> destinationAccountId =
      GeneratedColumn<String>(
        'destination_account_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _destinationUntrackedLabelMeta =
      const VerificationMeta('destinationUntrackedLabel');
  @override
  late final GeneratedColumn<String> destinationUntrackedLabel =
      GeneratedColumn<String>(
        'destination_untracked_label',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _isCompleteMeta = const VerificationMeta(
    'isComplete',
  );
  @override
  late final GeneratedColumn<bool> isComplete = GeneratedColumn<bool>(
    'is_complete',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_complete" IN (0, 1))',
    ),
  );
  static const VerificationMeta _sourceAmountMinorMeta = const VerificationMeta(
    'sourceAmountMinor',
  );
  @override
  late final GeneratedColumn<int> sourceAmountMinor = GeneratedColumn<int>(
    'source_amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceAmountCurrencyMeta =
      const VerificationMeta('sourceAmountCurrency');
  @override
  late final GeneratedColumn<String> sourceAmountCurrency =
      GeneratedColumn<String>(
        'source_amount_currency',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _destinationAmountMinorMeta =
      const VerificationMeta('destinationAmountMinor');
  @override
  late final GeneratedColumn<int> destinationAmountMinor = GeneratedColumn<int>(
    'destination_amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _destinationAmountCurrencyMeta =
      const VerificationMeta('destinationAmountCurrency');
  @override
  late final GeneratedColumn<String> destinationAmountCurrency =
      GeneratedColumn<String>(
        'destination_amount_currency',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _impliedRateBaseMeta = const VerificationMeta(
    'impliedRateBase',
  );
  @override
  late final GeneratedColumn<String> impliedRateBase = GeneratedColumn<String>(
    'implied_rate_base',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _impliedRateQuoteMeta = const VerificationMeta(
    'impliedRateQuote',
  );
  @override
  late final GeneratedColumn<String> impliedRateQuote = GeneratedColumn<String>(
    'implied_rate_quote',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _impliedRateNumeratorMeta =
      const VerificationMeta('impliedRateNumerator');
  @override
  late final GeneratedColumn<String> impliedRateNumerator =
      GeneratedColumn<String>(
        'implied_rate_numerator',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _impliedRateDenominatorMeta =
      const VerificationMeta('impliedRateDenominator');
  @override
  late final GeneratedColumn<String> impliedRateDenominator =
      GeneratedColumn<String>(
        'implied_rate_denominator',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _suppliedRateIdMeta = const VerificationMeta(
    'suppliedRateId',
  );
  @override
  late final GeneratedColumn<String> suppliedRateId = GeneratedColumn<String>(
    'supplied_rate_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _feeMinorMeta = const VerificationMeta(
    'feeMinor',
  );
  @override
  late final GeneratedColumn<int> feeMinor = GeneratedColumn<int>(
    'fee_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _feeCurrencyMeta = const VerificationMeta(
    'feeCurrency',
  );
  @override
  late final GeneratedColumn<String> feeCurrency = GeneratedColumn<String>(
    'fee_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _feeAccountIdMeta = const VerificationMeta(
    'feeAccountId',
  );
  @override
  late final GeneratedColumn<String> feeAccountId = GeneratedColumn<String>(
    'fee_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _saleKindMeta = const VerificationMeta(
    'saleKind',
  );
  @override
  late final GeneratedColumn<String> saleKind = GeneratedColumn<String>(
    'sale_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _salePreMinorMeta = const VerificationMeta(
    'salePreMinor',
  );
  @override
  late final GeneratedColumn<int> salePreMinor = GeneratedColumn<int>(
    'sale_pre_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _salePreCurrencyMeta = const VerificationMeta(
    'salePreCurrency',
  );
  @override
  late final GeneratedColumn<String> salePreCurrency = GeneratedColumn<String>(
    'sale_pre_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _saleRemovedMinorMeta = const VerificationMeta(
    'saleRemovedMinor',
  );
  @override
  late final GeneratedColumn<int> saleRemovedMinor = GeneratedColumn<int>(
    'sale_removed_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _saleRemovedCurrencyMeta =
      const VerificationMeta('saleRemovedCurrency');
  @override
  late final GeneratedColumn<String> saleRemovedCurrency =
      GeneratedColumn<String>(
        'sale_removed_currency',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _saleGrossMinorMeta = const VerificationMeta(
    'saleGrossMinor',
  );
  @override
  late final GeneratedColumn<int> saleGrossMinor = GeneratedColumn<int>(
    'sale_gross_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _saleGrossCurrencyMeta = const VerificationMeta(
    'saleGrossCurrency',
  );
  @override
  late final GeneratedColumn<String> saleGrossCurrency =
      GeneratedColumn<String>(
        'sale_gross_currency',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _saleNetMinorMeta = const VerificationMeta(
    'saleNetMinor',
  );
  @override
  late final GeneratedColumn<int> saleNetMinor = GeneratedColumn<int>(
    'sale_net_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _saleNetCurrencyMeta = const VerificationMeta(
    'saleNetCurrency',
  );
  @override
  late final GeneratedColumn<String> saleNetCurrency = GeneratedColumn<String>(
    'sale_net_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _saleFeeConfirmedMeta = const VerificationMeta(
    'saleFeeConfirmed',
  );
  @override
  late final GeneratedColumn<bool> saleFeeConfirmed = GeneratedColumn<bool>(
    'sale_fee_confirmed',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sale_fee_confirmed" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    operationId,
    revision,
    sourceAccountId,
    sourceUntrackedLabel,
    destinationAccountId,
    destinationUntrackedLabel,
    isComplete,
    sourceAmountMinor,
    sourceAmountCurrency,
    destinationAmountMinor,
    destinationAmountCurrency,
    impliedRateBase,
    impliedRateQuote,
    impliedRateNumerator,
    impliedRateDenominator,
    suppliedRateId,
    feeMinor,
    feeCurrency,
    feeAccountId,
    saleKind,
    salePreMinor,
    salePreCurrency,
    saleRemovedMinor,
    saleRemovedCurrency,
    saleGrossMinor,
    saleGrossCurrency,
    saleNetMinor,
    saleNetCurrency,
    saleFeeConfirmed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transfer_details';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransferDetailRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('source_account_id')) {
      context.handle(
        _sourceAccountIdMeta,
        sourceAccountId.isAcceptableOrUnknown(
          data['source_account_id']!,
          _sourceAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('source_untracked_label')) {
      context.handle(
        _sourceUntrackedLabelMeta,
        sourceUntrackedLabel.isAcceptableOrUnknown(
          data['source_untracked_label']!,
          _sourceUntrackedLabelMeta,
        ),
      );
    }
    if (data.containsKey('destination_account_id')) {
      context.handle(
        _destinationAccountIdMeta,
        destinationAccountId.isAcceptableOrUnknown(
          data['destination_account_id']!,
          _destinationAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('destination_untracked_label')) {
      context.handle(
        _destinationUntrackedLabelMeta,
        destinationUntrackedLabel.isAcceptableOrUnknown(
          data['destination_untracked_label']!,
          _destinationUntrackedLabelMeta,
        ),
      );
    }
    if (data.containsKey('is_complete')) {
      context.handle(
        _isCompleteMeta,
        isComplete.isAcceptableOrUnknown(data['is_complete']!, _isCompleteMeta),
      );
    } else if (isInserting) {
      context.missing(_isCompleteMeta);
    }
    if (data.containsKey('source_amount_minor')) {
      context.handle(
        _sourceAmountMinorMeta,
        sourceAmountMinor.isAcceptableOrUnknown(
          data['source_amount_minor']!,
          _sourceAmountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceAmountMinorMeta);
    }
    if (data.containsKey('source_amount_currency')) {
      context.handle(
        _sourceAmountCurrencyMeta,
        sourceAmountCurrency.isAcceptableOrUnknown(
          data['source_amount_currency']!,
          _sourceAmountCurrencyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceAmountCurrencyMeta);
    }
    if (data.containsKey('destination_amount_minor')) {
      context.handle(
        _destinationAmountMinorMeta,
        destinationAmountMinor.isAcceptableOrUnknown(
          data['destination_amount_minor']!,
          _destinationAmountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_destinationAmountMinorMeta);
    }
    if (data.containsKey('destination_amount_currency')) {
      context.handle(
        _destinationAmountCurrencyMeta,
        destinationAmountCurrency.isAcceptableOrUnknown(
          data['destination_amount_currency']!,
          _destinationAmountCurrencyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_destinationAmountCurrencyMeta);
    }
    if (data.containsKey('implied_rate_base')) {
      context.handle(
        _impliedRateBaseMeta,
        impliedRateBase.isAcceptableOrUnknown(
          data['implied_rate_base']!,
          _impliedRateBaseMeta,
        ),
      );
    }
    if (data.containsKey('implied_rate_quote')) {
      context.handle(
        _impliedRateQuoteMeta,
        impliedRateQuote.isAcceptableOrUnknown(
          data['implied_rate_quote']!,
          _impliedRateQuoteMeta,
        ),
      );
    }
    if (data.containsKey('implied_rate_numerator')) {
      context.handle(
        _impliedRateNumeratorMeta,
        impliedRateNumerator.isAcceptableOrUnknown(
          data['implied_rate_numerator']!,
          _impliedRateNumeratorMeta,
        ),
      );
    }
    if (data.containsKey('implied_rate_denominator')) {
      context.handle(
        _impliedRateDenominatorMeta,
        impliedRateDenominator.isAcceptableOrUnknown(
          data['implied_rate_denominator']!,
          _impliedRateDenominatorMeta,
        ),
      );
    }
    if (data.containsKey('supplied_rate_id')) {
      context.handle(
        _suppliedRateIdMeta,
        suppliedRateId.isAcceptableOrUnknown(
          data['supplied_rate_id']!,
          _suppliedRateIdMeta,
        ),
      );
    }
    if (data.containsKey('fee_minor')) {
      context.handle(
        _feeMinorMeta,
        feeMinor.isAcceptableOrUnknown(data['fee_minor']!, _feeMinorMeta),
      );
    }
    if (data.containsKey('fee_currency')) {
      context.handle(
        _feeCurrencyMeta,
        feeCurrency.isAcceptableOrUnknown(
          data['fee_currency']!,
          _feeCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('fee_account_id')) {
      context.handle(
        _feeAccountIdMeta,
        feeAccountId.isAcceptableOrUnknown(
          data['fee_account_id']!,
          _feeAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('sale_kind')) {
      context.handle(
        _saleKindMeta,
        saleKind.isAcceptableOrUnknown(data['sale_kind']!, _saleKindMeta),
      );
    }
    if (data.containsKey('sale_pre_minor')) {
      context.handle(
        _salePreMinorMeta,
        salePreMinor.isAcceptableOrUnknown(
          data['sale_pre_minor']!,
          _salePreMinorMeta,
        ),
      );
    }
    if (data.containsKey('sale_pre_currency')) {
      context.handle(
        _salePreCurrencyMeta,
        salePreCurrency.isAcceptableOrUnknown(
          data['sale_pre_currency']!,
          _salePreCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('sale_removed_minor')) {
      context.handle(
        _saleRemovedMinorMeta,
        saleRemovedMinor.isAcceptableOrUnknown(
          data['sale_removed_minor']!,
          _saleRemovedMinorMeta,
        ),
      );
    }
    if (data.containsKey('sale_removed_currency')) {
      context.handle(
        _saleRemovedCurrencyMeta,
        saleRemovedCurrency.isAcceptableOrUnknown(
          data['sale_removed_currency']!,
          _saleRemovedCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('sale_gross_minor')) {
      context.handle(
        _saleGrossMinorMeta,
        saleGrossMinor.isAcceptableOrUnknown(
          data['sale_gross_minor']!,
          _saleGrossMinorMeta,
        ),
      );
    }
    if (data.containsKey('sale_gross_currency')) {
      context.handle(
        _saleGrossCurrencyMeta,
        saleGrossCurrency.isAcceptableOrUnknown(
          data['sale_gross_currency']!,
          _saleGrossCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('sale_net_minor')) {
      context.handle(
        _saleNetMinorMeta,
        saleNetMinor.isAcceptableOrUnknown(
          data['sale_net_minor']!,
          _saleNetMinorMeta,
        ),
      );
    }
    if (data.containsKey('sale_net_currency')) {
      context.handle(
        _saleNetCurrencyMeta,
        saleNetCurrency.isAcceptableOrUnknown(
          data['sale_net_currency']!,
          _saleNetCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('sale_fee_confirmed')) {
      context.handle(
        _saleFeeConfirmedMeta,
        saleFeeConfirmed.isAcceptableOrUnknown(
          data['sale_fee_confirmed']!,
          _saleFeeConfirmedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {operationId, revision};
  @override
  TransferDetailRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransferDetailRow(
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      sourceAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_account_id'],
      ),
      sourceUntrackedLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_untracked_label'],
      ),
      destinationAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}destination_account_id'],
      ),
      destinationUntrackedLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}destination_untracked_label'],
      ),
      isComplete: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_complete'],
      )!,
      sourceAmountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_amount_minor'],
      )!,
      sourceAmountCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_amount_currency'],
      )!,
      destinationAmountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}destination_amount_minor'],
      )!,
      destinationAmountCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}destination_amount_currency'],
      )!,
      impliedRateBase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}implied_rate_base'],
      ),
      impliedRateQuote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}implied_rate_quote'],
      ),
      impliedRateNumerator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}implied_rate_numerator'],
      ),
      impliedRateDenominator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}implied_rate_denominator'],
      ),
      suppliedRateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supplied_rate_id'],
      ),
      feeMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fee_minor'],
      ),
      feeCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fee_currency'],
      ),
      feeAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fee_account_id'],
      ),
      saleKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_kind'],
      ),
      salePreMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sale_pre_minor'],
      ),
      salePreCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_pre_currency'],
      ),
      saleRemovedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sale_removed_minor'],
      ),
      saleRemovedCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_removed_currency'],
      ),
      saleGrossMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sale_gross_minor'],
      ),
      saleGrossCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_gross_currency'],
      ),
      saleNetMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sale_net_minor'],
      ),
      saleNetCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_net_currency'],
      ),
      saleFeeConfirmed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sale_fee_confirmed'],
      ),
    );
  }

  @override
  $TransferDetailsTableTable createAlias(String alias) {
    return $TransferDetailsTableTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class TransferDetailRow extends DataClass
    implements Insertable<TransferDetailRow> {
  final String operationId;
  final int revision;
  final String? sourceAccountId;
  final String? sourceUntrackedLabel;
  final String? destinationAccountId;
  final String? destinationUntrackedLabel;
  final bool isComplete;
  final int sourceAmountMinor;
  final String sourceAmountCurrency;
  final int destinationAmountMinor;
  final String destinationAmountCurrency;
  final String? impliedRateBase;
  final String? impliedRateQuote;
  final String? impliedRateNumerator;
  final String? impliedRateDenominator;
  final String? suppliedRateId;
  final int? feeMinor;
  final String? feeCurrency;
  final String? feeAccountId;
  final String? saleKind;
  final int? salePreMinor;
  final String? salePreCurrency;
  final int? saleRemovedMinor;
  final String? saleRemovedCurrency;
  final int? saleGrossMinor;
  final String? saleGrossCurrency;
  final int? saleNetMinor;
  final String? saleNetCurrency;
  final bool? saleFeeConfirmed;
  const TransferDetailRow({
    required this.operationId,
    required this.revision,
    this.sourceAccountId,
    this.sourceUntrackedLabel,
    this.destinationAccountId,
    this.destinationUntrackedLabel,
    required this.isComplete,
    required this.sourceAmountMinor,
    required this.sourceAmountCurrency,
    required this.destinationAmountMinor,
    required this.destinationAmountCurrency,
    this.impliedRateBase,
    this.impliedRateQuote,
    this.impliedRateNumerator,
    this.impliedRateDenominator,
    this.suppliedRateId,
    this.feeMinor,
    this.feeCurrency,
    this.feeAccountId,
    this.saleKind,
    this.salePreMinor,
    this.salePreCurrency,
    this.saleRemovedMinor,
    this.saleRemovedCurrency,
    this.saleGrossMinor,
    this.saleGrossCurrency,
    this.saleNetMinor,
    this.saleNetCurrency,
    this.saleFeeConfirmed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || sourceAccountId != null) {
      map['source_account_id'] = Variable<String>(sourceAccountId);
    }
    if (!nullToAbsent || sourceUntrackedLabel != null) {
      map['source_untracked_label'] = Variable<String>(sourceUntrackedLabel);
    }
    if (!nullToAbsent || destinationAccountId != null) {
      map['destination_account_id'] = Variable<String>(destinationAccountId);
    }
    if (!nullToAbsent || destinationUntrackedLabel != null) {
      map['destination_untracked_label'] = Variable<String>(
        destinationUntrackedLabel,
      );
    }
    map['is_complete'] = Variable<bool>(isComplete);
    map['source_amount_minor'] = Variable<int>(sourceAmountMinor);
    map['source_amount_currency'] = Variable<String>(sourceAmountCurrency);
    map['destination_amount_minor'] = Variable<int>(destinationAmountMinor);
    map['destination_amount_currency'] = Variable<String>(
      destinationAmountCurrency,
    );
    if (!nullToAbsent || impliedRateBase != null) {
      map['implied_rate_base'] = Variable<String>(impliedRateBase);
    }
    if (!nullToAbsent || impliedRateQuote != null) {
      map['implied_rate_quote'] = Variable<String>(impliedRateQuote);
    }
    if (!nullToAbsent || impliedRateNumerator != null) {
      map['implied_rate_numerator'] = Variable<String>(impliedRateNumerator);
    }
    if (!nullToAbsent || impliedRateDenominator != null) {
      map['implied_rate_denominator'] = Variable<String>(
        impliedRateDenominator,
      );
    }
    if (!nullToAbsent || suppliedRateId != null) {
      map['supplied_rate_id'] = Variable<String>(suppliedRateId);
    }
    if (!nullToAbsent || feeMinor != null) {
      map['fee_minor'] = Variable<int>(feeMinor);
    }
    if (!nullToAbsent || feeCurrency != null) {
      map['fee_currency'] = Variable<String>(feeCurrency);
    }
    if (!nullToAbsent || feeAccountId != null) {
      map['fee_account_id'] = Variable<String>(feeAccountId);
    }
    if (!nullToAbsent || saleKind != null) {
      map['sale_kind'] = Variable<String>(saleKind);
    }
    if (!nullToAbsent || salePreMinor != null) {
      map['sale_pre_minor'] = Variable<int>(salePreMinor);
    }
    if (!nullToAbsent || salePreCurrency != null) {
      map['sale_pre_currency'] = Variable<String>(salePreCurrency);
    }
    if (!nullToAbsent || saleRemovedMinor != null) {
      map['sale_removed_minor'] = Variable<int>(saleRemovedMinor);
    }
    if (!nullToAbsent || saleRemovedCurrency != null) {
      map['sale_removed_currency'] = Variable<String>(saleRemovedCurrency);
    }
    if (!nullToAbsent || saleGrossMinor != null) {
      map['sale_gross_minor'] = Variable<int>(saleGrossMinor);
    }
    if (!nullToAbsent || saleGrossCurrency != null) {
      map['sale_gross_currency'] = Variable<String>(saleGrossCurrency);
    }
    if (!nullToAbsent || saleNetMinor != null) {
      map['sale_net_minor'] = Variable<int>(saleNetMinor);
    }
    if (!nullToAbsent || saleNetCurrency != null) {
      map['sale_net_currency'] = Variable<String>(saleNetCurrency);
    }
    if (!nullToAbsent || saleFeeConfirmed != null) {
      map['sale_fee_confirmed'] = Variable<bool>(saleFeeConfirmed);
    }
    return map;
  }

  TransferDetailsTableCompanion toCompanion(bool nullToAbsent) {
    return TransferDetailsTableCompanion(
      operationId: Value(operationId),
      revision: Value(revision),
      sourceAccountId: sourceAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceAccountId),
      sourceUntrackedLabel: sourceUntrackedLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceUntrackedLabel),
      destinationAccountId: destinationAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(destinationAccountId),
      destinationUntrackedLabel:
          destinationUntrackedLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(destinationUntrackedLabel),
      isComplete: Value(isComplete),
      sourceAmountMinor: Value(sourceAmountMinor),
      sourceAmountCurrency: Value(sourceAmountCurrency),
      destinationAmountMinor: Value(destinationAmountMinor),
      destinationAmountCurrency: Value(destinationAmountCurrency),
      impliedRateBase: impliedRateBase == null && nullToAbsent
          ? const Value.absent()
          : Value(impliedRateBase),
      impliedRateQuote: impliedRateQuote == null && nullToAbsent
          ? const Value.absent()
          : Value(impliedRateQuote),
      impliedRateNumerator: impliedRateNumerator == null && nullToAbsent
          ? const Value.absent()
          : Value(impliedRateNumerator),
      impliedRateDenominator: impliedRateDenominator == null && nullToAbsent
          ? const Value.absent()
          : Value(impliedRateDenominator),
      suppliedRateId: suppliedRateId == null && nullToAbsent
          ? const Value.absent()
          : Value(suppliedRateId),
      feeMinor: feeMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(feeMinor),
      feeCurrency: feeCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(feeCurrency),
      feeAccountId: feeAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(feeAccountId),
      saleKind: saleKind == null && nullToAbsent
          ? const Value.absent()
          : Value(saleKind),
      salePreMinor: salePreMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(salePreMinor),
      salePreCurrency: salePreCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(salePreCurrency),
      saleRemovedMinor: saleRemovedMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(saleRemovedMinor),
      saleRemovedCurrency: saleRemovedCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(saleRemovedCurrency),
      saleGrossMinor: saleGrossMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(saleGrossMinor),
      saleGrossCurrency: saleGrossCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(saleGrossCurrency),
      saleNetMinor: saleNetMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(saleNetMinor),
      saleNetCurrency: saleNetCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(saleNetCurrency),
      saleFeeConfirmed: saleFeeConfirmed == null && nullToAbsent
          ? const Value.absent()
          : Value(saleFeeConfirmed),
    );
  }

  factory TransferDetailRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransferDetailRow(
      operationId: serializer.fromJson<String>(json['operationId']),
      revision: serializer.fromJson<int>(json['revision']),
      sourceAccountId: serializer.fromJson<String?>(json['sourceAccountId']),
      sourceUntrackedLabel: serializer.fromJson<String?>(
        json['sourceUntrackedLabel'],
      ),
      destinationAccountId: serializer.fromJson<String?>(
        json['destinationAccountId'],
      ),
      destinationUntrackedLabel: serializer.fromJson<String?>(
        json['destinationUntrackedLabel'],
      ),
      isComplete: serializer.fromJson<bool>(json['isComplete']),
      sourceAmountMinor: serializer.fromJson<int>(json['sourceAmountMinor']),
      sourceAmountCurrency: serializer.fromJson<String>(
        json['sourceAmountCurrency'],
      ),
      destinationAmountMinor: serializer.fromJson<int>(
        json['destinationAmountMinor'],
      ),
      destinationAmountCurrency: serializer.fromJson<String>(
        json['destinationAmountCurrency'],
      ),
      impliedRateBase: serializer.fromJson<String?>(json['impliedRateBase']),
      impliedRateQuote: serializer.fromJson<String?>(json['impliedRateQuote']),
      impliedRateNumerator: serializer.fromJson<String?>(
        json['impliedRateNumerator'],
      ),
      impliedRateDenominator: serializer.fromJson<String?>(
        json['impliedRateDenominator'],
      ),
      suppliedRateId: serializer.fromJson<String?>(json['suppliedRateId']),
      feeMinor: serializer.fromJson<int?>(json['feeMinor']),
      feeCurrency: serializer.fromJson<String?>(json['feeCurrency']),
      feeAccountId: serializer.fromJson<String?>(json['feeAccountId']),
      saleKind: serializer.fromJson<String?>(json['saleKind']),
      salePreMinor: serializer.fromJson<int?>(json['salePreMinor']),
      salePreCurrency: serializer.fromJson<String?>(json['salePreCurrency']),
      saleRemovedMinor: serializer.fromJson<int?>(json['saleRemovedMinor']),
      saleRemovedCurrency: serializer.fromJson<String?>(
        json['saleRemovedCurrency'],
      ),
      saleGrossMinor: serializer.fromJson<int?>(json['saleGrossMinor']),
      saleGrossCurrency: serializer.fromJson<String?>(
        json['saleGrossCurrency'],
      ),
      saleNetMinor: serializer.fromJson<int?>(json['saleNetMinor']),
      saleNetCurrency: serializer.fromJson<String?>(json['saleNetCurrency']),
      saleFeeConfirmed: serializer.fromJson<bool?>(json['saleFeeConfirmed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'revision': serializer.toJson<int>(revision),
      'sourceAccountId': serializer.toJson<String?>(sourceAccountId),
      'sourceUntrackedLabel': serializer.toJson<String?>(sourceUntrackedLabel),
      'destinationAccountId': serializer.toJson<String?>(destinationAccountId),
      'destinationUntrackedLabel': serializer.toJson<String?>(
        destinationUntrackedLabel,
      ),
      'isComplete': serializer.toJson<bool>(isComplete),
      'sourceAmountMinor': serializer.toJson<int>(sourceAmountMinor),
      'sourceAmountCurrency': serializer.toJson<String>(sourceAmountCurrency),
      'destinationAmountMinor': serializer.toJson<int>(destinationAmountMinor),
      'destinationAmountCurrency': serializer.toJson<String>(
        destinationAmountCurrency,
      ),
      'impliedRateBase': serializer.toJson<String?>(impliedRateBase),
      'impliedRateQuote': serializer.toJson<String?>(impliedRateQuote),
      'impliedRateNumerator': serializer.toJson<String?>(impliedRateNumerator),
      'impliedRateDenominator': serializer.toJson<String?>(
        impliedRateDenominator,
      ),
      'suppliedRateId': serializer.toJson<String?>(suppliedRateId),
      'feeMinor': serializer.toJson<int?>(feeMinor),
      'feeCurrency': serializer.toJson<String?>(feeCurrency),
      'feeAccountId': serializer.toJson<String?>(feeAccountId),
      'saleKind': serializer.toJson<String?>(saleKind),
      'salePreMinor': serializer.toJson<int?>(salePreMinor),
      'salePreCurrency': serializer.toJson<String?>(salePreCurrency),
      'saleRemovedMinor': serializer.toJson<int?>(saleRemovedMinor),
      'saleRemovedCurrency': serializer.toJson<String?>(saleRemovedCurrency),
      'saleGrossMinor': serializer.toJson<int?>(saleGrossMinor),
      'saleGrossCurrency': serializer.toJson<String?>(saleGrossCurrency),
      'saleNetMinor': serializer.toJson<int?>(saleNetMinor),
      'saleNetCurrency': serializer.toJson<String?>(saleNetCurrency),
      'saleFeeConfirmed': serializer.toJson<bool?>(saleFeeConfirmed),
    };
  }

  TransferDetailRow copyWith({
    String? operationId,
    int? revision,
    Value<String?> sourceAccountId = const Value.absent(),
    Value<String?> sourceUntrackedLabel = const Value.absent(),
    Value<String?> destinationAccountId = const Value.absent(),
    Value<String?> destinationUntrackedLabel = const Value.absent(),
    bool? isComplete,
    int? sourceAmountMinor,
    String? sourceAmountCurrency,
    int? destinationAmountMinor,
    String? destinationAmountCurrency,
    Value<String?> impliedRateBase = const Value.absent(),
    Value<String?> impliedRateQuote = const Value.absent(),
    Value<String?> impliedRateNumerator = const Value.absent(),
    Value<String?> impliedRateDenominator = const Value.absent(),
    Value<String?> suppliedRateId = const Value.absent(),
    Value<int?> feeMinor = const Value.absent(),
    Value<String?> feeCurrency = const Value.absent(),
    Value<String?> feeAccountId = const Value.absent(),
    Value<String?> saleKind = const Value.absent(),
    Value<int?> salePreMinor = const Value.absent(),
    Value<String?> salePreCurrency = const Value.absent(),
    Value<int?> saleRemovedMinor = const Value.absent(),
    Value<String?> saleRemovedCurrency = const Value.absent(),
    Value<int?> saleGrossMinor = const Value.absent(),
    Value<String?> saleGrossCurrency = const Value.absent(),
    Value<int?> saleNetMinor = const Value.absent(),
    Value<String?> saleNetCurrency = const Value.absent(),
    Value<bool?> saleFeeConfirmed = const Value.absent(),
  }) => TransferDetailRow(
    operationId: operationId ?? this.operationId,
    revision: revision ?? this.revision,
    sourceAccountId: sourceAccountId.present
        ? sourceAccountId.value
        : this.sourceAccountId,
    sourceUntrackedLabel: sourceUntrackedLabel.present
        ? sourceUntrackedLabel.value
        : this.sourceUntrackedLabel,
    destinationAccountId: destinationAccountId.present
        ? destinationAccountId.value
        : this.destinationAccountId,
    destinationUntrackedLabel: destinationUntrackedLabel.present
        ? destinationUntrackedLabel.value
        : this.destinationUntrackedLabel,
    isComplete: isComplete ?? this.isComplete,
    sourceAmountMinor: sourceAmountMinor ?? this.sourceAmountMinor,
    sourceAmountCurrency: sourceAmountCurrency ?? this.sourceAmountCurrency,
    destinationAmountMinor:
        destinationAmountMinor ?? this.destinationAmountMinor,
    destinationAmountCurrency:
        destinationAmountCurrency ?? this.destinationAmountCurrency,
    impliedRateBase: impliedRateBase.present
        ? impliedRateBase.value
        : this.impliedRateBase,
    impliedRateQuote: impliedRateQuote.present
        ? impliedRateQuote.value
        : this.impliedRateQuote,
    impliedRateNumerator: impliedRateNumerator.present
        ? impliedRateNumerator.value
        : this.impliedRateNumerator,
    impliedRateDenominator: impliedRateDenominator.present
        ? impliedRateDenominator.value
        : this.impliedRateDenominator,
    suppliedRateId: suppliedRateId.present
        ? suppliedRateId.value
        : this.suppliedRateId,
    feeMinor: feeMinor.present ? feeMinor.value : this.feeMinor,
    feeCurrency: feeCurrency.present ? feeCurrency.value : this.feeCurrency,
    feeAccountId: feeAccountId.present ? feeAccountId.value : this.feeAccountId,
    saleKind: saleKind.present ? saleKind.value : this.saleKind,
    salePreMinor: salePreMinor.present ? salePreMinor.value : this.salePreMinor,
    salePreCurrency: salePreCurrency.present
        ? salePreCurrency.value
        : this.salePreCurrency,
    saleRemovedMinor: saleRemovedMinor.present
        ? saleRemovedMinor.value
        : this.saleRemovedMinor,
    saleRemovedCurrency: saleRemovedCurrency.present
        ? saleRemovedCurrency.value
        : this.saleRemovedCurrency,
    saleGrossMinor: saleGrossMinor.present
        ? saleGrossMinor.value
        : this.saleGrossMinor,
    saleGrossCurrency: saleGrossCurrency.present
        ? saleGrossCurrency.value
        : this.saleGrossCurrency,
    saleNetMinor: saleNetMinor.present ? saleNetMinor.value : this.saleNetMinor,
    saleNetCurrency: saleNetCurrency.present
        ? saleNetCurrency.value
        : this.saleNetCurrency,
    saleFeeConfirmed: saleFeeConfirmed.present
        ? saleFeeConfirmed.value
        : this.saleFeeConfirmed,
  );
  TransferDetailRow copyWithCompanion(TransferDetailsTableCompanion data) {
    return TransferDetailRow(
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      revision: data.revision.present ? data.revision.value : this.revision,
      sourceAccountId: data.sourceAccountId.present
          ? data.sourceAccountId.value
          : this.sourceAccountId,
      sourceUntrackedLabel: data.sourceUntrackedLabel.present
          ? data.sourceUntrackedLabel.value
          : this.sourceUntrackedLabel,
      destinationAccountId: data.destinationAccountId.present
          ? data.destinationAccountId.value
          : this.destinationAccountId,
      destinationUntrackedLabel: data.destinationUntrackedLabel.present
          ? data.destinationUntrackedLabel.value
          : this.destinationUntrackedLabel,
      isComplete: data.isComplete.present
          ? data.isComplete.value
          : this.isComplete,
      sourceAmountMinor: data.sourceAmountMinor.present
          ? data.sourceAmountMinor.value
          : this.sourceAmountMinor,
      sourceAmountCurrency: data.sourceAmountCurrency.present
          ? data.sourceAmountCurrency.value
          : this.sourceAmountCurrency,
      destinationAmountMinor: data.destinationAmountMinor.present
          ? data.destinationAmountMinor.value
          : this.destinationAmountMinor,
      destinationAmountCurrency: data.destinationAmountCurrency.present
          ? data.destinationAmountCurrency.value
          : this.destinationAmountCurrency,
      impliedRateBase: data.impliedRateBase.present
          ? data.impliedRateBase.value
          : this.impliedRateBase,
      impliedRateQuote: data.impliedRateQuote.present
          ? data.impliedRateQuote.value
          : this.impliedRateQuote,
      impliedRateNumerator: data.impliedRateNumerator.present
          ? data.impliedRateNumerator.value
          : this.impliedRateNumerator,
      impliedRateDenominator: data.impliedRateDenominator.present
          ? data.impliedRateDenominator.value
          : this.impliedRateDenominator,
      suppliedRateId: data.suppliedRateId.present
          ? data.suppliedRateId.value
          : this.suppliedRateId,
      feeMinor: data.feeMinor.present ? data.feeMinor.value : this.feeMinor,
      feeCurrency: data.feeCurrency.present
          ? data.feeCurrency.value
          : this.feeCurrency,
      feeAccountId: data.feeAccountId.present
          ? data.feeAccountId.value
          : this.feeAccountId,
      saleKind: data.saleKind.present ? data.saleKind.value : this.saleKind,
      salePreMinor: data.salePreMinor.present
          ? data.salePreMinor.value
          : this.salePreMinor,
      salePreCurrency: data.salePreCurrency.present
          ? data.salePreCurrency.value
          : this.salePreCurrency,
      saleRemovedMinor: data.saleRemovedMinor.present
          ? data.saleRemovedMinor.value
          : this.saleRemovedMinor,
      saleRemovedCurrency: data.saleRemovedCurrency.present
          ? data.saleRemovedCurrency.value
          : this.saleRemovedCurrency,
      saleGrossMinor: data.saleGrossMinor.present
          ? data.saleGrossMinor.value
          : this.saleGrossMinor,
      saleGrossCurrency: data.saleGrossCurrency.present
          ? data.saleGrossCurrency.value
          : this.saleGrossCurrency,
      saleNetMinor: data.saleNetMinor.present
          ? data.saleNetMinor.value
          : this.saleNetMinor,
      saleNetCurrency: data.saleNetCurrency.present
          ? data.saleNetCurrency.value
          : this.saleNetCurrency,
      saleFeeConfirmed: data.saleFeeConfirmed.present
          ? data.saleFeeConfirmed.value
          : this.saleFeeConfirmed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransferDetailRow(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('sourceAccountId: $sourceAccountId, ')
          ..write('sourceUntrackedLabel: $sourceUntrackedLabel, ')
          ..write('destinationAccountId: $destinationAccountId, ')
          ..write('destinationUntrackedLabel: $destinationUntrackedLabel, ')
          ..write('isComplete: $isComplete, ')
          ..write('sourceAmountMinor: $sourceAmountMinor, ')
          ..write('sourceAmountCurrency: $sourceAmountCurrency, ')
          ..write('destinationAmountMinor: $destinationAmountMinor, ')
          ..write('destinationAmountCurrency: $destinationAmountCurrency, ')
          ..write('impliedRateBase: $impliedRateBase, ')
          ..write('impliedRateQuote: $impliedRateQuote, ')
          ..write('impliedRateNumerator: $impliedRateNumerator, ')
          ..write('impliedRateDenominator: $impliedRateDenominator, ')
          ..write('suppliedRateId: $suppliedRateId, ')
          ..write('feeMinor: $feeMinor, ')
          ..write('feeCurrency: $feeCurrency, ')
          ..write('feeAccountId: $feeAccountId, ')
          ..write('saleKind: $saleKind, ')
          ..write('salePreMinor: $salePreMinor, ')
          ..write('salePreCurrency: $salePreCurrency, ')
          ..write('saleRemovedMinor: $saleRemovedMinor, ')
          ..write('saleRemovedCurrency: $saleRemovedCurrency, ')
          ..write('saleGrossMinor: $saleGrossMinor, ')
          ..write('saleGrossCurrency: $saleGrossCurrency, ')
          ..write('saleNetMinor: $saleNetMinor, ')
          ..write('saleNetCurrency: $saleNetCurrency, ')
          ..write('saleFeeConfirmed: $saleFeeConfirmed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    operationId,
    revision,
    sourceAccountId,
    sourceUntrackedLabel,
    destinationAccountId,
    destinationUntrackedLabel,
    isComplete,
    sourceAmountMinor,
    sourceAmountCurrency,
    destinationAmountMinor,
    destinationAmountCurrency,
    impliedRateBase,
    impliedRateQuote,
    impliedRateNumerator,
    impliedRateDenominator,
    suppliedRateId,
    feeMinor,
    feeCurrency,
    feeAccountId,
    saleKind,
    salePreMinor,
    salePreCurrency,
    saleRemovedMinor,
    saleRemovedCurrency,
    saleGrossMinor,
    saleGrossCurrency,
    saleNetMinor,
    saleNetCurrency,
    saleFeeConfirmed,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransferDetailRow &&
          other.operationId == this.operationId &&
          other.revision == this.revision &&
          other.sourceAccountId == this.sourceAccountId &&
          other.sourceUntrackedLabel == this.sourceUntrackedLabel &&
          other.destinationAccountId == this.destinationAccountId &&
          other.destinationUntrackedLabel == this.destinationUntrackedLabel &&
          other.isComplete == this.isComplete &&
          other.sourceAmountMinor == this.sourceAmountMinor &&
          other.sourceAmountCurrency == this.sourceAmountCurrency &&
          other.destinationAmountMinor == this.destinationAmountMinor &&
          other.destinationAmountCurrency == this.destinationAmountCurrency &&
          other.impliedRateBase == this.impliedRateBase &&
          other.impliedRateQuote == this.impliedRateQuote &&
          other.impliedRateNumerator == this.impliedRateNumerator &&
          other.impliedRateDenominator == this.impliedRateDenominator &&
          other.suppliedRateId == this.suppliedRateId &&
          other.feeMinor == this.feeMinor &&
          other.feeCurrency == this.feeCurrency &&
          other.feeAccountId == this.feeAccountId &&
          other.saleKind == this.saleKind &&
          other.salePreMinor == this.salePreMinor &&
          other.salePreCurrency == this.salePreCurrency &&
          other.saleRemovedMinor == this.saleRemovedMinor &&
          other.saleRemovedCurrency == this.saleRemovedCurrency &&
          other.saleGrossMinor == this.saleGrossMinor &&
          other.saleGrossCurrency == this.saleGrossCurrency &&
          other.saleNetMinor == this.saleNetMinor &&
          other.saleNetCurrency == this.saleNetCurrency &&
          other.saleFeeConfirmed == this.saleFeeConfirmed);
}

class TransferDetailsTableCompanion extends UpdateCompanion<TransferDetailRow> {
  final Value<String> operationId;
  final Value<int> revision;
  final Value<String?> sourceAccountId;
  final Value<String?> sourceUntrackedLabel;
  final Value<String?> destinationAccountId;
  final Value<String?> destinationUntrackedLabel;
  final Value<bool> isComplete;
  final Value<int> sourceAmountMinor;
  final Value<String> sourceAmountCurrency;
  final Value<int> destinationAmountMinor;
  final Value<String> destinationAmountCurrency;
  final Value<String?> impliedRateBase;
  final Value<String?> impliedRateQuote;
  final Value<String?> impliedRateNumerator;
  final Value<String?> impliedRateDenominator;
  final Value<String?> suppliedRateId;
  final Value<int?> feeMinor;
  final Value<String?> feeCurrency;
  final Value<String?> feeAccountId;
  final Value<String?> saleKind;
  final Value<int?> salePreMinor;
  final Value<String?> salePreCurrency;
  final Value<int?> saleRemovedMinor;
  final Value<String?> saleRemovedCurrency;
  final Value<int?> saleGrossMinor;
  final Value<String?> saleGrossCurrency;
  final Value<int?> saleNetMinor;
  final Value<String?> saleNetCurrency;
  final Value<bool?> saleFeeConfirmed;
  final Value<int> rowid;
  const TransferDetailsTableCompanion({
    this.operationId = const Value.absent(),
    this.revision = const Value.absent(),
    this.sourceAccountId = const Value.absent(),
    this.sourceUntrackedLabel = const Value.absent(),
    this.destinationAccountId = const Value.absent(),
    this.destinationUntrackedLabel = const Value.absent(),
    this.isComplete = const Value.absent(),
    this.sourceAmountMinor = const Value.absent(),
    this.sourceAmountCurrency = const Value.absent(),
    this.destinationAmountMinor = const Value.absent(),
    this.destinationAmountCurrency = const Value.absent(),
    this.impliedRateBase = const Value.absent(),
    this.impliedRateQuote = const Value.absent(),
    this.impliedRateNumerator = const Value.absent(),
    this.impliedRateDenominator = const Value.absent(),
    this.suppliedRateId = const Value.absent(),
    this.feeMinor = const Value.absent(),
    this.feeCurrency = const Value.absent(),
    this.feeAccountId = const Value.absent(),
    this.saleKind = const Value.absent(),
    this.salePreMinor = const Value.absent(),
    this.salePreCurrency = const Value.absent(),
    this.saleRemovedMinor = const Value.absent(),
    this.saleRemovedCurrency = const Value.absent(),
    this.saleGrossMinor = const Value.absent(),
    this.saleGrossCurrency = const Value.absent(),
    this.saleNetMinor = const Value.absent(),
    this.saleNetCurrency = const Value.absent(),
    this.saleFeeConfirmed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransferDetailsTableCompanion.insert({
    required String operationId,
    required int revision,
    this.sourceAccountId = const Value.absent(),
    this.sourceUntrackedLabel = const Value.absent(),
    this.destinationAccountId = const Value.absent(),
    this.destinationUntrackedLabel = const Value.absent(),
    required bool isComplete,
    required int sourceAmountMinor,
    required String sourceAmountCurrency,
    required int destinationAmountMinor,
    required String destinationAmountCurrency,
    this.impliedRateBase = const Value.absent(),
    this.impliedRateQuote = const Value.absent(),
    this.impliedRateNumerator = const Value.absent(),
    this.impliedRateDenominator = const Value.absent(),
    this.suppliedRateId = const Value.absent(),
    this.feeMinor = const Value.absent(),
    this.feeCurrency = const Value.absent(),
    this.feeAccountId = const Value.absent(),
    this.saleKind = const Value.absent(),
    this.salePreMinor = const Value.absent(),
    this.salePreCurrency = const Value.absent(),
    this.saleRemovedMinor = const Value.absent(),
    this.saleRemovedCurrency = const Value.absent(),
    this.saleGrossMinor = const Value.absent(),
    this.saleGrossCurrency = const Value.absent(),
    this.saleNetMinor = const Value.absent(),
    this.saleNetCurrency = const Value.absent(),
    this.saleFeeConfirmed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : operationId = Value(operationId),
       revision = Value(revision),
       isComplete = Value(isComplete),
       sourceAmountMinor = Value(sourceAmountMinor),
       sourceAmountCurrency = Value(sourceAmountCurrency),
       destinationAmountMinor = Value(destinationAmountMinor),
       destinationAmountCurrency = Value(destinationAmountCurrency);
  static Insertable<TransferDetailRow> custom({
    Expression<String>? operationId,
    Expression<int>? revision,
    Expression<String>? sourceAccountId,
    Expression<String>? sourceUntrackedLabel,
    Expression<String>? destinationAccountId,
    Expression<String>? destinationUntrackedLabel,
    Expression<bool>? isComplete,
    Expression<int>? sourceAmountMinor,
    Expression<String>? sourceAmountCurrency,
    Expression<int>? destinationAmountMinor,
    Expression<String>? destinationAmountCurrency,
    Expression<String>? impliedRateBase,
    Expression<String>? impliedRateQuote,
    Expression<String>? impliedRateNumerator,
    Expression<String>? impliedRateDenominator,
    Expression<String>? suppliedRateId,
    Expression<int>? feeMinor,
    Expression<String>? feeCurrency,
    Expression<String>? feeAccountId,
    Expression<String>? saleKind,
    Expression<int>? salePreMinor,
    Expression<String>? salePreCurrency,
    Expression<int>? saleRemovedMinor,
    Expression<String>? saleRemovedCurrency,
    Expression<int>? saleGrossMinor,
    Expression<String>? saleGrossCurrency,
    Expression<int>? saleNetMinor,
    Expression<String>? saleNetCurrency,
    Expression<bool>? saleFeeConfirmed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (revision != null) 'revision': revision,
      if (sourceAccountId != null) 'source_account_id': sourceAccountId,
      if (sourceUntrackedLabel != null)
        'source_untracked_label': sourceUntrackedLabel,
      if (destinationAccountId != null)
        'destination_account_id': destinationAccountId,
      if (destinationUntrackedLabel != null)
        'destination_untracked_label': destinationUntrackedLabel,
      if (isComplete != null) 'is_complete': isComplete,
      if (sourceAmountMinor != null) 'source_amount_minor': sourceAmountMinor,
      if (sourceAmountCurrency != null)
        'source_amount_currency': sourceAmountCurrency,
      if (destinationAmountMinor != null)
        'destination_amount_minor': destinationAmountMinor,
      if (destinationAmountCurrency != null)
        'destination_amount_currency': destinationAmountCurrency,
      if (impliedRateBase != null) 'implied_rate_base': impliedRateBase,
      if (impliedRateQuote != null) 'implied_rate_quote': impliedRateQuote,
      if (impliedRateNumerator != null)
        'implied_rate_numerator': impliedRateNumerator,
      if (impliedRateDenominator != null)
        'implied_rate_denominator': impliedRateDenominator,
      if (suppliedRateId != null) 'supplied_rate_id': suppliedRateId,
      if (feeMinor != null) 'fee_minor': feeMinor,
      if (feeCurrency != null) 'fee_currency': feeCurrency,
      if (feeAccountId != null) 'fee_account_id': feeAccountId,
      if (saleKind != null) 'sale_kind': saleKind,
      if (salePreMinor != null) 'sale_pre_minor': salePreMinor,
      if (salePreCurrency != null) 'sale_pre_currency': salePreCurrency,
      if (saleRemovedMinor != null) 'sale_removed_minor': saleRemovedMinor,
      if (saleRemovedCurrency != null)
        'sale_removed_currency': saleRemovedCurrency,
      if (saleGrossMinor != null) 'sale_gross_minor': saleGrossMinor,
      if (saleGrossCurrency != null) 'sale_gross_currency': saleGrossCurrency,
      if (saleNetMinor != null) 'sale_net_minor': saleNetMinor,
      if (saleNetCurrency != null) 'sale_net_currency': saleNetCurrency,
      if (saleFeeConfirmed != null) 'sale_fee_confirmed': saleFeeConfirmed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransferDetailsTableCompanion copyWith({
    Value<String>? operationId,
    Value<int>? revision,
    Value<String?>? sourceAccountId,
    Value<String?>? sourceUntrackedLabel,
    Value<String?>? destinationAccountId,
    Value<String?>? destinationUntrackedLabel,
    Value<bool>? isComplete,
    Value<int>? sourceAmountMinor,
    Value<String>? sourceAmountCurrency,
    Value<int>? destinationAmountMinor,
    Value<String>? destinationAmountCurrency,
    Value<String?>? impliedRateBase,
    Value<String?>? impliedRateQuote,
    Value<String?>? impliedRateNumerator,
    Value<String?>? impliedRateDenominator,
    Value<String?>? suppliedRateId,
    Value<int?>? feeMinor,
    Value<String?>? feeCurrency,
    Value<String?>? feeAccountId,
    Value<String?>? saleKind,
    Value<int?>? salePreMinor,
    Value<String?>? salePreCurrency,
    Value<int?>? saleRemovedMinor,
    Value<String?>? saleRemovedCurrency,
    Value<int?>? saleGrossMinor,
    Value<String?>? saleGrossCurrency,
    Value<int?>? saleNetMinor,
    Value<String?>? saleNetCurrency,
    Value<bool?>? saleFeeConfirmed,
    Value<int>? rowid,
  }) {
    return TransferDetailsTableCompanion(
      operationId: operationId ?? this.operationId,
      revision: revision ?? this.revision,
      sourceAccountId: sourceAccountId ?? this.sourceAccountId,
      sourceUntrackedLabel: sourceUntrackedLabel ?? this.sourceUntrackedLabel,
      destinationAccountId: destinationAccountId ?? this.destinationAccountId,
      destinationUntrackedLabel:
          destinationUntrackedLabel ?? this.destinationUntrackedLabel,
      isComplete: isComplete ?? this.isComplete,
      sourceAmountMinor: sourceAmountMinor ?? this.sourceAmountMinor,
      sourceAmountCurrency: sourceAmountCurrency ?? this.sourceAmountCurrency,
      destinationAmountMinor:
          destinationAmountMinor ?? this.destinationAmountMinor,
      destinationAmountCurrency:
          destinationAmountCurrency ?? this.destinationAmountCurrency,
      impliedRateBase: impliedRateBase ?? this.impliedRateBase,
      impliedRateQuote: impliedRateQuote ?? this.impliedRateQuote,
      impliedRateNumerator: impliedRateNumerator ?? this.impliedRateNumerator,
      impliedRateDenominator:
          impliedRateDenominator ?? this.impliedRateDenominator,
      suppliedRateId: suppliedRateId ?? this.suppliedRateId,
      feeMinor: feeMinor ?? this.feeMinor,
      feeCurrency: feeCurrency ?? this.feeCurrency,
      feeAccountId: feeAccountId ?? this.feeAccountId,
      saleKind: saleKind ?? this.saleKind,
      salePreMinor: salePreMinor ?? this.salePreMinor,
      salePreCurrency: salePreCurrency ?? this.salePreCurrency,
      saleRemovedMinor: saleRemovedMinor ?? this.saleRemovedMinor,
      saleRemovedCurrency: saleRemovedCurrency ?? this.saleRemovedCurrency,
      saleGrossMinor: saleGrossMinor ?? this.saleGrossMinor,
      saleGrossCurrency: saleGrossCurrency ?? this.saleGrossCurrency,
      saleNetMinor: saleNetMinor ?? this.saleNetMinor,
      saleNetCurrency: saleNetCurrency ?? this.saleNetCurrency,
      saleFeeConfirmed: saleFeeConfirmed ?? this.saleFeeConfirmed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (sourceAccountId.present) {
      map['source_account_id'] = Variable<String>(sourceAccountId.value);
    }
    if (sourceUntrackedLabel.present) {
      map['source_untracked_label'] = Variable<String>(
        sourceUntrackedLabel.value,
      );
    }
    if (destinationAccountId.present) {
      map['destination_account_id'] = Variable<String>(
        destinationAccountId.value,
      );
    }
    if (destinationUntrackedLabel.present) {
      map['destination_untracked_label'] = Variable<String>(
        destinationUntrackedLabel.value,
      );
    }
    if (isComplete.present) {
      map['is_complete'] = Variable<bool>(isComplete.value);
    }
    if (sourceAmountMinor.present) {
      map['source_amount_minor'] = Variable<int>(sourceAmountMinor.value);
    }
    if (sourceAmountCurrency.present) {
      map['source_amount_currency'] = Variable<String>(
        sourceAmountCurrency.value,
      );
    }
    if (destinationAmountMinor.present) {
      map['destination_amount_minor'] = Variable<int>(
        destinationAmountMinor.value,
      );
    }
    if (destinationAmountCurrency.present) {
      map['destination_amount_currency'] = Variable<String>(
        destinationAmountCurrency.value,
      );
    }
    if (impliedRateBase.present) {
      map['implied_rate_base'] = Variable<String>(impliedRateBase.value);
    }
    if (impliedRateQuote.present) {
      map['implied_rate_quote'] = Variable<String>(impliedRateQuote.value);
    }
    if (impliedRateNumerator.present) {
      map['implied_rate_numerator'] = Variable<String>(
        impliedRateNumerator.value,
      );
    }
    if (impliedRateDenominator.present) {
      map['implied_rate_denominator'] = Variable<String>(
        impliedRateDenominator.value,
      );
    }
    if (suppliedRateId.present) {
      map['supplied_rate_id'] = Variable<String>(suppliedRateId.value);
    }
    if (feeMinor.present) {
      map['fee_minor'] = Variable<int>(feeMinor.value);
    }
    if (feeCurrency.present) {
      map['fee_currency'] = Variable<String>(feeCurrency.value);
    }
    if (feeAccountId.present) {
      map['fee_account_id'] = Variable<String>(feeAccountId.value);
    }
    if (saleKind.present) {
      map['sale_kind'] = Variable<String>(saleKind.value);
    }
    if (salePreMinor.present) {
      map['sale_pre_minor'] = Variable<int>(salePreMinor.value);
    }
    if (salePreCurrency.present) {
      map['sale_pre_currency'] = Variable<String>(salePreCurrency.value);
    }
    if (saleRemovedMinor.present) {
      map['sale_removed_minor'] = Variable<int>(saleRemovedMinor.value);
    }
    if (saleRemovedCurrency.present) {
      map['sale_removed_currency'] = Variable<String>(
        saleRemovedCurrency.value,
      );
    }
    if (saleGrossMinor.present) {
      map['sale_gross_minor'] = Variable<int>(saleGrossMinor.value);
    }
    if (saleGrossCurrency.present) {
      map['sale_gross_currency'] = Variable<String>(saleGrossCurrency.value);
    }
    if (saleNetMinor.present) {
      map['sale_net_minor'] = Variable<int>(saleNetMinor.value);
    }
    if (saleNetCurrency.present) {
      map['sale_net_currency'] = Variable<String>(saleNetCurrency.value);
    }
    if (saleFeeConfirmed.present) {
      map['sale_fee_confirmed'] = Variable<bool>(saleFeeConfirmed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransferDetailsTableCompanion(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('sourceAccountId: $sourceAccountId, ')
          ..write('sourceUntrackedLabel: $sourceUntrackedLabel, ')
          ..write('destinationAccountId: $destinationAccountId, ')
          ..write('destinationUntrackedLabel: $destinationUntrackedLabel, ')
          ..write('isComplete: $isComplete, ')
          ..write('sourceAmountMinor: $sourceAmountMinor, ')
          ..write('sourceAmountCurrency: $sourceAmountCurrency, ')
          ..write('destinationAmountMinor: $destinationAmountMinor, ')
          ..write('destinationAmountCurrency: $destinationAmountCurrency, ')
          ..write('impliedRateBase: $impliedRateBase, ')
          ..write('impliedRateQuote: $impliedRateQuote, ')
          ..write('impliedRateNumerator: $impliedRateNumerator, ')
          ..write('impliedRateDenominator: $impliedRateDenominator, ')
          ..write('suppliedRateId: $suppliedRateId, ')
          ..write('feeMinor: $feeMinor, ')
          ..write('feeCurrency: $feeCurrency, ')
          ..write('feeAccountId: $feeAccountId, ')
          ..write('saleKind: $saleKind, ')
          ..write('salePreMinor: $salePreMinor, ')
          ..write('salePreCurrency: $salePreCurrency, ')
          ..write('saleRemovedMinor: $saleRemovedMinor, ')
          ..write('saleRemovedCurrency: $saleRemovedCurrency, ')
          ..write('saleGrossMinor: $saleGrossMinor, ')
          ..write('saleGrossCurrency: $saleGrossCurrency, ')
          ..write('saleNetMinor: $saleNetMinor, ')
          ..write('saleNetCurrency: $saleNetCurrency, ')
          ..write('saleFeeConfirmed: $saleFeeConfirmed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ObservationsTable extends Observations
    with TableInfo<$ObservationsTable, ObservationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ObservationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetMinorMeta = const VerificationMeta(
    'targetMinor',
  );
  @override
  late final GeneratedColumn<int> targetMinor = GeneratedColumn<int>(
    'target_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetCurrencyMeta = const VerificationMeta(
    'targetCurrency',
  );
  @override
  late final GeneratedColumn<String> targetCurrency = GeneratedColumn<String>(
    'target_currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priorObservationIdMeta =
      const VerificationMeta('priorObservationId');
  @override
  late final GeneratedColumn<String> priorObservationId =
      GeneratedColumn<String>(
        'prior_observation_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    operationId,
    revision,
    accountId,
    targetMinor,
    targetCurrency,
    kind,
    priorObservationId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'observations';
  @override
  VerificationContext validateIntegrity(
    Insertable<ObservationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('target_minor')) {
      context.handle(
        _targetMinorMeta,
        targetMinor.isAcceptableOrUnknown(
          data['target_minor']!,
          _targetMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetMinorMeta);
    }
    if (data.containsKey('target_currency')) {
      context.handle(
        _targetCurrencyMeta,
        targetCurrency.isAcceptableOrUnknown(
          data['target_currency']!,
          _targetCurrencyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetCurrencyMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('prior_observation_id')) {
      context.handle(
        _priorObservationIdMeta,
        priorObservationId.isAcceptableOrUnknown(
          data['prior_observation_id']!,
          _priorObservationIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {operationId, revision};
  @override
  ObservationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ObservationRow(
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      targetMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_minor'],
      )!,
      targetCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_currency'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      priorObservationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prior_observation_id'],
      ),
    );
  }

  @override
  $ObservationsTable createAlias(String alias) {
    return $ObservationsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class ObservationRow extends DataClass implements Insertable<ObservationRow> {
  final String operationId;
  final int revision;
  final String accountId;
  final int targetMinor;
  final String targetCurrency;
  final String kind;
  final String? priorObservationId;
  const ObservationRow({
    required this.operationId,
    required this.revision,
    required this.accountId,
    required this.targetMinor,
    required this.targetCurrency,
    required this.kind,
    this.priorObservationId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['revision'] = Variable<int>(revision);
    map['account_id'] = Variable<String>(accountId);
    map['target_minor'] = Variable<int>(targetMinor);
    map['target_currency'] = Variable<String>(targetCurrency);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || priorObservationId != null) {
      map['prior_observation_id'] = Variable<String>(priorObservationId);
    }
    return map;
  }

  ObservationsCompanion toCompanion(bool nullToAbsent) {
    return ObservationsCompanion(
      operationId: Value(operationId),
      revision: Value(revision),
      accountId: Value(accountId),
      targetMinor: Value(targetMinor),
      targetCurrency: Value(targetCurrency),
      kind: Value(kind),
      priorObservationId: priorObservationId == null && nullToAbsent
          ? const Value.absent()
          : Value(priorObservationId),
    );
  }

  factory ObservationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ObservationRow(
      operationId: serializer.fromJson<String>(json['operationId']),
      revision: serializer.fromJson<int>(json['revision']),
      accountId: serializer.fromJson<String>(json['accountId']),
      targetMinor: serializer.fromJson<int>(json['targetMinor']),
      targetCurrency: serializer.fromJson<String>(json['targetCurrency']),
      kind: serializer.fromJson<String>(json['kind']),
      priorObservationId: serializer.fromJson<String?>(
        json['priorObservationId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'revision': serializer.toJson<int>(revision),
      'accountId': serializer.toJson<String>(accountId),
      'targetMinor': serializer.toJson<int>(targetMinor),
      'targetCurrency': serializer.toJson<String>(targetCurrency),
      'kind': serializer.toJson<String>(kind),
      'priorObservationId': serializer.toJson<String?>(priorObservationId),
    };
  }

  ObservationRow copyWith({
    String? operationId,
    int? revision,
    String? accountId,
    int? targetMinor,
    String? targetCurrency,
    String? kind,
    Value<String?> priorObservationId = const Value.absent(),
  }) => ObservationRow(
    operationId: operationId ?? this.operationId,
    revision: revision ?? this.revision,
    accountId: accountId ?? this.accountId,
    targetMinor: targetMinor ?? this.targetMinor,
    targetCurrency: targetCurrency ?? this.targetCurrency,
    kind: kind ?? this.kind,
    priorObservationId: priorObservationId.present
        ? priorObservationId.value
        : this.priorObservationId,
  );
  ObservationRow copyWithCompanion(ObservationsCompanion data) {
    return ObservationRow(
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      revision: data.revision.present ? data.revision.value : this.revision,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      targetMinor: data.targetMinor.present
          ? data.targetMinor.value
          : this.targetMinor,
      targetCurrency: data.targetCurrency.present
          ? data.targetCurrency.value
          : this.targetCurrency,
      kind: data.kind.present ? data.kind.value : this.kind,
      priorObservationId: data.priorObservationId.present
          ? data.priorObservationId.value
          : this.priorObservationId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ObservationRow(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('accountId: $accountId, ')
          ..write('targetMinor: $targetMinor, ')
          ..write('targetCurrency: $targetCurrency, ')
          ..write('kind: $kind, ')
          ..write('priorObservationId: $priorObservationId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    operationId,
    revision,
    accountId,
    targetMinor,
    targetCurrency,
    kind,
    priorObservationId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ObservationRow &&
          other.operationId == this.operationId &&
          other.revision == this.revision &&
          other.accountId == this.accountId &&
          other.targetMinor == this.targetMinor &&
          other.targetCurrency == this.targetCurrency &&
          other.kind == this.kind &&
          other.priorObservationId == this.priorObservationId);
}

class ObservationsCompanion extends UpdateCompanion<ObservationRow> {
  final Value<String> operationId;
  final Value<int> revision;
  final Value<String> accountId;
  final Value<int> targetMinor;
  final Value<String> targetCurrency;
  final Value<String> kind;
  final Value<String?> priorObservationId;
  final Value<int> rowid;
  const ObservationsCompanion({
    this.operationId = const Value.absent(),
    this.revision = const Value.absent(),
    this.accountId = const Value.absent(),
    this.targetMinor = const Value.absent(),
    this.targetCurrency = const Value.absent(),
    this.kind = const Value.absent(),
    this.priorObservationId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ObservationsCompanion.insert({
    required String operationId,
    required int revision,
    required String accountId,
    required int targetMinor,
    required String targetCurrency,
    required String kind,
    this.priorObservationId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : operationId = Value(operationId),
       revision = Value(revision),
       accountId = Value(accountId),
       targetMinor = Value(targetMinor),
       targetCurrency = Value(targetCurrency),
       kind = Value(kind);
  static Insertable<ObservationRow> custom({
    Expression<String>? operationId,
    Expression<int>? revision,
    Expression<String>? accountId,
    Expression<int>? targetMinor,
    Expression<String>? targetCurrency,
    Expression<String>? kind,
    Expression<String>? priorObservationId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (revision != null) 'revision': revision,
      if (accountId != null) 'account_id': accountId,
      if (targetMinor != null) 'target_minor': targetMinor,
      if (targetCurrency != null) 'target_currency': targetCurrency,
      if (kind != null) 'kind': kind,
      if (priorObservationId != null)
        'prior_observation_id': priorObservationId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ObservationsCompanion copyWith({
    Value<String>? operationId,
    Value<int>? revision,
    Value<String>? accountId,
    Value<int>? targetMinor,
    Value<String>? targetCurrency,
    Value<String>? kind,
    Value<String?>? priorObservationId,
    Value<int>? rowid,
  }) {
    return ObservationsCompanion(
      operationId: operationId ?? this.operationId,
      revision: revision ?? this.revision,
      accountId: accountId ?? this.accountId,
      targetMinor: targetMinor ?? this.targetMinor,
      targetCurrency: targetCurrency ?? this.targetCurrency,
      kind: kind ?? this.kind,
      priorObservationId: priorObservationId ?? this.priorObservationId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (targetMinor.present) {
      map['target_minor'] = Variable<int>(targetMinor.value);
    }
    if (targetCurrency.present) {
      map['target_currency'] = Variable<String>(targetCurrency.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (priorObservationId.present) {
      map['prior_observation_id'] = Variable<String>(priorObservationId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ObservationsCompanion(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('accountId: $accountId, ')
          ..write('targetMinor: $targetMinor, ')
          ..write('targetCurrency: $targetCurrency, ')
          ..write('kind: $kind, ')
          ..write('priorObservationId: $priorObservationId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ObservationCoverageTableTable extends ObservationCoverageTable
    with TableInfo<$ObservationCoverageTableTable, ObservationCoverageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ObservationCoverageTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dispositionMeta = const VerificationMeta(
    'disposition',
  );
  @override
  late final GeneratedColumn<String> disposition = GeneratedColumn<String>(
    'disposition',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coveredOperationIdMeta =
      const VerificationMeta('coveredOperationId');
  @override
  late final GeneratedColumn<String> coveredOperationId =
      GeneratedColumn<String>(
        'covered_operation_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _pinnedRevisionMeta = const VerificationMeta(
    'pinnedRevision',
  );
  @override
  late final GeneratedColumn<int> pinnedRevision = GeneratedColumn<int>(
    'pinned_revision',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    operationId,
    revision,
    scope,
    disposition,
    position,
    coveredOperationId,
    pinnedRevision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'observation_coverage';
  @override
  VerificationContext validateIntegrity(
    Insertable<ObservationCoverageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('disposition')) {
      context.handle(
        _dispositionMeta,
        disposition.isAcceptableOrUnknown(
          data['disposition']!,
          _dispositionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dispositionMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('covered_operation_id')) {
      context.handle(
        _coveredOperationIdMeta,
        coveredOperationId.isAcceptableOrUnknown(
          data['covered_operation_id']!,
          _coveredOperationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_coveredOperationIdMeta);
    }
    if (data.containsKey('pinned_revision')) {
      context.handle(
        _pinnedRevisionMeta,
        pinnedRevision.isAcceptableOrUnknown(
          data['pinned_revision']!,
          _pinnedRevisionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    operationId,
    revision,
    scope,
    disposition,
    position,
  };
  @override
  ObservationCoverageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ObservationCoverageRow(
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      disposition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}disposition'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      coveredOperationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}covered_operation_id'],
      )!,
      pinnedRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pinned_revision'],
      ),
    );
  }

  @override
  $ObservationCoverageTableTable createAlias(String alias) {
    return $ObservationCoverageTableTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class ObservationCoverageRow extends DataClass
    implements Insertable<ObservationCoverageRow> {
  final String operationId;
  final int revision;
  final String scope;
  final String disposition;
  final int position;
  final String coveredOperationId;
  final int? pinnedRevision;
  const ObservationCoverageRow({
    required this.operationId,
    required this.revision,
    required this.scope,
    required this.disposition,
    required this.position,
    required this.coveredOperationId,
    this.pinnedRevision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['revision'] = Variable<int>(revision);
    map['scope'] = Variable<String>(scope);
    map['disposition'] = Variable<String>(disposition);
    map['position'] = Variable<int>(position);
    map['covered_operation_id'] = Variable<String>(coveredOperationId);
    if (!nullToAbsent || pinnedRevision != null) {
      map['pinned_revision'] = Variable<int>(pinnedRevision);
    }
    return map;
  }

  ObservationCoverageTableCompanion toCompanion(bool nullToAbsent) {
    return ObservationCoverageTableCompanion(
      operationId: Value(operationId),
      revision: Value(revision),
      scope: Value(scope),
      disposition: Value(disposition),
      position: Value(position),
      coveredOperationId: Value(coveredOperationId),
      pinnedRevision: pinnedRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(pinnedRevision),
    );
  }

  factory ObservationCoverageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ObservationCoverageRow(
      operationId: serializer.fromJson<String>(json['operationId']),
      revision: serializer.fromJson<int>(json['revision']),
      scope: serializer.fromJson<String>(json['scope']),
      disposition: serializer.fromJson<String>(json['disposition']),
      position: serializer.fromJson<int>(json['position']),
      coveredOperationId: serializer.fromJson<String>(
        json['coveredOperationId'],
      ),
      pinnedRevision: serializer.fromJson<int?>(json['pinnedRevision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'revision': serializer.toJson<int>(revision),
      'scope': serializer.toJson<String>(scope),
      'disposition': serializer.toJson<String>(disposition),
      'position': serializer.toJson<int>(position),
      'coveredOperationId': serializer.toJson<String>(coveredOperationId),
      'pinnedRevision': serializer.toJson<int?>(pinnedRevision),
    };
  }

  ObservationCoverageRow copyWith({
    String? operationId,
    int? revision,
    String? scope,
    String? disposition,
    int? position,
    String? coveredOperationId,
    Value<int?> pinnedRevision = const Value.absent(),
  }) => ObservationCoverageRow(
    operationId: operationId ?? this.operationId,
    revision: revision ?? this.revision,
    scope: scope ?? this.scope,
    disposition: disposition ?? this.disposition,
    position: position ?? this.position,
    coveredOperationId: coveredOperationId ?? this.coveredOperationId,
    pinnedRevision: pinnedRevision.present
        ? pinnedRevision.value
        : this.pinnedRevision,
  );
  ObservationCoverageRow copyWithCompanion(
    ObservationCoverageTableCompanion data,
  ) {
    return ObservationCoverageRow(
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      revision: data.revision.present ? data.revision.value : this.revision,
      scope: data.scope.present ? data.scope.value : this.scope,
      disposition: data.disposition.present
          ? data.disposition.value
          : this.disposition,
      position: data.position.present ? data.position.value : this.position,
      coveredOperationId: data.coveredOperationId.present
          ? data.coveredOperationId.value
          : this.coveredOperationId,
      pinnedRevision: data.pinnedRevision.present
          ? data.pinnedRevision.value
          : this.pinnedRevision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ObservationCoverageRow(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('scope: $scope, ')
          ..write('disposition: $disposition, ')
          ..write('position: $position, ')
          ..write('coveredOperationId: $coveredOperationId, ')
          ..write('pinnedRevision: $pinnedRevision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    operationId,
    revision,
    scope,
    disposition,
    position,
    coveredOperationId,
    pinnedRevision,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ObservationCoverageRow &&
          other.operationId == this.operationId &&
          other.revision == this.revision &&
          other.scope == this.scope &&
          other.disposition == this.disposition &&
          other.position == this.position &&
          other.coveredOperationId == this.coveredOperationId &&
          other.pinnedRevision == this.pinnedRevision);
}

class ObservationCoverageTableCompanion
    extends UpdateCompanion<ObservationCoverageRow> {
  final Value<String> operationId;
  final Value<int> revision;
  final Value<String> scope;
  final Value<String> disposition;
  final Value<int> position;
  final Value<String> coveredOperationId;
  final Value<int?> pinnedRevision;
  final Value<int> rowid;
  const ObservationCoverageTableCompanion({
    this.operationId = const Value.absent(),
    this.revision = const Value.absent(),
    this.scope = const Value.absent(),
    this.disposition = const Value.absent(),
    this.position = const Value.absent(),
    this.coveredOperationId = const Value.absent(),
    this.pinnedRevision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ObservationCoverageTableCompanion.insert({
    required String operationId,
    required int revision,
    required String scope,
    required String disposition,
    required int position,
    required String coveredOperationId,
    this.pinnedRevision = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : operationId = Value(operationId),
       revision = Value(revision),
       scope = Value(scope),
       disposition = Value(disposition),
       position = Value(position),
       coveredOperationId = Value(coveredOperationId);
  static Insertable<ObservationCoverageRow> custom({
    Expression<String>? operationId,
    Expression<int>? revision,
    Expression<String>? scope,
    Expression<String>? disposition,
    Expression<int>? position,
    Expression<String>? coveredOperationId,
    Expression<int>? pinnedRevision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (revision != null) 'revision': revision,
      if (scope != null) 'scope': scope,
      if (disposition != null) 'disposition': disposition,
      if (position != null) 'position': position,
      if (coveredOperationId != null)
        'covered_operation_id': coveredOperationId,
      if (pinnedRevision != null) 'pinned_revision': pinnedRevision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ObservationCoverageTableCompanion copyWith({
    Value<String>? operationId,
    Value<int>? revision,
    Value<String>? scope,
    Value<String>? disposition,
    Value<int>? position,
    Value<String>? coveredOperationId,
    Value<int?>? pinnedRevision,
    Value<int>? rowid,
  }) {
    return ObservationCoverageTableCompanion(
      operationId: operationId ?? this.operationId,
      revision: revision ?? this.revision,
      scope: scope ?? this.scope,
      disposition: disposition ?? this.disposition,
      position: position ?? this.position,
      coveredOperationId: coveredOperationId ?? this.coveredOperationId,
      pinnedRevision: pinnedRevision ?? this.pinnedRevision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (disposition.present) {
      map['disposition'] = Variable<String>(disposition.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (coveredOperationId.present) {
      map['covered_operation_id'] = Variable<String>(coveredOperationId.value);
    }
    if (pinnedRevision.present) {
      map['pinned_revision'] = Variable<int>(pinnedRevision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ObservationCoverageTableCompanion(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('scope: $scope, ')
          ..write('disposition: $disposition, ')
          ..write('position: $position, ')
          ..write('coveredOperationId: $coveredOperationId, ')
          ..write('pinnedRevision: $pinnedRevision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OwnershipEvidenceTableTable extends OwnershipEvidenceTable
    with TableInfo<$OwnershipEvidenceTableTable, OwnershipEvidenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OwnershipEvidenceTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wholeMinorMeta = const VerificationMeta(
    'wholeMinor',
  );
  @override
  late final GeneratedColumn<int> wholeMinor = GeneratedColumn<int>(
    'whole_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wholeCurrencyMeta = const VerificationMeta(
    'wholeCurrency',
  );
  @override
  late final GeneratedColumn<String> wholeCurrency = GeneratedColumn<String>(
    'whole_currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shareNumeratorMeta = const VerificationMeta(
    'shareNumerator',
  );
  @override
  late final GeneratedColumn<String> shareNumerator = GeneratedColumn<String>(
    'share_numerator',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shareDenominatorMeta = const VerificationMeta(
    'shareDenominator',
  );
  @override
  late final GeneratedColumn<String> shareDenominator = GeneratedColumn<String>(
    'share_denominator',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownedMinorMeta = const VerificationMeta(
    'ownedMinor',
  );
  @override
  late final GeneratedColumn<int> ownedMinor = GeneratedColumn<int>(
    'owned_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownedCurrencyMeta = const VerificationMeta(
    'ownedCurrency',
  );
  @override
  late final GeneratedColumn<String> ownedCurrency = GeneratedColumn<String>(
    'owned_currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exactNumeratorMeta = const VerificationMeta(
    'exactNumerator',
  );
  @override
  late final GeneratedColumn<String> exactNumerator = GeneratedColumn<String>(
    'exact_numerator',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exactDenominatorMeta = const VerificationMeta(
    'exactDenominator',
  );
  @override
  late final GeneratedColumn<String> exactDenominator = GeneratedColumn<String>(
    'exact_denominator',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wasRoundedMeta = const VerificationMeta(
    'wasRounded',
  );
  @override
  late final GeneratedColumn<bool> wasRounded = GeneratedColumn<bool>(
    'was_rounded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("was_rounded" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    operationId,
    revision,
    accountId,
    wholeMinor,
    wholeCurrency,
    shareNumerator,
    shareDenominator,
    ownedMinor,
    ownedCurrency,
    exactNumerator,
    exactDenominator,
    wasRounded,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ownership_evidence';
  @override
  VerificationContext validateIntegrity(
    Insertable<OwnershipEvidenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('whole_minor')) {
      context.handle(
        _wholeMinorMeta,
        wholeMinor.isAcceptableOrUnknown(data['whole_minor']!, _wholeMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_wholeMinorMeta);
    }
    if (data.containsKey('whole_currency')) {
      context.handle(
        _wholeCurrencyMeta,
        wholeCurrency.isAcceptableOrUnknown(
          data['whole_currency']!,
          _wholeCurrencyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_wholeCurrencyMeta);
    }
    if (data.containsKey('share_numerator')) {
      context.handle(
        _shareNumeratorMeta,
        shareNumerator.isAcceptableOrUnknown(
          data['share_numerator']!,
          _shareNumeratorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_shareNumeratorMeta);
    }
    if (data.containsKey('share_denominator')) {
      context.handle(
        _shareDenominatorMeta,
        shareDenominator.isAcceptableOrUnknown(
          data['share_denominator']!,
          _shareDenominatorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_shareDenominatorMeta);
    }
    if (data.containsKey('owned_minor')) {
      context.handle(
        _ownedMinorMeta,
        ownedMinor.isAcceptableOrUnknown(data['owned_minor']!, _ownedMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_ownedMinorMeta);
    }
    if (data.containsKey('owned_currency')) {
      context.handle(
        _ownedCurrencyMeta,
        ownedCurrency.isAcceptableOrUnknown(
          data['owned_currency']!,
          _ownedCurrencyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownedCurrencyMeta);
    }
    if (data.containsKey('exact_numerator')) {
      context.handle(
        _exactNumeratorMeta,
        exactNumerator.isAcceptableOrUnknown(
          data['exact_numerator']!,
          _exactNumeratorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_exactNumeratorMeta);
    }
    if (data.containsKey('exact_denominator')) {
      context.handle(
        _exactDenominatorMeta,
        exactDenominator.isAcceptableOrUnknown(
          data['exact_denominator']!,
          _exactDenominatorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_exactDenominatorMeta);
    }
    if (data.containsKey('was_rounded')) {
      context.handle(
        _wasRoundedMeta,
        wasRounded.isAcceptableOrUnknown(data['was_rounded']!, _wasRoundedMeta),
      );
    } else if (isInserting) {
      context.missing(_wasRoundedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {operationId, revision};
  @override
  OwnershipEvidenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OwnershipEvidenceRow(
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      wholeMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}whole_minor'],
      )!,
      wholeCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}whole_currency'],
      )!,
      shareNumerator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}share_numerator'],
      )!,
      shareDenominator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}share_denominator'],
      )!,
      ownedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}owned_minor'],
      )!,
      ownedCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owned_currency'],
      )!,
      exactNumerator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exact_numerator'],
      )!,
      exactDenominator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exact_denominator'],
      )!,
      wasRounded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}was_rounded'],
      )!,
    );
  }

  @override
  $OwnershipEvidenceTableTable createAlias(String alias) {
    return $OwnershipEvidenceTableTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class OwnershipEvidenceRow extends DataClass
    implements Insertable<OwnershipEvidenceRow> {
  final String operationId;
  final int revision;
  final String accountId;
  final int wholeMinor;
  final String wholeCurrency;
  final String shareNumerator;
  final String shareDenominator;
  final int ownedMinor;
  final String ownedCurrency;
  final String exactNumerator;
  final String exactDenominator;
  final bool wasRounded;
  const OwnershipEvidenceRow({
    required this.operationId,
    required this.revision,
    required this.accountId,
    required this.wholeMinor,
    required this.wholeCurrency,
    required this.shareNumerator,
    required this.shareDenominator,
    required this.ownedMinor,
    required this.ownedCurrency,
    required this.exactNumerator,
    required this.exactDenominator,
    required this.wasRounded,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['revision'] = Variable<int>(revision);
    map['account_id'] = Variable<String>(accountId);
    map['whole_minor'] = Variable<int>(wholeMinor);
    map['whole_currency'] = Variable<String>(wholeCurrency);
    map['share_numerator'] = Variable<String>(shareNumerator);
    map['share_denominator'] = Variable<String>(shareDenominator);
    map['owned_minor'] = Variable<int>(ownedMinor);
    map['owned_currency'] = Variable<String>(ownedCurrency);
    map['exact_numerator'] = Variable<String>(exactNumerator);
    map['exact_denominator'] = Variable<String>(exactDenominator);
    map['was_rounded'] = Variable<bool>(wasRounded);
    return map;
  }

  OwnershipEvidenceTableCompanion toCompanion(bool nullToAbsent) {
    return OwnershipEvidenceTableCompanion(
      operationId: Value(operationId),
      revision: Value(revision),
      accountId: Value(accountId),
      wholeMinor: Value(wholeMinor),
      wholeCurrency: Value(wholeCurrency),
      shareNumerator: Value(shareNumerator),
      shareDenominator: Value(shareDenominator),
      ownedMinor: Value(ownedMinor),
      ownedCurrency: Value(ownedCurrency),
      exactNumerator: Value(exactNumerator),
      exactDenominator: Value(exactDenominator),
      wasRounded: Value(wasRounded),
    );
  }

  factory OwnershipEvidenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OwnershipEvidenceRow(
      operationId: serializer.fromJson<String>(json['operationId']),
      revision: serializer.fromJson<int>(json['revision']),
      accountId: serializer.fromJson<String>(json['accountId']),
      wholeMinor: serializer.fromJson<int>(json['wholeMinor']),
      wholeCurrency: serializer.fromJson<String>(json['wholeCurrency']),
      shareNumerator: serializer.fromJson<String>(json['shareNumerator']),
      shareDenominator: serializer.fromJson<String>(json['shareDenominator']),
      ownedMinor: serializer.fromJson<int>(json['ownedMinor']),
      ownedCurrency: serializer.fromJson<String>(json['ownedCurrency']),
      exactNumerator: serializer.fromJson<String>(json['exactNumerator']),
      exactDenominator: serializer.fromJson<String>(json['exactDenominator']),
      wasRounded: serializer.fromJson<bool>(json['wasRounded']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'revision': serializer.toJson<int>(revision),
      'accountId': serializer.toJson<String>(accountId),
      'wholeMinor': serializer.toJson<int>(wholeMinor),
      'wholeCurrency': serializer.toJson<String>(wholeCurrency),
      'shareNumerator': serializer.toJson<String>(shareNumerator),
      'shareDenominator': serializer.toJson<String>(shareDenominator),
      'ownedMinor': serializer.toJson<int>(ownedMinor),
      'ownedCurrency': serializer.toJson<String>(ownedCurrency),
      'exactNumerator': serializer.toJson<String>(exactNumerator),
      'exactDenominator': serializer.toJson<String>(exactDenominator),
      'wasRounded': serializer.toJson<bool>(wasRounded),
    };
  }

  OwnershipEvidenceRow copyWith({
    String? operationId,
    int? revision,
    String? accountId,
    int? wholeMinor,
    String? wholeCurrency,
    String? shareNumerator,
    String? shareDenominator,
    int? ownedMinor,
    String? ownedCurrency,
    String? exactNumerator,
    String? exactDenominator,
    bool? wasRounded,
  }) => OwnershipEvidenceRow(
    operationId: operationId ?? this.operationId,
    revision: revision ?? this.revision,
    accountId: accountId ?? this.accountId,
    wholeMinor: wholeMinor ?? this.wholeMinor,
    wholeCurrency: wholeCurrency ?? this.wholeCurrency,
    shareNumerator: shareNumerator ?? this.shareNumerator,
    shareDenominator: shareDenominator ?? this.shareDenominator,
    ownedMinor: ownedMinor ?? this.ownedMinor,
    ownedCurrency: ownedCurrency ?? this.ownedCurrency,
    exactNumerator: exactNumerator ?? this.exactNumerator,
    exactDenominator: exactDenominator ?? this.exactDenominator,
    wasRounded: wasRounded ?? this.wasRounded,
  );
  OwnershipEvidenceRow copyWithCompanion(OwnershipEvidenceTableCompanion data) {
    return OwnershipEvidenceRow(
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      revision: data.revision.present ? data.revision.value : this.revision,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      wholeMinor: data.wholeMinor.present
          ? data.wholeMinor.value
          : this.wholeMinor,
      wholeCurrency: data.wholeCurrency.present
          ? data.wholeCurrency.value
          : this.wholeCurrency,
      shareNumerator: data.shareNumerator.present
          ? data.shareNumerator.value
          : this.shareNumerator,
      shareDenominator: data.shareDenominator.present
          ? data.shareDenominator.value
          : this.shareDenominator,
      ownedMinor: data.ownedMinor.present
          ? data.ownedMinor.value
          : this.ownedMinor,
      ownedCurrency: data.ownedCurrency.present
          ? data.ownedCurrency.value
          : this.ownedCurrency,
      exactNumerator: data.exactNumerator.present
          ? data.exactNumerator.value
          : this.exactNumerator,
      exactDenominator: data.exactDenominator.present
          ? data.exactDenominator.value
          : this.exactDenominator,
      wasRounded: data.wasRounded.present
          ? data.wasRounded.value
          : this.wasRounded,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OwnershipEvidenceRow(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('accountId: $accountId, ')
          ..write('wholeMinor: $wholeMinor, ')
          ..write('wholeCurrency: $wholeCurrency, ')
          ..write('shareNumerator: $shareNumerator, ')
          ..write('shareDenominator: $shareDenominator, ')
          ..write('ownedMinor: $ownedMinor, ')
          ..write('ownedCurrency: $ownedCurrency, ')
          ..write('exactNumerator: $exactNumerator, ')
          ..write('exactDenominator: $exactDenominator, ')
          ..write('wasRounded: $wasRounded')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    operationId,
    revision,
    accountId,
    wholeMinor,
    wholeCurrency,
    shareNumerator,
    shareDenominator,
    ownedMinor,
    ownedCurrency,
    exactNumerator,
    exactDenominator,
    wasRounded,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OwnershipEvidenceRow &&
          other.operationId == this.operationId &&
          other.revision == this.revision &&
          other.accountId == this.accountId &&
          other.wholeMinor == this.wholeMinor &&
          other.wholeCurrency == this.wholeCurrency &&
          other.shareNumerator == this.shareNumerator &&
          other.shareDenominator == this.shareDenominator &&
          other.ownedMinor == this.ownedMinor &&
          other.ownedCurrency == this.ownedCurrency &&
          other.exactNumerator == this.exactNumerator &&
          other.exactDenominator == this.exactDenominator &&
          other.wasRounded == this.wasRounded);
}

class OwnershipEvidenceTableCompanion
    extends UpdateCompanion<OwnershipEvidenceRow> {
  final Value<String> operationId;
  final Value<int> revision;
  final Value<String> accountId;
  final Value<int> wholeMinor;
  final Value<String> wholeCurrency;
  final Value<String> shareNumerator;
  final Value<String> shareDenominator;
  final Value<int> ownedMinor;
  final Value<String> ownedCurrency;
  final Value<String> exactNumerator;
  final Value<String> exactDenominator;
  final Value<bool> wasRounded;
  final Value<int> rowid;
  const OwnershipEvidenceTableCompanion({
    this.operationId = const Value.absent(),
    this.revision = const Value.absent(),
    this.accountId = const Value.absent(),
    this.wholeMinor = const Value.absent(),
    this.wholeCurrency = const Value.absent(),
    this.shareNumerator = const Value.absent(),
    this.shareDenominator = const Value.absent(),
    this.ownedMinor = const Value.absent(),
    this.ownedCurrency = const Value.absent(),
    this.exactNumerator = const Value.absent(),
    this.exactDenominator = const Value.absent(),
    this.wasRounded = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OwnershipEvidenceTableCompanion.insert({
    required String operationId,
    required int revision,
    required String accountId,
    required int wholeMinor,
    required String wholeCurrency,
    required String shareNumerator,
    required String shareDenominator,
    required int ownedMinor,
    required String ownedCurrency,
    required String exactNumerator,
    required String exactDenominator,
    required bool wasRounded,
    this.rowid = const Value.absent(),
  }) : operationId = Value(operationId),
       revision = Value(revision),
       accountId = Value(accountId),
       wholeMinor = Value(wholeMinor),
       wholeCurrency = Value(wholeCurrency),
       shareNumerator = Value(shareNumerator),
       shareDenominator = Value(shareDenominator),
       ownedMinor = Value(ownedMinor),
       ownedCurrency = Value(ownedCurrency),
       exactNumerator = Value(exactNumerator),
       exactDenominator = Value(exactDenominator),
       wasRounded = Value(wasRounded);
  static Insertable<OwnershipEvidenceRow> custom({
    Expression<String>? operationId,
    Expression<int>? revision,
    Expression<String>? accountId,
    Expression<int>? wholeMinor,
    Expression<String>? wholeCurrency,
    Expression<String>? shareNumerator,
    Expression<String>? shareDenominator,
    Expression<int>? ownedMinor,
    Expression<String>? ownedCurrency,
    Expression<String>? exactNumerator,
    Expression<String>? exactDenominator,
    Expression<bool>? wasRounded,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (revision != null) 'revision': revision,
      if (accountId != null) 'account_id': accountId,
      if (wholeMinor != null) 'whole_minor': wholeMinor,
      if (wholeCurrency != null) 'whole_currency': wholeCurrency,
      if (shareNumerator != null) 'share_numerator': shareNumerator,
      if (shareDenominator != null) 'share_denominator': shareDenominator,
      if (ownedMinor != null) 'owned_minor': ownedMinor,
      if (ownedCurrency != null) 'owned_currency': ownedCurrency,
      if (exactNumerator != null) 'exact_numerator': exactNumerator,
      if (exactDenominator != null) 'exact_denominator': exactDenominator,
      if (wasRounded != null) 'was_rounded': wasRounded,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OwnershipEvidenceTableCompanion copyWith({
    Value<String>? operationId,
    Value<int>? revision,
    Value<String>? accountId,
    Value<int>? wholeMinor,
    Value<String>? wholeCurrency,
    Value<String>? shareNumerator,
    Value<String>? shareDenominator,
    Value<int>? ownedMinor,
    Value<String>? ownedCurrency,
    Value<String>? exactNumerator,
    Value<String>? exactDenominator,
    Value<bool>? wasRounded,
    Value<int>? rowid,
  }) {
    return OwnershipEvidenceTableCompanion(
      operationId: operationId ?? this.operationId,
      revision: revision ?? this.revision,
      accountId: accountId ?? this.accountId,
      wholeMinor: wholeMinor ?? this.wholeMinor,
      wholeCurrency: wholeCurrency ?? this.wholeCurrency,
      shareNumerator: shareNumerator ?? this.shareNumerator,
      shareDenominator: shareDenominator ?? this.shareDenominator,
      ownedMinor: ownedMinor ?? this.ownedMinor,
      ownedCurrency: ownedCurrency ?? this.ownedCurrency,
      exactNumerator: exactNumerator ?? this.exactNumerator,
      exactDenominator: exactDenominator ?? this.exactDenominator,
      wasRounded: wasRounded ?? this.wasRounded,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (wholeMinor.present) {
      map['whole_minor'] = Variable<int>(wholeMinor.value);
    }
    if (wholeCurrency.present) {
      map['whole_currency'] = Variable<String>(wholeCurrency.value);
    }
    if (shareNumerator.present) {
      map['share_numerator'] = Variable<String>(shareNumerator.value);
    }
    if (shareDenominator.present) {
      map['share_denominator'] = Variable<String>(shareDenominator.value);
    }
    if (ownedMinor.present) {
      map['owned_minor'] = Variable<int>(ownedMinor.value);
    }
    if (ownedCurrency.present) {
      map['owned_currency'] = Variable<String>(ownedCurrency.value);
    }
    if (exactNumerator.present) {
      map['exact_numerator'] = Variable<String>(exactNumerator.value);
    }
    if (exactDenominator.present) {
      map['exact_denominator'] = Variable<String>(exactDenominator.value);
    }
    if (wasRounded.present) {
      map['was_rounded'] = Variable<bool>(wasRounded.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OwnershipEvidenceTableCompanion(')
          ..write('operationId: $operationId, ')
          ..write('revision: $revision, ')
          ..write('accountId: $accountId, ')
          ..write('wholeMinor: $wholeMinor, ')
          ..write('wholeCurrency: $wholeCurrency, ')
          ..write('shareNumerator: $shareNumerator, ')
          ..write('shareDenominator: $shareDenominator, ')
          ..write('ownedMinor: $ownedMinor, ')
          ..write('ownedCurrency: $ownedCurrency, ')
          ..write('exactNumerator: $exactNumerator, ')
          ..write('exactDenominator: $exactDenominator, ')
          ..write('wasRounded: $wasRounded, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SelectionRevisionsTable extends SelectionRevisions
    with TableInfo<$SelectionRevisionsTable, SelectionRevisionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SelectionRevisionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _effectiveDateMeta = const VerificationMeta(
    'effectiveDate',
  );
  @override
  late final GeneratedColumn<String> effectiveDate = GeneratedColumn<String>(
    'effective_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeZoneIdMeta = const VerificationMeta(
    'timeZoneId',
  );
  @override
  late final GeneratedColumn<String> timeZoneId = GeneratedColumn<String>(
    'time_zone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateSourceMeta = const VerificationMeta(
    'dateSource',
  );
  @override
  late final GeneratedColumn<String> dateSource = GeneratedColumn<String>(
    'date_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timePrecisionMeta = const VerificationMeta(
    'timePrecision',
  );
  @override
  late final GeneratedColumn<String> timePrecision = GeneratedColumn<String>(
    'time_precision',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localTimeSecondsMeta = const VerificationMeta(
    'localTimeSeconds',
  );
  @override
  late final GeneratedColumn<int> localTimeSeconds = GeneratedColumn<int>(
    'local_time_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _utcOffsetMinutesMeta = const VerificationMeta(
    'utcOffsetMinutes',
  );
  @override
  late final GeneratedColumn<int> utcOffsetMinutes = GeneratedColumn<int>(
    'utc_offset_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _instantUtcMicrosMeta = const VerificationMeta(
    'instantUtcMicros',
  );
  @override
  late final GeneratedColumn<int> instantUtcMicros = GeneratedColumn<int>(
    'instant_utc_micros',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _interpretationCalendarMeta =
      const VerificationMeta('interpretationCalendar');
  @override
  late final GeneratedColumn<String> interpretationCalendar =
      GeneratedColumn<String>(
        'interpretation_calendar',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _interpretationOrderMeta =
      const VerificationMeta('interpretationOrder');
  @override
  late final GeneratedColumn<String> interpretationOrder =
      GeneratedColumn<String>(
        'interpretation_order',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _interpretationTextMeta =
      const VerificationMeta('interpretationText');
  @override
  late final GeneratedColumn<String> interpretationText =
      GeneratedColumn<String>(
        'interpretation_text',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _specifiedMinorMeta = const VerificationMeta(
    'specifiedMinor',
  );
  @override
  late final GeneratedColumn<int> specifiedMinor = GeneratedColumn<int>(
    'specified_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rationaleMeta = const VerificationMeta(
    'rationale',
  );
  @override
  late final GeneratedColumn<String> rationale = GeneratedColumn<String>(
    'rationale',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorRevisionIdMeta = const VerificationMeta(
    'priorRevisionId',
  );
  @override
  late final GeneratedColumn<String> priorRevisionId = GeneratedColumn<String>(
    'prior_revision_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasFingerprintMeta = const VerificationMeta(
    'hasFingerprint',
  );
  @override
  late final GeneratedColumn<bool> hasFingerprint = GeneratedColumn<bool>(
    'has_fingerprint',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_fingerprint" IN (0, 1))',
    ),
  );
  static const VerificationMeta _fingerprintCurrencyMeta =
      const VerificationMeta('fingerprintCurrency');
  @override
  late final GeneratedColumn<String> fingerprintCurrency =
      GeneratedColumn<String>(
        'fingerprint_currency',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _fingerprintOwnedMinorMeta =
      const VerificationMeta('fingerprintOwnedMinor');
  @override
  late final GeneratedColumn<int> fingerprintOwnedMinor = GeneratedColumn<int>(
    'fingerprint_owned_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fingerprintContributorsMeta =
      const VerificationMeta('fingerprintContributors');
  @override
  late final GeneratedColumn<String> fingerprintContributors =
      GeneratedColumn<String>(
        'fingerprint_contributors',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _commandIdMeta = const VerificationMeta(
    'commandId',
  );
  @override
  late final GeneratedColumn<String> commandId = GeneratedColumn<String>(
    'command_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtUtcMeta = const VerificationMeta(
    'recordedAtUtc',
  );
  @override
  late final GeneratedColumn<int> recordedAtUtc = GeneratedColumn<int>(
    'recorded_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    currency,
    effectiveDate,
    timeZoneId,
    dateSource,
    timePrecision,
    localTimeSeconds,
    utcOffsetMinutes,
    instantUtcMicros,
    interpretationCalendar,
    interpretationOrder,
    interpretationText,
    mode,
    specifiedMinor,
    rationale,
    priorRevisionId,
    hasFingerprint,
    fingerprintCurrency,
    fingerprintOwnedMinor,
    fingerprintContributors,
    commandId,
    recordedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'selection_revisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SelectionRevisionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('effective_date')) {
      context.handle(
        _effectiveDateMeta,
        effectiveDate.isAcceptableOrUnknown(
          data['effective_date']!,
          _effectiveDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveDateMeta);
    }
    if (data.containsKey('time_zone_id')) {
      context.handle(
        _timeZoneIdMeta,
        timeZoneId.isAcceptableOrUnknown(
          data['time_zone_id']!,
          _timeZoneIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timeZoneIdMeta);
    }
    if (data.containsKey('date_source')) {
      context.handle(
        _dateSourceMeta,
        dateSource.isAcceptableOrUnknown(data['date_source']!, _dateSourceMeta),
      );
    } else if (isInserting) {
      context.missing(_dateSourceMeta);
    }
    if (data.containsKey('time_precision')) {
      context.handle(
        _timePrecisionMeta,
        timePrecision.isAcceptableOrUnknown(
          data['time_precision']!,
          _timePrecisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timePrecisionMeta);
    }
    if (data.containsKey('local_time_seconds')) {
      context.handle(
        _localTimeSecondsMeta,
        localTimeSeconds.isAcceptableOrUnknown(
          data['local_time_seconds']!,
          _localTimeSecondsMeta,
        ),
      );
    }
    if (data.containsKey('utc_offset_minutes')) {
      context.handle(
        _utcOffsetMinutesMeta,
        utcOffsetMinutes.isAcceptableOrUnknown(
          data['utc_offset_minutes']!,
          _utcOffsetMinutesMeta,
        ),
      );
    }
    if (data.containsKey('instant_utc_micros')) {
      context.handle(
        _instantUtcMicrosMeta,
        instantUtcMicros.isAcceptableOrUnknown(
          data['instant_utc_micros']!,
          _instantUtcMicrosMeta,
        ),
      );
    }
    if (data.containsKey('interpretation_calendar')) {
      context.handle(
        _interpretationCalendarMeta,
        interpretationCalendar.isAcceptableOrUnknown(
          data['interpretation_calendar']!,
          _interpretationCalendarMeta,
        ),
      );
    }
    if (data.containsKey('interpretation_order')) {
      context.handle(
        _interpretationOrderMeta,
        interpretationOrder.isAcceptableOrUnknown(
          data['interpretation_order']!,
          _interpretationOrderMeta,
        ),
      );
    }
    if (data.containsKey('interpretation_text')) {
      context.handle(
        _interpretationTextMeta,
        interpretationText.isAcceptableOrUnknown(
          data['interpretation_text']!,
          _interpretationTextMeta,
        ),
      );
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('specified_minor')) {
      context.handle(
        _specifiedMinorMeta,
        specifiedMinor.isAcceptableOrUnknown(
          data['specified_minor']!,
          _specifiedMinorMeta,
        ),
      );
    }
    if (data.containsKey('rationale')) {
      context.handle(
        _rationaleMeta,
        rationale.isAcceptableOrUnknown(data['rationale']!, _rationaleMeta),
      );
    }
    if (data.containsKey('prior_revision_id')) {
      context.handle(
        _priorRevisionIdMeta,
        priorRevisionId.isAcceptableOrUnknown(
          data['prior_revision_id']!,
          _priorRevisionIdMeta,
        ),
      );
    }
    if (data.containsKey('has_fingerprint')) {
      context.handle(
        _hasFingerprintMeta,
        hasFingerprint.isAcceptableOrUnknown(
          data['has_fingerprint']!,
          _hasFingerprintMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_hasFingerprintMeta);
    }
    if (data.containsKey('fingerprint_currency')) {
      context.handle(
        _fingerprintCurrencyMeta,
        fingerprintCurrency.isAcceptableOrUnknown(
          data['fingerprint_currency']!,
          _fingerprintCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('fingerprint_owned_minor')) {
      context.handle(
        _fingerprintOwnedMinorMeta,
        fingerprintOwnedMinor.isAcceptableOrUnknown(
          data['fingerprint_owned_minor']!,
          _fingerprintOwnedMinorMeta,
        ),
      );
    }
    if (data.containsKey('fingerprint_contributors')) {
      context.handle(
        _fingerprintContributorsMeta,
        fingerprintContributors.isAcceptableOrUnknown(
          data['fingerprint_contributors']!,
          _fingerprintContributorsMeta,
        ),
      );
    }
    if (data.containsKey('command_id')) {
      context.handle(
        _commandIdMeta,
        commandId.isAcceptableOrUnknown(data['command_id']!, _commandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandIdMeta);
    }
    if (data.containsKey('recorded_at_utc')) {
      context.handle(
        _recordedAtUtcMeta,
        recordedAtUtc.isAcceptableOrUnknown(
          data['recorded_at_utc']!,
          _recordedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SelectionRevisionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SelectionRevisionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      effectiveDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_date'],
      )!,
      timeZoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_zone_id'],
      )!,
      dateSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_source'],
      )!,
      timePrecision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_precision'],
      )!,
      localTimeSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_time_seconds'],
      ),
      utcOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}utc_offset_minutes'],
      ),
      instantUtcMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}instant_utc_micros'],
      ),
      interpretationCalendar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interpretation_calendar'],
      ),
      interpretationOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interpretation_order'],
      ),
      interpretationText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interpretation_text'],
      ),
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      specifiedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}specified_minor'],
      ),
      rationale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rationale'],
      ),
      priorRevisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prior_revision_id'],
      ),
      hasFingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_fingerprint'],
      )!,
      fingerprintCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint_currency'],
      ),
      fingerprintOwnedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fingerprint_owned_minor'],
      ),
      fingerprintContributors: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint_contributors'],
      ),
      commandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command_id'],
      )!,
      recordedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_utc'],
      )!,
    );
  }

  @override
  $SelectionRevisionsTable createAlias(String alias) {
    return $SelectionRevisionsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class SelectionRevisionRow extends DataClass
    implements Insertable<SelectionRevisionRow> {
  final String id;
  final String accountId;
  final String currency;
  final String effectiveDate;
  final String timeZoneId;
  final String dateSource;
  final String timePrecision;
  final int? localTimeSeconds;
  final int? utcOffsetMinutes;
  final int? instantUtcMicros;
  final String? interpretationCalendar;
  final String? interpretationOrder;
  final String? interpretationText;
  final String mode;
  final int? specifiedMinor;
  final String? rationale;
  final String? priorRevisionId;
  final bool hasFingerprint;
  final String? fingerprintCurrency;
  final int? fingerprintOwnedMinor;
  final String? fingerprintContributors;
  final String commandId;
  final int recordedAtUtc;
  const SelectionRevisionRow({
    required this.id,
    required this.accountId,
    required this.currency,
    required this.effectiveDate,
    required this.timeZoneId,
    required this.dateSource,
    required this.timePrecision,
    this.localTimeSeconds,
    this.utcOffsetMinutes,
    this.instantUtcMicros,
    this.interpretationCalendar,
    this.interpretationOrder,
    this.interpretationText,
    required this.mode,
    this.specifiedMinor,
    this.rationale,
    this.priorRevisionId,
    required this.hasFingerprint,
    this.fingerprintCurrency,
    this.fingerprintOwnedMinor,
    this.fingerprintContributors,
    required this.commandId,
    required this.recordedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['currency'] = Variable<String>(currency);
    map['effective_date'] = Variable<String>(effectiveDate);
    map['time_zone_id'] = Variable<String>(timeZoneId);
    map['date_source'] = Variable<String>(dateSource);
    map['time_precision'] = Variable<String>(timePrecision);
    if (!nullToAbsent || localTimeSeconds != null) {
      map['local_time_seconds'] = Variable<int>(localTimeSeconds);
    }
    if (!nullToAbsent || utcOffsetMinutes != null) {
      map['utc_offset_minutes'] = Variable<int>(utcOffsetMinutes);
    }
    if (!nullToAbsent || instantUtcMicros != null) {
      map['instant_utc_micros'] = Variable<int>(instantUtcMicros);
    }
    if (!nullToAbsent || interpretationCalendar != null) {
      map['interpretation_calendar'] = Variable<String>(interpretationCalendar);
    }
    if (!nullToAbsent || interpretationOrder != null) {
      map['interpretation_order'] = Variable<String>(interpretationOrder);
    }
    if (!nullToAbsent || interpretationText != null) {
      map['interpretation_text'] = Variable<String>(interpretationText);
    }
    map['mode'] = Variable<String>(mode);
    if (!nullToAbsent || specifiedMinor != null) {
      map['specified_minor'] = Variable<int>(specifiedMinor);
    }
    if (!nullToAbsent || rationale != null) {
      map['rationale'] = Variable<String>(rationale);
    }
    if (!nullToAbsent || priorRevisionId != null) {
      map['prior_revision_id'] = Variable<String>(priorRevisionId);
    }
    map['has_fingerprint'] = Variable<bool>(hasFingerprint);
    if (!nullToAbsent || fingerprintCurrency != null) {
      map['fingerprint_currency'] = Variable<String>(fingerprintCurrency);
    }
    if (!nullToAbsent || fingerprintOwnedMinor != null) {
      map['fingerprint_owned_minor'] = Variable<int>(fingerprintOwnedMinor);
    }
    if (!nullToAbsent || fingerprintContributors != null) {
      map['fingerprint_contributors'] = Variable<String>(
        fingerprintContributors,
      );
    }
    map['command_id'] = Variable<String>(commandId);
    map['recorded_at_utc'] = Variable<int>(recordedAtUtc);
    return map;
  }

  SelectionRevisionsCompanion toCompanion(bool nullToAbsent) {
    return SelectionRevisionsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      currency: Value(currency),
      effectiveDate: Value(effectiveDate),
      timeZoneId: Value(timeZoneId),
      dateSource: Value(dateSource),
      timePrecision: Value(timePrecision),
      localTimeSeconds: localTimeSeconds == null && nullToAbsent
          ? const Value.absent()
          : Value(localTimeSeconds),
      utcOffsetMinutes: utcOffsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(utcOffsetMinutes),
      instantUtcMicros: instantUtcMicros == null && nullToAbsent
          ? const Value.absent()
          : Value(instantUtcMicros),
      interpretationCalendar: interpretationCalendar == null && nullToAbsent
          ? const Value.absent()
          : Value(interpretationCalendar),
      interpretationOrder: interpretationOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(interpretationOrder),
      interpretationText: interpretationText == null && nullToAbsent
          ? const Value.absent()
          : Value(interpretationText),
      mode: Value(mode),
      specifiedMinor: specifiedMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(specifiedMinor),
      rationale: rationale == null && nullToAbsent
          ? const Value.absent()
          : Value(rationale),
      priorRevisionId: priorRevisionId == null && nullToAbsent
          ? const Value.absent()
          : Value(priorRevisionId),
      hasFingerprint: Value(hasFingerprint),
      fingerprintCurrency: fingerprintCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(fingerprintCurrency),
      fingerprintOwnedMinor: fingerprintOwnedMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(fingerprintOwnedMinor),
      fingerprintContributors: fingerprintContributors == null && nullToAbsent
          ? const Value.absent()
          : Value(fingerprintContributors),
      commandId: Value(commandId),
      recordedAtUtc: Value(recordedAtUtc),
    );
  }

  factory SelectionRevisionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SelectionRevisionRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      currency: serializer.fromJson<String>(json['currency']),
      effectiveDate: serializer.fromJson<String>(json['effectiveDate']),
      timeZoneId: serializer.fromJson<String>(json['timeZoneId']),
      dateSource: serializer.fromJson<String>(json['dateSource']),
      timePrecision: serializer.fromJson<String>(json['timePrecision']),
      localTimeSeconds: serializer.fromJson<int?>(json['localTimeSeconds']),
      utcOffsetMinutes: serializer.fromJson<int?>(json['utcOffsetMinutes']),
      instantUtcMicros: serializer.fromJson<int?>(json['instantUtcMicros']),
      interpretationCalendar: serializer.fromJson<String?>(
        json['interpretationCalendar'],
      ),
      interpretationOrder: serializer.fromJson<String?>(
        json['interpretationOrder'],
      ),
      interpretationText: serializer.fromJson<String?>(
        json['interpretationText'],
      ),
      mode: serializer.fromJson<String>(json['mode']),
      specifiedMinor: serializer.fromJson<int?>(json['specifiedMinor']),
      rationale: serializer.fromJson<String?>(json['rationale']),
      priorRevisionId: serializer.fromJson<String?>(json['priorRevisionId']),
      hasFingerprint: serializer.fromJson<bool>(json['hasFingerprint']),
      fingerprintCurrency: serializer.fromJson<String?>(
        json['fingerprintCurrency'],
      ),
      fingerprintOwnedMinor: serializer.fromJson<int?>(
        json['fingerprintOwnedMinor'],
      ),
      fingerprintContributors: serializer.fromJson<String?>(
        json['fingerprintContributors'],
      ),
      commandId: serializer.fromJson<String>(json['commandId']),
      recordedAtUtc: serializer.fromJson<int>(json['recordedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'currency': serializer.toJson<String>(currency),
      'effectiveDate': serializer.toJson<String>(effectiveDate),
      'timeZoneId': serializer.toJson<String>(timeZoneId),
      'dateSource': serializer.toJson<String>(dateSource),
      'timePrecision': serializer.toJson<String>(timePrecision),
      'localTimeSeconds': serializer.toJson<int?>(localTimeSeconds),
      'utcOffsetMinutes': serializer.toJson<int?>(utcOffsetMinutes),
      'instantUtcMicros': serializer.toJson<int?>(instantUtcMicros),
      'interpretationCalendar': serializer.toJson<String?>(
        interpretationCalendar,
      ),
      'interpretationOrder': serializer.toJson<String?>(interpretationOrder),
      'interpretationText': serializer.toJson<String?>(interpretationText),
      'mode': serializer.toJson<String>(mode),
      'specifiedMinor': serializer.toJson<int?>(specifiedMinor),
      'rationale': serializer.toJson<String?>(rationale),
      'priorRevisionId': serializer.toJson<String?>(priorRevisionId),
      'hasFingerprint': serializer.toJson<bool>(hasFingerprint),
      'fingerprintCurrency': serializer.toJson<String?>(fingerprintCurrency),
      'fingerprintOwnedMinor': serializer.toJson<int?>(fingerprintOwnedMinor),
      'fingerprintContributors': serializer.toJson<String?>(
        fingerprintContributors,
      ),
      'commandId': serializer.toJson<String>(commandId),
      'recordedAtUtc': serializer.toJson<int>(recordedAtUtc),
    };
  }

  SelectionRevisionRow copyWith({
    String? id,
    String? accountId,
    String? currency,
    String? effectiveDate,
    String? timeZoneId,
    String? dateSource,
    String? timePrecision,
    Value<int?> localTimeSeconds = const Value.absent(),
    Value<int?> utcOffsetMinutes = const Value.absent(),
    Value<int?> instantUtcMicros = const Value.absent(),
    Value<String?> interpretationCalendar = const Value.absent(),
    Value<String?> interpretationOrder = const Value.absent(),
    Value<String?> interpretationText = const Value.absent(),
    String? mode,
    Value<int?> specifiedMinor = const Value.absent(),
    Value<String?> rationale = const Value.absent(),
    Value<String?> priorRevisionId = const Value.absent(),
    bool? hasFingerprint,
    Value<String?> fingerprintCurrency = const Value.absent(),
    Value<int?> fingerprintOwnedMinor = const Value.absent(),
    Value<String?> fingerprintContributors = const Value.absent(),
    String? commandId,
    int? recordedAtUtc,
  }) => SelectionRevisionRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    currency: currency ?? this.currency,
    effectiveDate: effectiveDate ?? this.effectiveDate,
    timeZoneId: timeZoneId ?? this.timeZoneId,
    dateSource: dateSource ?? this.dateSource,
    timePrecision: timePrecision ?? this.timePrecision,
    localTimeSeconds: localTimeSeconds.present
        ? localTimeSeconds.value
        : this.localTimeSeconds,
    utcOffsetMinutes: utcOffsetMinutes.present
        ? utcOffsetMinutes.value
        : this.utcOffsetMinutes,
    instantUtcMicros: instantUtcMicros.present
        ? instantUtcMicros.value
        : this.instantUtcMicros,
    interpretationCalendar: interpretationCalendar.present
        ? interpretationCalendar.value
        : this.interpretationCalendar,
    interpretationOrder: interpretationOrder.present
        ? interpretationOrder.value
        : this.interpretationOrder,
    interpretationText: interpretationText.present
        ? interpretationText.value
        : this.interpretationText,
    mode: mode ?? this.mode,
    specifiedMinor: specifiedMinor.present
        ? specifiedMinor.value
        : this.specifiedMinor,
    rationale: rationale.present ? rationale.value : this.rationale,
    priorRevisionId: priorRevisionId.present
        ? priorRevisionId.value
        : this.priorRevisionId,
    hasFingerprint: hasFingerprint ?? this.hasFingerprint,
    fingerprintCurrency: fingerprintCurrency.present
        ? fingerprintCurrency.value
        : this.fingerprintCurrency,
    fingerprintOwnedMinor: fingerprintOwnedMinor.present
        ? fingerprintOwnedMinor.value
        : this.fingerprintOwnedMinor,
    fingerprintContributors: fingerprintContributors.present
        ? fingerprintContributors.value
        : this.fingerprintContributors,
    commandId: commandId ?? this.commandId,
    recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
  );
  SelectionRevisionRow copyWithCompanion(SelectionRevisionsCompanion data) {
    return SelectionRevisionRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      currency: data.currency.present ? data.currency.value : this.currency,
      effectiveDate: data.effectiveDate.present
          ? data.effectiveDate.value
          : this.effectiveDate,
      timeZoneId: data.timeZoneId.present
          ? data.timeZoneId.value
          : this.timeZoneId,
      dateSource: data.dateSource.present
          ? data.dateSource.value
          : this.dateSource,
      timePrecision: data.timePrecision.present
          ? data.timePrecision.value
          : this.timePrecision,
      localTimeSeconds: data.localTimeSeconds.present
          ? data.localTimeSeconds.value
          : this.localTimeSeconds,
      utcOffsetMinutes: data.utcOffsetMinutes.present
          ? data.utcOffsetMinutes.value
          : this.utcOffsetMinutes,
      instantUtcMicros: data.instantUtcMicros.present
          ? data.instantUtcMicros.value
          : this.instantUtcMicros,
      interpretationCalendar: data.interpretationCalendar.present
          ? data.interpretationCalendar.value
          : this.interpretationCalendar,
      interpretationOrder: data.interpretationOrder.present
          ? data.interpretationOrder.value
          : this.interpretationOrder,
      interpretationText: data.interpretationText.present
          ? data.interpretationText.value
          : this.interpretationText,
      mode: data.mode.present ? data.mode.value : this.mode,
      specifiedMinor: data.specifiedMinor.present
          ? data.specifiedMinor.value
          : this.specifiedMinor,
      rationale: data.rationale.present ? data.rationale.value : this.rationale,
      priorRevisionId: data.priorRevisionId.present
          ? data.priorRevisionId.value
          : this.priorRevisionId,
      hasFingerprint: data.hasFingerprint.present
          ? data.hasFingerprint.value
          : this.hasFingerprint,
      fingerprintCurrency: data.fingerprintCurrency.present
          ? data.fingerprintCurrency.value
          : this.fingerprintCurrency,
      fingerprintOwnedMinor: data.fingerprintOwnedMinor.present
          ? data.fingerprintOwnedMinor.value
          : this.fingerprintOwnedMinor,
      fingerprintContributors: data.fingerprintContributors.present
          ? data.fingerprintContributors.value
          : this.fingerprintContributors,
      commandId: data.commandId.present ? data.commandId.value : this.commandId,
      recordedAtUtc: data.recordedAtUtc.present
          ? data.recordedAtUtc.value
          : this.recordedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SelectionRevisionRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('currency: $currency, ')
          ..write('effectiveDate: $effectiveDate, ')
          ..write('timeZoneId: $timeZoneId, ')
          ..write('dateSource: $dateSource, ')
          ..write('timePrecision: $timePrecision, ')
          ..write('localTimeSeconds: $localTimeSeconds, ')
          ..write('utcOffsetMinutes: $utcOffsetMinutes, ')
          ..write('instantUtcMicros: $instantUtcMicros, ')
          ..write('interpretationCalendar: $interpretationCalendar, ')
          ..write('interpretationOrder: $interpretationOrder, ')
          ..write('interpretationText: $interpretationText, ')
          ..write('mode: $mode, ')
          ..write('specifiedMinor: $specifiedMinor, ')
          ..write('rationale: $rationale, ')
          ..write('priorRevisionId: $priorRevisionId, ')
          ..write('hasFingerprint: $hasFingerprint, ')
          ..write('fingerprintCurrency: $fingerprintCurrency, ')
          ..write('fingerprintOwnedMinor: $fingerprintOwnedMinor, ')
          ..write('fingerprintContributors: $fingerprintContributors, ')
          ..write('commandId: $commandId, ')
          ..write('recordedAtUtc: $recordedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    accountId,
    currency,
    effectiveDate,
    timeZoneId,
    dateSource,
    timePrecision,
    localTimeSeconds,
    utcOffsetMinutes,
    instantUtcMicros,
    interpretationCalendar,
    interpretationOrder,
    interpretationText,
    mode,
    specifiedMinor,
    rationale,
    priorRevisionId,
    hasFingerprint,
    fingerprintCurrency,
    fingerprintOwnedMinor,
    fingerprintContributors,
    commandId,
    recordedAtUtc,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SelectionRevisionRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.currency == this.currency &&
          other.effectiveDate == this.effectiveDate &&
          other.timeZoneId == this.timeZoneId &&
          other.dateSource == this.dateSource &&
          other.timePrecision == this.timePrecision &&
          other.localTimeSeconds == this.localTimeSeconds &&
          other.utcOffsetMinutes == this.utcOffsetMinutes &&
          other.instantUtcMicros == this.instantUtcMicros &&
          other.interpretationCalendar == this.interpretationCalendar &&
          other.interpretationOrder == this.interpretationOrder &&
          other.interpretationText == this.interpretationText &&
          other.mode == this.mode &&
          other.specifiedMinor == this.specifiedMinor &&
          other.rationale == this.rationale &&
          other.priorRevisionId == this.priorRevisionId &&
          other.hasFingerprint == this.hasFingerprint &&
          other.fingerprintCurrency == this.fingerprintCurrency &&
          other.fingerprintOwnedMinor == this.fingerprintOwnedMinor &&
          other.fingerprintContributors == this.fingerprintContributors &&
          other.commandId == this.commandId &&
          other.recordedAtUtc == this.recordedAtUtc);
}

class SelectionRevisionsCompanion
    extends UpdateCompanion<SelectionRevisionRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> currency;
  final Value<String> effectiveDate;
  final Value<String> timeZoneId;
  final Value<String> dateSource;
  final Value<String> timePrecision;
  final Value<int?> localTimeSeconds;
  final Value<int?> utcOffsetMinutes;
  final Value<int?> instantUtcMicros;
  final Value<String?> interpretationCalendar;
  final Value<String?> interpretationOrder;
  final Value<String?> interpretationText;
  final Value<String> mode;
  final Value<int?> specifiedMinor;
  final Value<String?> rationale;
  final Value<String?> priorRevisionId;
  final Value<bool> hasFingerprint;
  final Value<String?> fingerprintCurrency;
  final Value<int?> fingerprintOwnedMinor;
  final Value<String?> fingerprintContributors;
  final Value<String> commandId;
  final Value<int> recordedAtUtc;
  final Value<int> rowid;
  const SelectionRevisionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.currency = const Value.absent(),
    this.effectiveDate = const Value.absent(),
    this.timeZoneId = const Value.absent(),
    this.dateSource = const Value.absent(),
    this.timePrecision = const Value.absent(),
    this.localTimeSeconds = const Value.absent(),
    this.utcOffsetMinutes = const Value.absent(),
    this.instantUtcMicros = const Value.absent(),
    this.interpretationCalendar = const Value.absent(),
    this.interpretationOrder = const Value.absent(),
    this.interpretationText = const Value.absent(),
    this.mode = const Value.absent(),
    this.specifiedMinor = const Value.absent(),
    this.rationale = const Value.absent(),
    this.priorRevisionId = const Value.absent(),
    this.hasFingerprint = const Value.absent(),
    this.fingerprintCurrency = const Value.absent(),
    this.fingerprintOwnedMinor = const Value.absent(),
    this.fingerprintContributors = const Value.absent(),
    this.commandId = const Value.absent(),
    this.recordedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SelectionRevisionsCompanion.insert({
    required String id,
    required String accountId,
    required String currency,
    required String effectiveDate,
    required String timeZoneId,
    required String dateSource,
    required String timePrecision,
    this.localTimeSeconds = const Value.absent(),
    this.utcOffsetMinutes = const Value.absent(),
    this.instantUtcMicros = const Value.absent(),
    this.interpretationCalendar = const Value.absent(),
    this.interpretationOrder = const Value.absent(),
    this.interpretationText = const Value.absent(),
    required String mode,
    this.specifiedMinor = const Value.absent(),
    this.rationale = const Value.absent(),
    this.priorRevisionId = const Value.absent(),
    required bool hasFingerprint,
    this.fingerprintCurrency = const Value.absent(),
    this.fingerprintOwnedMinor = const Value.absent(),
    this.fingerprintContributors = const Value.absent(),
    required String commandId,
    required int recordedAtUtc,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       currency = Value(currency),
       effectiveDate = Value(effectiveDate),
       timeZoneId = Value(timeZoneId),
       dateSource = Value(dateSource),
       timePrecision = Value(timePrecision),
       mode = Value(mode),
       hasFingerprint = Value(hasFingerprint),
       commandId = Value(commandId),
       recordedAtUtc = Value(recordedAtUtc);
  static Insertable<SelectionRevisionRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? currency,
    Expression<String>? effectiveDate,
    Expression<String>? timeZoneId,
    Expression<String>? dateSource,
    Expression<String>? timePrecision,
    Expression<int>? localTimeSeconds,
    Expression<int>? utcOffsetMinutes,
    Expression<int>? instantUtcMicros,
    Expression<String>? interpretationCalendar,
    Expression<String>? interpretationOrder,
    Expression<String>? interpretationText,
    Expression<String>? mode,
    Expression<int>? specifiedMinor,
    Expression<String>? rationale,
    Expression<String>? priorRevisionId,
    Expression<bool>? hasFingerprint,
    Expression<String>? fingerprintCurrency,
    Expression<int>? fingerprintOwnedMinor,
    Expression<String>? fingerprintContributors,
    Expression<String>? commandId,
    Expression<int>? recordedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (currency != null) 'currency': currency,
      if (effectiveDate != null) 'effective_date': effectiveDate,
      if (timeZoneId != null) 'time_zone_id': timeZoneId,
      if (dateSource != null) 'date_source': dateSource,
      if (timePrecision != null) 'time_precision': timePrecision,
      if (localTimeSeconds != null) 'local_time_seconds': localTimeSeconds,
      if (utcOffsetMinutes != null) 'utc_offset_minutes': utcOffsetMinutes,
      if (instantUtcMicros != null) 'instant_utc_micros': instantUtcMicros,
      if (interpretationCalendar != null)
        'interpretation_calendar': interpretationCalendar,
      if (interpretationOrder != null)
        'interpretation_order': interpretationOrder,
      if (interpretationText != null) 'interpretation_text': interpretationText,
      if (mode != null) 'mode': mode,
      if (specifiedMinor != null) 'specified_minor': specifiedMinor,
      if (rationale != null) 'rationale': rationale,
      if (priorRevisionId != null) 'prior_revision_id': priorRevisionId,
      if (hasFingerprint != null) 'has_fingerprint': hasFingerprint,
      if (fingerprintCurrency != null)
        'fingerprint_currency': fingerprintCurrency,
      if (fingerprintOwnedMinor != null)
        'fingerprint_owned_minor': fingerprintOwnedMinor,
      if (fingerprintContributors != null)
        'fingerprint_contributors': fingerprintContributors,
      if (commandId != null) 'command_id': commandId,
      if (recordedAtUtc != null) 'recorded_at_utc': recordedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SelectionRevisionsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? currency,
    Value<String>? effectiveDate,
    Value<String>? timeZoneId,
    Value<String>? dateSource,
    Value<String>? timePrecision,
    Value<int?>? localTimeSeconds,
    Value<int?>? utcOffsetMinutes,
    Value<int?>? instantUtcMicros,
    Value<String?>? interpretationCalendar,
    Value<String?>? interpretationOrder,
    Value<String?>? interpretationText,
    Value<String>? mode,
    Value<int?>? specifiedMinor,
    Value<String?>? rationale,
    Value<String?>? priorRevisionId,
    Value<bool>? hasFingerprint,
    Value<String?>? fingerprintCurrency,
    Value<int?>? fingerprintOwnedMinor,
    Value<String?>? fingerprintContributors,
    Value<String>? commandId,
    Value<int>? recordedAtUtc,
    Value<int>? rowid,
  }) {
    return SelectionRevisionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      currency: currency ?? this.currency,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      timeZoneId: timeZoneId ?? this.timeZoneId,
      dateSource: dateSource ?? this.dateSource,
      timePrecision: timePrecision ?? this.timePrecision,
      localTimeSeconds: localTimeSeconds ?? this.localTimeSeconds,
      utcOffsetMinutes: utcOffsetMinutes ?? this.utcOffsetMinutes,
      instantUtcMicros: instantUtcMicros ?? this.instantUtcMicros,
      interpretationCalendar:
          interpretationCalendar ?? this.interpretationCalendar,
      interpretationOrder: interpretationOrder ?? this.interpretationOrder,
      interpretationText: interpretationText ?? this.interpretationText,
      mode: mode ?? this.mode,
      specifiedMinor: specifiedMinor ?? this.specifiedMinor,
      rationale: rationale ?? this.rationale,
      priorRevisionId: priorRevisionId ?? this.priorRevisionId,
      hasFingerprint: hasFingerprint ?? this.hasFingerprint,
      fingerprintCurrency: fingerprintCurrency ?? this.fingerprintCurrency,
      fingerprintOwnedMinor:
          fingerprintOwnedMinor ?? this.fingerprintOwnedMinor,
      fingerprintContributors:
          fingerprintContributors ?? this.fingerprintContributors,
      commandId: commandId ?? this.commandId,
      recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (effectiveDate.present) {
      map['effective_date'] = Variable<String>(effectiveDate.value);
    }
    if (timeZoneId.present) {
      map['time_zone_id'] = Variable<String>(timeZoneId.value);
    }
    if (dateSource.present) {
      map['date_source'] = Variable<String>(dateSource.value);
    }
    if (timePrecision.present) {
      map['time_precision'] = Variable<String>(timePrecision.value);
    }
    if (localTimeSeconds.present) {
      map['local_time_seconds'] = Variable<int>(localTimeSeconds.value);
    }
    if (utcOffsetMinutes.present) {
      map['utc_offset_minutes'] = Variable<int>(utcOffsetMinutes.value);
    }
    if (instantUtcMicros.present) {
      map['instant_utc_micros'] = Variable<int>(instantUtcMicros.value);
    }
    if (interpretationCalendar.present) {
      map['interpretation_calendar'] = Variable<String>(
        interpretationCalendar.value,
      );
    }
    if (interpretationOrder.present) {
      map['interpretation_order'] = Variable<String>(interpretationOrder.value);
    }
    if (interpretationText.present) {
      map['interpretation_text'] = Variable<String>(interpretationText.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (specifiedMinor.present) {
      map['specified_minor'] = Variable<int>(specifiedMinor.value);
    }
    if (rationale.present) {
      map['rationale'] = Variable<String>(rationale.value);
    }
    if (priorRevisionId.present) {
      map['prior_revision_id'] = Variable<String>(priorRevisionId.value);
    }
    if (hasFingerprint.present) {
      map['has_fingerprint'] = Variable<bool>(hasFingerprint.value);
    }
    if (fingerprintCurrency.present) {
      map['fingerprint_currency'] = Variable<String>(fingerprintCurrency.value);
    }
    if (fingerprintOwnedMinor.present) {
      map['fingerprint_owned_minor'] = Variable<int>(
        fingerprintOwnedMinor.value,
      );
    }
    if (fingerprintContributors.present) {
      map['fingerprint_contributors'] = Variable<String>(
        fingerprintContributors.value,
      );
    }
    if (commandId.present) {
      map['command_id'] = Variable<String>(commandId.value);
    }
    if (recordedAtUtc.present) {
      map['recorded_at_utc'] = Variable<int>(recordedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SelectionRevisionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('currency: $currency, ')
          ..write('effectiveDate: $effectiveDate, ')
          ..write('timeZoneId: $timeZoneId, ')
          ..write('dateSource: $dateSource, ')
          ..write('timePrecision: $timePrecision, ')
          ..write('localTimeSeconds: $localTimeSeconds, ')
          ..write('utcOffsetMinutes: $utcOffsetMinutes, ')
          ..write('instantUtcMicros: $instantUtcMicros, ')
          ..write('interpretationCalendar: $interpretationCalendar, ')
          ..write('interpretationOrder: $interpretationOrder, ')
          ..write('interpretationText: $interpretationText, ')
          ..write('mode: $mode, ')
          ..write('specifiedMinor: $specifiedMinor, ')
          ..write('rationale: $rationale, ')
          ..write('priorRevisionId: $priorRevisionId, ')
          ..write('hasFingerprint: $hasFingerprint, ')
          ..write('fingerprintCurrency: $fingerprintCurrency, ')
          ..write('fingerprintOwnedMinor: $fingerprintOwnedMinor, ')
          ..write('fingerprintContributors: $fingerprintContributors, ')
          ..write('commandId: $commandId, ')
          ..write('recordedAtUtc: $recordedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AggregationGroupsTable extends AggregationGroups
    with TableInfo<$AggregationGroupsTable, AggregationGroupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AggregationGroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandIdMeta = const VerificationMeta(
    'commandId',
  );
  @override
  late final GeneratedColumn<String> commandId = GeneratedColumn<String>(
    'command_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtUtcMeta = const VerificationMeta(
    'recordedAtUtc',
  );
  @override
  late final GeneratedColumn<int> recordedAtUtc = GeneratedColumn<int>(
    'recorded_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, commandId, recordedAtUtc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'aggregation_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<AggregationGroupRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('command_id')) {
      context.handle(
        _commandIdMeta,
        commandId.isAcceptableOrUnknown(data['command_id']!, _commandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandIdMeta);
    }
    if (data.containsKey('recorded_at_utc')) {
      context.handle(
        _recordedAtUtcMeta,
        recordedAtUtc.isAcceptableOrUnknown(
          data['recorded_at_utc']!,
          _recordedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AggregationGroupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AggregationGroupRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      commandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command_id'],
      )!,
      recordedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_utc'],
      )!,
    );
  }

  @override
  $AggregationGroupsTable createAlias(String alias) {
    return $AggregationGroupsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class AggregationGroupRow extends DataClass
    implements Insertable<AggregationGroupRow> {
  final String id;
  final String commandId;
  final int recordedAtUtc;
  const AggregationGroupRow({
    required this.id,
    required this.commandId,
    required this.recordedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['command_id'] = Variable<String>(commandId);
    map['recorded_at_utc'] = Variable<int>(recordedAtUtc);
    return map;
  }

  AggregationGroupsCompanion toCompanion(bool nullToAbsent) {
    return AggregationGroupsCompanion(
      id: Value(id),
      commandId: Value(commandId),
      recordedAtUtc: Value(recordedAtUtc),
    );
  }

  factory AggregationGroupRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AggregationGroupRow(
      id: serializer.fromJson<String>(json['id']),
      commandId: serializer.fromJson<String>(json['commandId']),
      recordedAtUtc: serializer.fromJson<int>(json['recordedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'commandId': serializer.toJson<String>(commandId),
      'recordedAtUtc': serializer.toJson<int>(recordedAtUtc),
    };
  }

  AggregationGroupRow copyWith({
    String? id,
    String? commandId,
    int? recordedAtUtc,
  }) => AggregationGroupRow(
    id: id ?? this.id,
    commandId: commandId ?? this.commandId,
    recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
  );
  AggregationGroupRow copyWithCompanion(AggregationGroupsCompanion data) {
    return AggregationGroupRow(
      id: data.id.present ? data.id.value : this.id,
      commandId: data.commandId.present ? data.commandId.value : this.commandId,
      recordedAtUtc: data.recordedAtUtc.present
          ? data.recordedAtUtc.value
          : this.recordedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AggregationGroupRow(')
          ..write('id: $id, ')
          ..write('commandId: $commandId, ')
          ..write('recordedAtUtc: $recordedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, commandId, recordedAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AggregationGroupRow &&
          other.id == this.id &&
          other.commandId == this.commandId &&
          other.recordedAtUtc == this.recordedAtUtc);
}

class AggregationGroupsCompanion extends UpdateCompanion<AggregationGroupRow> {
  final Value<String> id;
  final Value<String> commandId;
  final Value<int> recordedAtUtc;
  final Value<int> rowid;
  const AggregationGroupsCompanion({
    this.id = const Value.absent(),
    this.commandId = const Value.absent(),
    this.recordedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AggregationGroupsCompanion.insert({
    required String id,
    required String commandId,
    required int recordedAtUtc,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       commandId = Value(commandId),
       recordedAtUtc = Value(recordedAtUtc);
  static Insertable<AggregationGroupRow> custom({
    Expression<String>? id,
    Expression<String>? commandId,
    Expression<int>? recordedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (commandId != null) 'command_id': commandId,
      if (recordedAtUtc != null) 'recorded_at_utc': recordedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AggregationGroupsCompanion copyWith({
    Value<String>? id,
    Value<String>? commandId,
    Value<int>? recordedAtUtc,
    Value<int>? rowid,
  }) {
    return AggregationGroupsCompanion(
      id: id ?? this.id,
      commandId: commandId ?? this.commandId,
      recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (commandId.present) {
      map['command_id'] = Variable<String>(commandId.value);
    }
    if (recordedAtUtc.present) {
      map['recorded_at_utc'] = Variable<int>(recordedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AggregationGroupsCompanion(')
          ..write('id: $id, ')
          ..write('commandId: $commandId, ')
          ..write('recordedAtUtc: $recordedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AggregationMembersTable extends AggregationMembers
    with TableInfo<$AggregationMembersTable, AggregationMemberRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AggregationMembersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [groupId, accountId, role, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'aggregation_members';
  @override
  VerificationContext validateIntegrity(
    Insertable<AggregationMemberRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {groupId, accountId};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {accountId},
    {groupId, role, position},
  ];
  @override
  AggregationMemberRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AggregationMemberRow(
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $AggregationMembersTable createAlias(String alias) {
    return $AggregationMembersTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class AggregationMemberRow extends DataClass
    implements Insertable<AggregationMemberRow> {
  final String groupId;
  final String accountId;
  final String role;
  final int position;
  const AggregationMemberRow({
    required this.groupId,
    required this.accountId,
    required this.role,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['group_id'] = Variable<String>(groupId);
    map['account_id'] = Variable<String>(accountId);
    map['role'] = Variable<String>(role);
    map['position'] = Variable<int>(position);
    return map;
  }

  AggregationMembersCompanion toCompanion(bool nullToAbsent) {
    return AggregationMembersCompanion(
      groupId: Value(groupId),
      accountId: Value(accountId),
      role: Value(role),
      position: Value(position),
    );
  }

  factory AggregationMemberRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AggregationMemberRow(
      groupId: serializer.fromJson<String>(json['groupId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      role: serializer.fromJson<String>(json['role']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'groupId': serializer.toJson<String>(groupId),
      'accountId': serializer.toJson<String>(accountId),
      'role': serializer.toJson<String>(role),
      'position': serializer.toJson<int>(position),
    };
  }

  AggregationMemberRow copyWith({
    String? groupId,
    String? accountId,
    String? role,
    int? position,
  }) => AggregationMemberRow(
    groupId: groupId ?? this.groupId,
    accountId: accountId ?? this.accountId,
    role: role ?? this.role,
    position: position ?? this.position,
  );
  AggregationMemberRow copyWithCompanion(AggregationMembersCompanion data) {
    return AggregationMemberRow(
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      role: data.role.present ? data.role.value : this.role,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AggregationMemberRow(')
          ..write('groupId: $groupId, ')
          ..write('accountId: $accountId, ')
          ..write('role: $role, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(groupId, accountId, role, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AggregationMemberRow &&
          other.groupId == this.groupId &&
          other.accountId == this.accountId &&
          other.role == this.role &&
          other.position == this.position);
}

class AggregationMembersCompanion
    extends UpdateCompanion<AggregationMemberRow> {
  final Value<String> groupId;
  final Value<String> accountId;
  final Value<String> role;
  final Value<int> position;
  final Value<int> rowid;
  const AggregationMembersCompanion({
    this.groupId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.role = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AggregationMembersCompanion.insert({
    required String groupId,
    required String accountId,
    required String role,
    required int position,
    this.rowid = const Value.absent(),
  }) : groupId = Value(groupId),
       accountId = Value(accountId),
       role = Value(role),
       position = Value(position);
  static Insertable<AggregationMemberRow> custom({
    Expression<String>? groupId,
    Expression<String>? accountId,
    Expression<String>? role,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (groupId != null) 'group_id': groupId,
      if (accountId != null) 'account_id': accountId,
      if (role != null) 'role': role,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AggregationMembersCompanion copyWith({
    Value<String>? groupId,
    Value<String>? accountId,
    Value<String>? role,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return AggregationMembersCompanion(
      groupId: groupId ?? this.groupId,
      accountId: accountId ?? this.accountId,
      role: role ?? this.role,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AggregationMembersCompanion(')
          ..write('groupId: $groupId, ')
          ..write('accountId: $accountId, ')
          ..write('role: $role, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AggregationRevisionsTable extends AggregationRevisions
    with TableInfo<$AggregationRevisionsTable, AggregationRevisionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AggregationRevisionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _effectiveDateMeta = const VerificationMeta(
    'effectiveDate',
  );
  @override
  late final GeneratedColumn<String> effectiveDate = GeneratedColumn<String>(
    'effective_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _representationMeta = const VerificationMeta(
    'representation',
  );
  @override
  late final GeneratedColumn<String> representation = GeneratedColumn<String>(
    'representation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priorRevisionIdMeta = const VerificationMeta(
    'priorRevisionId',
  );
  @override
  late final GeneratedColumn<String> priorRevisionId = GeneratedColumn<String>(
    'prior_revision_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
  static const VerificationMeta _reconciledMinorMeta = const VerificationMeta(
    'reconciledMinor',
  );
  @override
  late final GeneratedColumn<int> reconciledMinor = GeneratedColumn<int>(
    'reconciled_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reconciledCurrencyMeta =
      const VerificationMeta('reconciledCurrency');
  @override
  late final GeneratedColumn<String> reconciledCurrency =
      GeneratedColumn<String>(
        'reconciled_currency',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _adjustmentAccountIdMeta =
      const VerificationMeta('adjustmentAccountId');
  @override
  late final GeneratedColumn<String> adjustmentAccountId =
      GeneratedColumn<String>(
        'adjustment_account_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _adjustmentMinorMeta = const VerificationMeta(
    'adjustmentMinor',
  );
  @override
  late final GeneratedColumn<int> adjustmentMinor = GeneratedColumn<int>(
    'adjustment_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _adjustmentCurrencyMeta =
      const VerificationMeta('adjustmentCurrency');
  @override
  late final GeneratedColumn<String> adjustmentCurrency =
      GeneratedColumn<String>(
        'adjustment_currency',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _adjustmentReasonMeta = const VerificationMeta(
    'adjustmentReason',
  );
  @override
  late final GeneratedColumn<String> adjustmentReason = GeneratedColumn<String>(
    'adjustment_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _adjustmentOperationIdMeta =
      const VerificationMeta('adjustmentOperationId');
  @override
  late final GeneratedColumn<String> adjustmentOperationId =
      GeneratedColumn<String>(
        'adjustment_operation_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _supersedesIdMeta = const VerificationMeta(
    'supersedesId',
  );
  @override
  late final GeneratedColumn<String> supersedesId = GeneratedColumn<String>(
    'supersedes_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _reviewStatusMeta = const VerificationMeta(
    'reviewStatus',
  );
  @override
  late final GeneratedColumn<String> reviewStatus = GeneratedColumn<String>(
    'review_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandIdMeta = const VerificationMeta(
    'commandId',
  );
  @override
  late final GeneratedColumn<String> commandId = GeneratedColumn<String>(
    'command_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtUtcMeta = const VerificationMeta(
    'recordedAtUtc',
  );
  @override
  late final GeneratedColumn<int> recordedAtUtc = GeneratedColumn<int>(
    'recorded_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    groupId,
    effectiveDate,
    representation,
    priorRevisionId,
    reason,
    reconciledMinor,
    reconciledCurrency,
    adjustmentAccountId,
    adjustmentMinor,
    adjustmentCurrency,
    adjustmentReason,
    adjustmentOperationId,
    supersedesId,
    reviewStatus,
    commandId,
    recordedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'aggregation_revisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<AggregationRevisionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('effective_date')) {
      context.handle(
        _effectiveDateMeta,
        effectiveDate.isAcceptableOrUnknown(
          data['effective_date']!,
          _effectiveDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveDateMeta);
    }
    if (data.containsKey('representation')) {
      context.handle(
        _representationMeta,
        representation.isAcceptableOrUnknown(
          data['representation']!,
          _representationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_representationMeta);
    }
    if (data.containsKey('prior_revision_id')) {
      context.handle(
        _priorRevisionIdMeta,
        priorRevisionId.isAcceptableOrUnknown(
          data['prior_revision_id']!,
          _priorRevisionIdMeta,
        ),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('reconciled_minor')) {
      context.handle(
        _reconciledMinorMeta,
        reconciledMinor.isAcceptableOrUnknown(
          data['reconciled_minor']!,
          _reconciledMinorMeta,
        ),
      );
    }
    if (data.containsKey('reconciled_currency')) {
      context.handle(
        _reconciledCurrencyMeta,
        reconciledCurrency.isAcceptableOrUnknown(
          data['reconciled_currency']!,
          _reconciledCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('adjustment_account_id')) {
      context.handle(
        _adjustmentAccountIdMeta,
        adjustmentAccountId.isAcceptableOrUnknown(
          data['adjustment_account_id']!,
          _adjustmentAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('adjustment_minor')) {
      context.handle(
        _adjustmentMinorMeta,
        adjustmentMinor.isAcceptableOrUnknown(
          data['adjustment_minor']!,
          _adjustmentMinorMeta,
        ),
      );
    }
    if (data.containsKey('adjustment_currency')) {
      context.handle(
        _adjustmentCurrencyMeta,
        adjustmentCurrency.isAcceptableOrUnknown(
          data['adjustment_currency']!,
          _adjustmentCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('adjustment_reason')) {
      context.handle(
        _adjustmentReasonMeta,
        adjustmentReason.isAcceptableOrUnknown(
          data['adjustment_reason']!,
          _adjustmentReasonMeta,
        ),
      );
    }
    if (data.containsKey('adjustment_operation_id')) {
      context.handle(
        _adjustmentOperationIdMeta,
        adjustmentOperationId.isAcceptableOrUnknown(
          data['adjustment_operation_id']!,
          _adjustmentOperationIdMeta,
        ),
      );
    }
    if (data.containsKey('supersedes_id')) {
      context.handle(
        _supersedesIdMeta,
        supersedesId.isAcceptableOrUnknown(
          data['supersedes_id']!,
          _supersedesIdMeta,
        ),
      );
    }
    if (data.containsKey('review_status')) {
      context.handle(
        _reviewStatusMeta,
        reviewStatus.isAcceptableOrUnknown(
          data['review_status']!,
          _reviewStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reviewStatusMeta);
    }
    if (data.containsKey('command_id')) {
      context.handle(
        _commandIdMeta,
        commandId.isAcceptableOrUnknown(data['command_id']!, _commandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandIdMeta);
    }
    if (data.containsKey('recorded_at_utc')) {
      context.handle(
        _recordedAtUtcMeta,
        recordedAtUtc.isAcceptableOrUnknown(
          data['recorded_at_utc']!,
          _recordedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AggregationRevisionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AggregationRevisionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      effectiveDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_date'],
      )!,
      representation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}representation'],
      )!,
      priorRevisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prior_revision_id'],
      ),
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      reconciledMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reconciled_minor'],
      ),
      reconciledCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reconciled_currency'],
      ),
      adjustmentAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adjustment_account_id'],
      ),
      adjustmentMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}adjustment_minor'],
      ),
      adjustmentCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adjustment_currency'],
      ),
      adjustmentReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adjustment_reason'],
      ),
      adjustmentOperationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adjustment_operation_id'],
      ),
      supersedesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supersedes_id'],
      ),
      reviewStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review_status'],
      )!,
      commandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command_id'],
      )!,
      recordedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_utc'],
      )!,
    );
  }

  @override
  $AggregationRevisionsTable createAlias(String alias) {
    return $AggregationRevisionsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class AggregationRevisionRow extends DataClass
    implements Insertable<AggregationRevisionRow> {
  final String id;
  final String groupId;
  final String effectiveDate;
  final String representation;
  final String? priorRevisionId;
  final String? reason;
  final int? reconciledMinor;
  final String? reconciledCurrency;
  final String? adjustmentAccountId;
  final int? adjustmentMinor;
  final String? adjustmentCurrency;
  final String? adjustmentReason;

  /// The operation that posted the explained adjustment into the newly
  /// active representation, when the adjustment targets it.
  final String? adjustmentOperationId;

  /// The earlier choice this revision corrects; at most one successor.
  final String? supersedesId;
  final String reviewStatus;
  final String commandId;
  final int recordedAtUtc;
  const AggregationRevisionRow({
    required this.id,
    required this.groupId,
    required this.effectiveDate,
    required this.representation,
    this.priorRevisionId,
    this.reason,
    this.reconciledMinor,
    this.reconciledCurrency,
    this.adjustmentAccountId,
    this.adjustmentMinor,
    this.adjustmentCurrency,
    this.adjustmentReason,
    this.adjustmentOperationId,
    this.supersedesId,
    required this.reviewStatus,
    required this.commandId,
    required this.recordedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['group_id'] = Variable<String>(groupId);
    map['effective_date'] = Variable<String>(effectiveDate);
    map['representation'] = Variable<String>(representation);
    if (!nullToAbsent || priorRevisionId != null) {
      map['prior_revision_id'] = Variable<String>(priorRevisionId);
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || reconciledMinor != null) {
      map['reconciled_minor'] = Variable<int>(reconciledMinor);
    }
    if (!nullToAbsent || reconciledCurrency != null) {
      map['reconciled_currency'] = Variable<String>(reconciledCurrency);
    }
    if (!nullToAbsent || adjustmentAccountId != null) {
      map['adjustment_account_id'] = Variable<String>(adjustmentAccountId);
    }
    if (!nullToAbsent || adjustmentMinor != null) {
      map['adjustment_minor'] = Variable<int>(adjustmentMinor);
    }
    if (!nullToAbsent || adjustmentCurrency != null) {
      map['adjustment_currency'] = Variable<String>(adjustmentCurrency);
    }
    if (!nullToAbsent || adjustmentReason != null) {
      map['adjustment_reason'] = Variable<String>(adjustmentReason);
    }
    if (!nullToAbsent || adjustmentOperationId != null) {
      map['adjustment_operation_id'] = Variable<String>(adjustmentOperationId);
    }
    if (!nullToAbsent || supersedesId != null) {
      map['supersedes_id'] = Variable<String>(supersedesId);
    }
    map['review_status'] = Variable<String>(reviewStatus);
    map['command_id'] = Variable<String>(commandId);
    map['recorded_at_utc'] = Variable<int>(recordedAtUtc);
    return map;
  }

  AggregationRevisionsCompanion toCompanion(bool nullToAbsent) {
    return AggregationRevisionsCompanion(
      id: Value(id),
      groupId: Value(groupId),
      effectiveDate: Value(effectiveDate),
      representation: Value(representation),
      priorRevisionId: priorRevisionId == null && nullToAbsent
          ? const Value.absent()
          : Value(priorRevisionId),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      reconciledMinor: reconciledMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(reconciledMinor),
      reconciledCurrency: reconciledCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(reconciledCurrency),
      adjustmentAccountId: adjustmentAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(adjustmentAccountId),
      adjustmentMinor: adjustmentMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(adjustmentMinor),
      adjustmentCurrency: adjustmentCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(adjustmentCurrency),
      adjustmentReason: adjustmentReason == null && nullToAbsent
          ? const Value.absent()
          : Value(adjustmentReason),
      adjustmentOperationId: adjustmentOperationId == null && nullToAbsent
          ? const Value.absent()
          : Value(adjustmentOperationId),
      supersedesId: supersedesId == null && nullToAbsent
          ? const Value.absent()
          : Value(supersedesId),
      reviewStatus: Value(reviewStatus),
      commandId: Value(commandId),
      recordedAtUtc: Value(recordedAtUtc),
    );
  }

  factory AggregationRevisionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AggregationRevisionRow(
      id: serializer.fromJson<String>(json['id']),
      groupId: serializer.fromJson<String>(json['groupId']),
      effectiveDate: serializer.fromJson<String>(json['effectiveDate']),
      representation: serializer.fromJson<String>(json['representation']),
      priorRevisionId: serializer.fromJson<String?>(json['priorRevisionId']),
      reason: serializer.fromJson<String?>(json['reason']),
      reconciledMinor: serializer.fromJson<int?>(json['reconciledMinor']),
      reconciledCurrency: serializer.fromJson<String?>(
        json['reconciledCurrency'],
      ),
      adjustmentAccountId: serializer.fromJson<String?>(
        json['adjustmentAccountId'],
      ),
      adjustmentMinor: serializer.fromJson<int?>(json['adjustmentMinor']),
      adjustmentCurrency: serializer.fromJson<String?>(
        json['adjustmentCurrency'],
      ),
      adjustmentReason: serializer.fromJson<String?>(json['adjustmentReason']),
      adjustmentOperationId: serializer.fromJson<String?>(
        json['adjustmentOperationId'],
      ),
      supersedesId: serializer.fromJson<String?>(json['supersedesId']),
      reviewStatus: serializer.fromJson<String>(json['reviewStatus']),
      commandId: serializer.fromJson<String>(json['commandId']),
      recordedAtUtc: serializer.fromJson<int>(json['recordedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'groupId': serializer.toJson<String>(groupId),
      'effectiveDate': serializer.toJson<String>(effectiveDate),
      'representation': serializer.toJson<String>(representation),
      'priorRevisionId': serializer.toJson<String?>(priorRevisionId),
      'reason': serializer.toJson<String?>(reason),
      'reconciledMinor': serializer.toJson<int?>(reconciledMinor),
      'reconciledCurrency': serializer.toJson<String?>(reconciledCurrency),
      'adjustmentAccountId': serializer.toJson<String?>(adjustmentAccountId),
      'adjustmentMinor': serializer.toJson<int?>(adjustmentMinor),
      'adjustmentCurrency': serializer.toJson<String?>(adjustmentCurrency),
      'adjustmentReason': serializer.toJson<String?>(adjustmentReason),
      'adjustmentOperationId': serializer.toJson<String?>(
        adjustmentOperationId,
      ),
      'supersedesId': serializer.toJson<String?>(supersedesId),
      'reviewStatus': serializer.toJson<String>(reviewStatus),
      'commandId': serializer.toJson<String>(commandId),
      'recordedAtUtc': serializer.toJson<int>(recordedAtUtc),
    };
  }

  AggregationRevisionRow copyWith({
    String? id,
    String? groupId,
    String? effectiveDate,
    String? representation,
    Value<String?> priorRevisionId = const Value.absent(),
    Value<String?> reason = const Value.absent(),
    Value<int?> reconciledMinor = const Value.absent(),
    Value<String?> reconciledCurrency = const Value.absent(),
    Value<String?> adjustmentAccountId = const Value.absent(),
    Value<int?> adjustmentMinor = const Value.absent(),
    Value<String?> adjustmentCurrency = const Value.absent(),
    Value<String?> adjustmentReason = const Value.absent(),
    Value<String?> adjustmentOperationId = const Value.absent(),
    Value<String?> supersedesId = const Value.absent(),
    String? reviewStatus,
    String? commandId,
    int? recordedAtUtc,
  }) => AggregationRevisionRow(
    id: id ?? this.id,
    groupId: groupId ?? this.groupId,
    effectiveDate: effectiveDate ?? this.effectiveDate,
    representation: representation ?? this.representation,
    priorRevisionId: priorRevisionId.present
        ? priorRevisionId.value
        : this.priorRevisionId,
    reason: reason.present ? reason.value : this.reason,
    reconciledMinor: reconciledMinor.present
        ? reconciledMinor.value
        : this.reconciledMinor,
    reconciledCurrency: reconciledCurrency.present
        ? reconciledCurrency.value
        : this.reconciledCurrency,
    adjustmentAccountId: adjustmentAccountId.present
        ? adjustmentAccountId.value
        : this.adjustmentAccountId,
    adjustmentMinor: adjustmentMinor.present
        ? adjustmentMinor.value
        : this.adjustmentMinor,
    adjustmentCurrency: adjustmentCurrency.present
        ? adjustmentCurrency.value
        : this.adjustmentCurrency,
    adjustmentReason: adjustmentReason.present
        ? adjustmentReason.value
        : this.adjustmentReason,
    adjustmentOperationId: adjustmentOperationId.present
        ? adjustmentOperationId.value
        : this.adjustmentOperationId,
    supersedesId: supersedesId.present ? supersedesId.value : this.supersedesId,
    reviewStatus: reviewStatus ?? this.reviewStatus,
    commandId: commandId ?? this.commandId,
    recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
  );
  AggregationRevisionRow copyWithCompanion(AggregationRevisionsCompanion data) {
    return AggregationRevisionRow(
      id: data.id.present ? data.id.value : this.id,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      effectiveDate: data.effectiveDate.present
          ? data.effectiveDate.value
          : this.effectiveDate,
      representation: data.representation.present
          ? data.representation.value
          : this.representation,
      priorRevisionId: data.priorRevisionId.present
          ? data.priorRevisionId.value
          : this.priorRevisionId,
      reason: data.reason.present ? data.reason.value : this.reason,
      reconciledMinor: data.reconciledMinor.present
          ? data.reconciledMinor.value
          : this.reconciledMinor,
      reconciledCurrency: data.reconciledCurrency.present
          ? data.reconciledCurrency.value
          : this.reconciledCurrency,
      adjustmentAccountId: data.adjustmentAccountId.present
          ? data.adjustmentAccountId.value
          : this.adjustmentAccountId,
      adjustmentMinor: data.adjustmentMinor.present
          ? data.adjustmentMinor.value
          : this.adjustmentMinor,
      adjustmentCurrency: data.adjustmentCurrency.present
          ? data.adjustmentCurrency.value
          : this.adjustmentCurrency,
      adjustmentReason: data.adjustmentReason.present
          ? data.adjustmentReason.value
          : this.adjustmentReason,
      adjustmentOperationId: data.adjustmentOperationId.present
          ? data.adjustmentOperationId.value
          : this.adjustmentOperationId,
      supersedesId: data.supersedesId.present
          ? data.supersedesId.value
          : this.supersedesId,
      reviewStatus: data.reviewStatus.present
          ? data.reviewStatus.value
          : this.reviewStatus,
      commandId: data.commandId.present ? data.commandId.value : this.commandId,
      recordedAtUtc: data.recordedAtUtc.present
          ? data.recordedAtUtc.value
          : this.recordedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AggregationRevisionRow(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('effectiveDate: $effectiveDate, ')
          ..write('representation: $representation, ')
          ..write('priorRevisionId: $priorRevisionId, ')
          ..write('reason: $reason, ')
          ..write('reconciledMinor: $reconciledMinor, ')
          ..write('reconciledCurrency: $reconciledCurrency, ')
          ..write('adjustmentAccountId: $adjustmentAccountId, ')
          ..write('adjustmentMinor: $adjustmentMinor, ')
          ..write('adjustmentCurrency: $adjustmentCurrency, ')
          ..write('adjustmentReason: $adjustmentReason, ')
          ..write('adjustmentOperationId: $adjustmentOperationId, ')
          ..write('supersedesId: $supersedesId, ')
          ..write('reviewStatus: $reviewStatus, ')
          ..write('commandId: $commandId, ')
          ..write('recordedAtUtc: $recordedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    groupId,
    effectiveDate,
    representation,
    priorRevisionId,
    reason,
    reconciledMinor,
    reconciledCurrency,
    adjustmentAccountId,
    adjustmentMinor,
    adjustmentCurrency,
    adjustmentReason,
    adjustmentOperationId,
    supersedesId,
    reviewStatus,
    commandId,
    recordedAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AggregationRevisionRow &&
          other.id == this.id &&
          other.groupId == this.groupId &&
          other.effectiveDate == this.effectiveDate &&
          other.representation == this.representation &&
          other.priorRevisionId == this.priorRevisionId &&
          other.reason == this.reason &&
          other.reconciledMinor == this.reconciledMinor &&
          other.reconciledCurrency == this.reconciledCurrency &&
          other.adjustmentAccountId == this.adjustmentAccountId &&
          other.adjustmentMinor == this.adjustmentMinor &&
          other.adjustmentCurrency == this.adjustmentCurrency &&
          other.adjustmentReason == this.adjustmentReason &&
          other.adjustmentOperationId == this.adjustmentOperationId &&
          other.supersedesId == this.supersedesId &&
          other.reviewStatus == this.reviewStatus &&
          other.commandId == this.commandId &&
          other.recordedAtUtc == this.recordedAtUtc);
}

class AggregationRevisionsCompanion
    extends UpdateCompanion<AggregationRevisionRow> {
  final Value<String> id;
  final Value<String> groupId;
  final Value<String> effectiveDate;
  final Value<String> representation;
  final Value<String?> priorRevisionId;
  final Value<String?> reason;
  final Value<int?> reconciledMinor;
  final Value<String?> reconciledCurrency;
  final Value<String?> adjustmentAccountId;
  final Value<int?> adjustmentMinor;
  final Value<String?> adjustmentCurrency;
  final Value<String?> adjustmentReason;
  final Value<String?> adjustmentOperationId;
  final Value<String?> supersedesId;
  final Value<String> reviewStatus;
  final Value<String> commandId;
  final Value<int> recordedAtUtc;
  final Value<int> rowid;
  const AggregationRevisionsCompanion({
    this.id = const Value.absent(),
    this.groupId = const Value.absent(),
    this.effectiveDate = const Value.absent(),
    this.representation = const Value.absent(),
    this.priorRevisionId = const Value.absent(),
    this.reason = const Value.absent(),
    this.reconciledMinor = const Value.absent(),
    this.reconciledCurrency = const Value.absent(),
    this.adjustmentAccountId = const Value.absent(),
    this.adjustmentMinor = const Value.absent(),
    this.adjustmentCurrency = const Value.absent(),
    this.adjustmentReason = const Value.absent(),
    this.adjustmentOperationId = const Value.absent(),
    this.supersedesId = const Value.absent(),
    this.reviewStatus = const Value.absent(),
    this.commandId = const Value.absent(),
    this.recordedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AggregationRevisionsCompanion.insert({
    required String id,
    required String groupId,
    required String effectiveDate,
    required String representation,
    this.priorRevisionId = const Value.absent(),
    this.reason = const Value.absent(),
    this.reconciledMinor = const Value.absent(),
    this.reconciledCurrency = const Value.absent(),
    this.adjustmentAccountId = const Value.absent(),
    this.adjustmentMinor = const Value.absent(),
    this.adjustmentCurrency = const Value.absent(),
    this.adjustmentReason = const Value.absent(),
    this.adjustmentOperationId = const Value.absent(),
    this.supersedesId = const Value.absent(),
    required String reviewStatus,
    required String commandId,
    required int recordedAtUtc,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       groupId = Value(groupId),
       effectiveDate = Value(effectiveDate),
       representation = Value(representation),
       reviewStatus = Value(reviewStatus),
       commandId = Value(commandId),
       recordedAtUtc = Value(recordedAtUtc);
  static Insertable<AggregationRevisionRow> custom({
    Expression<String>? id,
    Expression<String>? groupId,
    Expression<String>? effectiveDate,
    Expression<String>? representation,
    Expression<String>? priorRevisionId,
    Expression<String>? reason,
    Expression<int>? reconciledMinor,
    Expression<String>? reconciledCurrency,
    Expression<String>? adjustmentAccountId,
    Expression<int>? adjustmentMinor,
    Expression<String>? adjustmentCurrency,
    Expression<String>? adjustmentReason,
    Expression<String>? adjustmentOperationId,
    Expression<String>? supersedesId,
    Expression<String>? reviewStatus,
    Expression<String>? commandId,
    Expression<int>? recordedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupId != null) 'group_id': groupId,
      if (effectiveDate != null) 'effective_date': effectiveDate,
      if (representation != null) 'representation': representation,
      if (priorRevisionId != null) 'prior_revision_id': priorRevisionId,
      if (reason != null) 'reason': reason,
      if (reconciledMinor != null) 'reconciled_minor': reconciledMinor,
      if (reconciledCurrency != null) 'reconciled_currency': reconciledCurrency,
      if (adjustmentAccountId != null)
        'adjustment_account_id': adjustmentAccountId,
      if (adjustmentMinor != null) 'adjustment_minor': adjustmentMinor,
      if (adjustmentCurrency != null) 'adjustment_currency': adjustmentCurrency,
      if (adjustmentReason != null) 'adjustment_reason': adjustmentReason,
      if (adjustmentOperationId != null)
        'adjustment_operation_id': adjustmentOperationId,
      if (supersedesId != null) 'supersedes_id': supersedesId,
      if (reviewStatus != null) 'review_status': reviewStatus,
      if (commandId != null) 'command_id': commandId,
      if (recordedAtUtc != null) 'recorded_at_utc': recordedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AggregationRevisionsCompanion copyWith({
    Value<String>? id,
    Value<String>? groupId,
    Value<String>? effectiveDate,
    Value<String>? representation,
    Value<String?>? priorRevisionId,
    Value<String?>? reason,
    Value<int?>? reconciledMinor,
    Value<String?>? reconciledCurrency,
    Value<String?>? adjustmentAccountId,
    Value<int?>? adjustmentMinor,
    Value<String?>? adjustmentCurrency,
    Value<String?>? adjustmentReason,
    Value<String?>? adjustmentOperationId,
    Value<String?>? supersedesId,
    Value<String>? reviewStatus,
    Value<String>? commandId,
    Value<int>? recordedAtUtc,
    Value<int>? rowid,
  }) {
    return AggregationRevisionsCompanion(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      representation: representation ?? this.representation,
      priorRevisionId: priorRevisionId ?? this.priorRevisionId,
      reason: reason ?? this.reason,
      reconciledMinor: reconciledMinor ?? this.reconciledMinor,
      reconciledCurrency: reconciledCurrency ?? this.reconciledCurrency,
      adjustmentAccountId: adjustmentAccountId ?? this.adjustmentAccountId,
      adjustmentMinor: adjustmentMinor ?? this.adjustmentMinor,
      adjustmentCurrency: adjustmentCurrency ?? this.adjustmentCurrency,
      adjustmentReason: adjustmentReason ?? this.adjustmentReason,
      adjustmentOperationId:
          adjustmentOperationId ?? this.adjustmentOperationId,
      supersedesId: supersedesId ?? this.supersedesId,
      reviewStatus: reviewStatus ?? this.reviewStatus,
      commandId: commandId ?? this.commandId,
      recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (effectiveDate.present) {
      map['effective_date'] = Variable<String>(effectiveDate.value);
    }
    if (representation.present) {
      map['representation'] = Variable<String>(representation.value);
    }
    if (priorRevisionId.present) {
      map['prior_revision_id'] = Variable<String>(priorRevisionId.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (reconciledMinor.present) {
      map['reconciled_minor'] = Variable<int>(reconciledMinor.value);
    }
    if (reconciledCurrency.present) {
      map['reconciled_currency'] = Variable<String>(reconciledCurrency.value);
    }
    if (adjustmentAccountId.present) {
      map['adjustment_account_id'] = Variable<String>(
        adjustmentAccountId.value,
      );
    }
    if (adjustmentMinor.present) {
      map['adjustment_minor'] = Variable<int>(adjustmentMinor.value);
    }
    if (adjustmentCurrency.present) {
      map['adjustment_currency'] = Variable<String>(adjustmentCurrency.value);
    }
    if (adjustmentReason.present) {
      map['adjustment_reason'] = Variable<String>(adjustmentReason.value);
    }
    if (adjustmentOperationId.present) {
      map['adjustment_operation_id'] = Variable<String>(
        adjustmentOperationId.value,
      );
    }
    if (supersedesId.present) {
      map['supersedes_id'] = Variable<String>(supersedesId.value);
    }
    if (reviewStatus.present) {
      map['review_status'] = Variable<String>(reviewStatus.value);
    }
    if (commandId.present) {
      map['command_id'] = Variable<String>(commandId.value);
    }
    if (recordedAtUtc.present) {
      map['recorded_at_utc'] = Variable<int>(recordedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AggregationRevisionsCompanion(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('effectiveDate: $effectiveDate, ')
          ..write('representation: $representation, ')
          ..write('priorRevisionId: $priorRevisionId, ')
          ..write('reason: $reason, ')
          ..write('reconciledMinor: $reconciledMinor, ')
          ..write('reconciledCurrency: $reconciledCurrency, ')
          ..write('adjustmentAccountId: $adjustmentAccountId, ')
          ..write('adjustmentMinor: $adjustmentMinor, ')
          ..write('adjustmentCurrency: $adjustmentCurrency, ')
          ..write('adjustmentReason: $adjustmentReason, ')
          ..write('adjustmentOperationId: $adjustmentOperationId, ')
          ..write('supersedesId: $supersedesId, ')
          ..write('reviewStatus: $reviewStatus, ')
          ..write('commandId: $commandId, ')
          ..write('recordedAtUtc: $recordedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FxEvidenceRetirementsTable extends FxEvidenceRetirements
    with TableInfo<$FxEvidenceRetirementsTable, FxRetirementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FxEvidenceRetirementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _evidenceIdMeta = const VerificationMeta(
    'evidenceId',
  );
  @override
  late final GeneratedColumn<String> evidenceId = GeneratedColumn<String>(
    'evidence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtUtcMeta = const VerificationMeta(
    'recordedAtUtc',
  );
  @override
  late final GeneratedColumn<int> recordedAtUtc = GeneratedColumn<int>(
    'recorded_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ledgerRevisionMeta = const VerificationMeta(
    'ledgerRevision',
  );
  @override
  late final GeneratedColumn<int> ledgerRevision = GeneratedColumn<int>(
    'ledger_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    evidenceId,
    reason,
    recordedAtUtc,
    ledgerRevision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fx_evidence_retirements';
  @override
  VerificationContext validateIntegrity(
    Insertable<FxRetirementRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('evidence_id')) {
      context.handle(
        _evidenceIdMeta,
        evidenceId.isAcceptableOrUnknown(data['evidence_id']!, _evidenceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_evidenceIdMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('recorded_at_utc')) {
      context.handle(
        _recordedAtUtcMeta,
        recordedAtUtc.isAcceptableOrUnknown(
          data['recorded_at_utc']!,
          _recordedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtUtcMeta);
    }
    if (data.containsKey('ledger_revision')) {
      context.handle(
        _ledgerRevisionMeta,
        ledgerRevision.isAcceptableOrUnknown(
          data['ledger_revision']!,
          _ledgerRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ledgerRevisionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {evidenceId};
  @override
  FxRetirementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FxRetirementRow(
      evidenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence_id'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      recordedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_utc'],
      )!,
      ledgerRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ledger_revision'],
      )!,
    );
  }

  @override
  $FxEvidenceRetirementsTable createAlias(String alias) {
    return $FxEvidenceRetirementsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class FxRetirementRow extends DataClass implements Insertable<FxRetirementRow> {
  final String evidenceId;
  final String reason;
  final int recordedAtUtc;
  final int ledgerRevision;
  const FxRetirementRow({
    required this.evidenceId,
    required this.reason,
    required this.recordedAtUtc,
    required this.ledgerRevision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['evidence_id'] = Variable<String>(evidenceId);
    map['reason'] = Variable<String>(reason);
    map['recorded_at_utc'] = Variable<int>(recordedAtUtc);
    map['ledger_revision'] = Variable<int>(ledgerRevision);
    return map;
  }

  FxEvidenceRetirementsCompanion toCompanion(bool nullToAbsent) {
    return FxEvidenceRetirementsCompanion(
      evidenceId: Value(evidenceId),
      reason: Value(reason),
      recordedAtUtc: Value(recordedAtUtc),
      ledgerRevision: Value(ledgerRevision),
    );
  }

  factory FxRetirementRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FxRetirementRow(
      evidenceId: serializer.fromJson<String>(json['evidenceId']),
      reason: serializer.fromJson<String>(json['reason']),
      recordedAtUtc: serializer.fromJson<int>(json['recordedAtUtc']),
      ledgerRevision: serializer.fromJson<int>(json['ledgerRevision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'evidenceId': serializer.toJson<String>(evidenceId),
      'reason': serializer.toJson<String>(reason),
      'recordedAtUtc': serializer.toJson<int>(recordedAtUtc),
      'ledgerRevision': serializer.toJson<int>(ledgerRevision),
    };
  }

  FxRetirementRow copyWith({
    String? evidenceId,
    String? reason,
    int? recordedAtUtc,
    int? ledgerRevision,
  }) => FxRetirementRow(
    evidenceId: evidenceId ?? this.evidenceId,
    reason: reason ?? this.reason,
    recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
    ledgerRevision: ledgerRevision ?? this.ledgerRevision,
  );
  FxRetirementRow copyWithCompanion(FxEvidenceRetirementsCompanion data) {
    return FxRetirementRow(
      evidenceId: data.evidenceId.present
          ? data.evidenceId.value
          : this.evidenceId,
      reason: data.reason.present ? data.reason.value : this.reason,
      recordedAtUtc: data.recordedAtUtc.present
          ? data.recordedAtUtc.value
          : this.recordedAtUtc,
      ledgerRevision: data.ledgerRevision.present
          ? data.ledgerRevision.value
          : this.ledgerRevision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FxRetirementRow(')
          ..write('evidenceId: $evidenceId, ')
          ..write('reason: $reason, ')
          ..write('recordedAtUtc: $recordedAtUtc, ')
          ..write('ledgerRevision: $ledgerRevision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(evidenceId, reason, recordedAtUtc, ledgerRevision);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FxRetirementRow &&
          other.evidenceId == this.evidenceId &&
          other.reason == this.reason &&
          other.recordedAtUtc == this.recordedAtUtc &&
          other.ledgerRevision == this.ledgerRevision);
}

class FxEvidenceRetirementsCompanion extends UpdateCompanion<FxRetirementRow> {
  final Value<String> evidenceId;
  final Value<String> reason;
  final Value<int> recordedAtUtc;
  final Value<int> ledgerRevision;
  final Value<int> rowid;
  const FxEvidenceRetirementsCompanion({
    this.evidenceId = const Value.absent(),
    this.reason = const Value.absent(),
    this.recordedAtUtc = const Value.absent(),
    this.ledgerRevision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FxEvidenceRetirementsCompanion.insert({
    required String evidenceId,
    required String reason,
    required int recordedAtUtc,
    required int ledgerRevision,
    this.rowid = const Value.absent(),
  }) : evidenceId = Value(evidenceId),
       reason = Value(reason),
       recordedAtUtc = Value(recordedAtUtc),
       ledgerRevision = Value(ledgerRevision);
  static Insertable<FxRetirementRow> custom({
    Expression<String>? evidenceId,
    Expression<String>? reason,
    Expression<int>? recordedAtUtc,
    Expression<int>? ledgerRevision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (evidenceId != null) 'evidence_id': evidenceId,
      if (reason != null) 'reason': reason,
      if (recordedAtUtc != null) 'recorded_at_utc': recordedAtUtc,
      if (ledgerRevision != null) 'ledger_revision': ledgerRevision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FxEvidenceRetirementsCompanion copyWith({
    Value<String>? evidenceId,
    Value<String>? reason,
    Value<int>? recordedAtUtc,
    Value<int>? ledgerRevision,
    Value<int>? rowid,
  }) {
    return FxEvidenceRetirementsCompanion(
      evidenceId: evidenceId ?? this.evidenceId,
      reason: reason ?? this.reason,
      recordedAtUtc: recordedAtUtc ?? this.recordedAtUtc,
      ledgerRevision: ledgerRevision ?? this.ledgerRevision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (evidenceId.present) {
      map['evidence_id'] = Variable<String>(evidenceId.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (recordedAtUtc.present) {
      map['recorded_at_utc'] = Variable<int>(recordedAtUtc.value);
    }
    if (ledgerRevision.present) {
      map['ledger_revision'] = Variable<int>(ledgerRevision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FxEvidenceRetirementsCompanion(')
          ..write('evidenceId: $evidenceId, ')
          ..write('reason: $reason, ')
          ..write('recordedAtUtc: $recordedAtUtc, ')
          ..write('ledgerRevision: $ledgerRevision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TemplatesTable extends Templates
    with TableInfo<$TemplatesTable, TemplateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountCurrencyMeta = const VerificationMeta(
    'amountCurrency',
  );
  @override
  late final GeneratedColumn<String> amountCurrency = GeneratedColumn<String>(
    'amount_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recurrenceDayMeta = const VerificationMeta(
    'recurrenceDay',
  );
  @override
  late final GeneratedColumn<int> recurrenceDay = GeneratedColumn<int>(
    'recurrence_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recurrenceStartsOnMeta =
      const VerificationMeta('recurrenceStartsOn');
  @override
  late final GeneratedColumn<String> recurrenceStartsOn =
      GeneratedColumn<String>(
        'recurrence_starts_on',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recurrenceEndsOnMeta = const VerificationMeta(
    'recurrenceEndsOn',
  );
  @override
  late final GeneratedColumn<String> recurrenceEndsOn = GeneratedColumn<String>(
    'recurrence_ends_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
  );
  static const VerificationMeta _updatedAtUtcMeta = const VerificationMeta(
    'updatedAtUtc',
  );
  @override
  late final GeneratedColumn<int> updatedAtUtc = GeneratedColumn<int>(
    'updated_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    accountId,
    amountMinor,
    amountCurrency,
    categoryId,
    note,
    recurrenceDay,
    recurrenceStartsOn,
    recurrenceEndsOn,
    archived,
    updatedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<TemplateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    }
    if (data.containsKey('amount_currency')) {
      context.handle(
        _amountCurrencyMeta,
        amountCurrency.isAcceptableOrUnknown(
          data['amount_currency']!,
          _amountCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('recurrence_day')) {
      context.handle(
        _recurrenceDayMeta,
        recurrenceDay.isAcceptableOrUnknown(
          data['recurrence_day']!,
          _recurrenceDayMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_starts_on')) {
      context.handle(
        _recurrenceStartsOnMeta,
        recurrenceStartsOn.isAcceptableOrUnknown(
          data['recurrence_starts_on']!,
          _recurrenceStartsOnMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_ends_on')) {
      context.handle(
        _recurrenceEndsOnMeta,
        recurrenceEndsOn.isAcceptableOrUnknown(
          data['recurrence_ends_on']!,
          _recurrenceEndsOnMeta,
        ),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    } else if (isInserting) {
      context.missing(_archivedMeta);
    }
    if (data.containsKey('updated_at_utc')) {
      context.handle(
        _updatedAtUtcMeta,
        updatedAtUtc.isAcceptableOrUnknown(
          data['updated_at_utc']!,
          _updatedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TemplateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TemplateRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      ),
      amountCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}amount_currency'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      recurrenceDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recurrence_day'],
      ),
      recurrenceStartsOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence_starts_on'],
      ),
      recurrenceEndsOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence_ends_on'],
      ),
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      updatedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_utc'],
      )!,
    );
  }

  @override
  $TemplatesTable createAlias(String alias) {
    return $TemplatesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class TemplateRow extends DataClass implements Insertable<TemplateRow> {
  final String id;
  final String name;
  final String type;
  final String? accountId;
  final int? amountMinor;
  final String? amountCurrency;
  final String? categoryId;
  final String? note;
  final int? recurrenceDay;
  final String? recurrenceStartsOn;
  final String? recurrenceEndsOn;
  final bool archived;
  final int updatedAtUtc;
  const TemplateRow({
    required this.id,
    required this.name,
    required this.type,
    this.accountId,
    this.amountMinor,
    this.amountCurrency,
    this.categoryId,
    this.note,
    this.recurrenceDay,
    this.recurrenceStartsOn,
    this.recurrenceEndsOn,
    required this.archived,
    required this.updatedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || amountMinor != null) {
      map['amount_minor'] = Variable<int>(amountMinor);
    }
    if (!nullToAbsent || amountCurrency != null) {
      map['amount_currency'] = Variable<String>(amountCurrency);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || recurrenceDay != null) {
      map['recurrence_day'] = Variable<int>(recurrenceDay);
    }
    if (!nullToAbsent || recurrenceStartsOn != null) {
      map['recurrence_starts_on'] = Variable<String>(recurrenceStartsOn);
    }
    if (!nullToAbsent || recurrenceEndsOn != null) {
      map['recurrence_ends_on'] = Variable<String>(recurrenceEndsOn);
    }
    map['archived'] = Variable<bool>(archived);
    map['updated_at_utc'] = Variable<int>(updatedAtUtc);
    return map;
  }

  TemplatesCompanion toCompanion(bool nullToAbsent) {
    return TemplatesCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      amountMinor: amountMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(amountMinor),
      amountCurrency: amountCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(amountCurrency),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      recurrenceDay: recurrenceDay == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceDay),
      recurrenceStartsOn: recurrenceStartsOn == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceStartsOn),
      recurrenceEndsOn: recurrenceEndsOn == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceEndsOn),
      archived: Value(archived),
      updatedAtUtc: Value(updatedAtUtc),
    );
  }

  factory TemplateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TemplateRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      amountMinor: serializer.fromJson<int?>(json['amountMinor']),
      amountCurrency: serializer.fromJson<String?>(json['amountCurrency']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      note: serializer.fromJson<String?>(json['note']),
      recurrenceDay: serializer.fromJson<int?>(json['recurrenceDay']),
      recurrenceStartsOn: serializer.fromJson<String?>(
        json['recurrenceStartsOn'],
      ),
      recurrenceEndsOn: serializer.fromJson<String?>(json['recurrenceEndsOn']),
      archived: serializer.fromJson<bool>(json['archived']),
      updatedAtUtc: serializer.fromJson<int>(json['updatedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'accountId': serializer.toJson<String?>(accountId),
      'amountMinor': serializer.toJson<int?>(amountMinor),
      'amountCurrency': serializer.toJson<String?>(amountCurrency),
      'categoryId': serializer.toJson<String?>(categoryId),
      'note': serializer.toJson<String?>(note),
      'recurrenceDay': serializer.toJson<int?>(recurrenceDay),
      'recurrenceStartsOn': serializer.toJson<String?>(recurrenceStartsOn),
      'recurrenceEndsOn': serializer.toJson<String?>(recurrenceEndsOn),
      'archived': serializer.toJson<bool>(archived),
      'updatedAtUtc': serializer.toJson<int>(updatedAtUtc),
    };
  }

  TemplateRow copyWith({
    String? id,
    String? name,
    String? type,
    Value<String?> accountId = const Value.absent(),
    Value<int?> amountMinor = const Value.absent(),
    Value<String?> amountCurrency = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<int?> recurrenceDay = const Value.absent(),
    Value<String?> recurrenceStartsOn = const Value.absent(),
    Value<String?> recurrenceEndsOn = const Value.absent(),
    bool? archived,
    int? updatedAtUtc,
  }) => TemplateRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    accountId: accountId.present ? accountId.value : this.accountId,
    amountMinor: amountMinor.present ? amountMinor.value : this.amountMinor,
    amountCurrency: amountCurrency.present
        ? amountCurrency.value
        : this.amountCurrency,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    note: note.present ? note.value : this.note,
    recurrenceDay: recurrenceDay.present
        ? recurrenceDay.value
        : this.recurrenceDay,
    recurrenceStartsOn: recurrenceStartsOn.present
        ? recurrenceStartsOn.value
        : this.recurrenceStartsOn,
    recurrenceEndsOn: recurrenceEndsOn.present
        ? recurrenceEndsOn.value
        : this.recurrenceEndsOn,
    archived: archived ?? this.archived,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
  );
  TemplateRow copyWithCompanion(TemplatesCompanion data) {
    return TemplateRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      amountCurrency: data.amountCurrency.present
          ? data.amountCurrency.value
          : this.amountCurrency,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      note: data.note.present ? data.note.value : this.note,
      recurrenceDay: data.recurrenceDay.present
          ? data.recurrenceDay.value
          : this.recurrenceDay,
      recurrenceStartsOn: data.recurrenceStartsOn.present
          ? data.recurrenceStartsOn.value
          : this.recurrenceStartsOn,
      recurrenceEndsOn: data.recurrenceEndsOn.present
          ? data.recurrenceEndsOn.value
          : this.recurrenceEndsOn,
      archived: data.archived.present ? data.archived.value : this.archived,
      updatedAtUtc: data.updatedAtUtc.present
          ? data.updatedAtUtc.value
          : this.updatedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TemplateRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('accountId: $accountId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('amountCurrency: $amountCurrency, ')
          ..write('categoryId: $categoryId, ')
          ..write('note: $note, ')
          ..write('recurrenceDay: $recurrenceDay, ')
          ..write('recurrenceStartsOn: $recurrenceStartsOn, ')
          ..write('recurrenceEndsOn: $recurrenceEndsOn, ')
          ..write('archived: $archived, ')
          ..write('updatedAtUtc: $updatedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    accountId,
    amountMinor,
    amountCurrency,
    categoryId,
    note,
    recurrenceDay,
    recurrenceStartsOn,
    recurrenceEndsOn,
    archived,
    updatedAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TemplateRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.accountId == this.accountId &&
          other.amountMinor == this.amountMinor &&
          other.amountCurrency == this.amountCurrency &&
          other.categoryId == this.categoryId &&
          other.note == this.note &&
          other.recurrenceDay == this.recurrenceDay &&
          other.recurrenceStartsOn == this.recurrenceStartsOn &&
          other.recurrenceEndsOn == this.recurrenceEndsOn &&
          other.archived == this.archived &&
          other.updatedAtUtc == this.updatedAtUtc);
}

class TemplatesCompanion extends UpdateCompanion<TemplateRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> type;
  final Value<String?> accountId;
  final Value<int?> amountMinor;
  final Value<String?> amountCurrency;
  final Value<String?> categoryId;
  final Value<String?> note;
  final Value<int?> recurrenceDay;
  final Value<String?> recurrenceStartsOn;
  final Value<String?> recurrenceEndsOn;
  final Value<bool> archived;
  final Value<int> updatedAtUtc;
  final Value<int> rowid;
  const TemplatesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.amountCurrency = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.note = const Value.absent(),
    this.recurrenceDay = const Value.absent(),
    this.recurrenceStartsOn = const Value.absent(),
    this.recurrenceEndsOn = const Value.absent(),
    this.archived = const Value.absent(),
    this.updatedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TemplatesCompanion.insert({
    required String id,
    required String name,
    required String type,
    this.accountId = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.amountCurrency = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.note = const Value.absent(),
    this.recurrenceDay = const Value.absent(),
    this.recurrenceStartsOn = const Value.absent(),
    this.recurrenceEndsOn = const Value.absent(),
    required bool archived,
    required int updatedAtUtc,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       type = Value(type),
       archived = Value(archived),
       updatedAtUtc = Value(updatedAtUtc);
  static Insertable<TemplateRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? accountId,
    Expression<int>? amountMinor,
    Expression<String>? amountCurrency,
    Expression<String>? categoryId,
    Expression<String>? note,
    Expression<int>? recurrenceDay,
    Expression<String>? recurrenceStartsOn,
    Expression<String>? recurrenceEndsOn,
    Expression<bool>? archived,
    Expression<int>? updatedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (accountId != null) 'account_id': accountId,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (amountCurrency != null) 'amount_currency': amountCurrency,
      if (categoryId != null) 'category_id': categoryId,
      if (note != null) 'note': note,
      if (recurrenceDay != null) 'recurrence_day': recurrenceDay,
      if (recurrenceStartsOn != null)
        'recurrence_starts_on': recurrenceStartsOn,
      if (recurrenceEndsOn != null) 'recurrence_ends_on': recurrenceEndsOn,
      if (archived != null) 'archived': archived,
      if (updatedAtUtc != null) 'updated_at_utc': updatedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TemplatesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? type,
    Value<String?>? accountId,
    Value<int?>? amountMinor,
    Value<String?>? amountCurrency,
    Value<String?>? categoryId,
    Value<String?>? note,
    Value<int?>? recurrenceDay,
    Value<String?>? recurrenceStartsOn,
    Value<String?>? recurrenceEndsOn,
    Value<bool>? archived,
    Value<int>? updatedAtUtc,
    Value<int>? rowid,
  }) {
    return TemplatesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      accountId: accountId ?? this.accountId,
      amountMinor: amountMinor ?? this.amountMinor,
      amountCurrency: amountCurrency ?? this.amountCurrency,
      categoryId: categoryId ?? this.categoryId,
      note: note ?? this.note,
      recurrenceDay: recurrenceDay ?? this.recurrenceDay,
      recurrenceStartsOn: recurrenceStartsOn ?? this.recurrenceStartsOn,
      recurrenceEndsOn: recurrenceEndsOn ?? this.recurrenceEndsOn,
      archived: archived ?? this.archived,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (amountCurrency.present) {
      map['amount_currency'] = Variable<String>(amountCurrency.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (recurrenceDay.present) {
      map['recurrence_day'] = Variable<int>(recurrenceDay.value);
    }
    if (recurrenceStartsOn.present) {
      map['recurrence_starts_on'] = Variable<String>(recurrenceStartsOn.value);
    }
    if (recurrenceEndsOn.present) {
      map['recurrence_ends_on'] = Variable<String>(recurrenceEndsOn.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (updatedAtUtc.present) {
      map['updated_at_utc'] = Variable<int>(updatedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TemplatesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('accountId: $accountId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('amountCurrency: $amountCurrency, ')
          ..write('categoryId: $categoryId, ')
          ..write('note: $note, ')
          ..write('recurrenceDay: $recurrenceDay, ')
          ..write('recurrenceStartsOn: $recurrenceStartsOn, ')
          ..write('recurrenceEndsOn: $recurrenceEndsOn, ')
          ..write('archived: $archived, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DraftsTable extends Drafts with TableInfo<$DraftsTable, DraftRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandIdMeta = const VerificationMeta(
    'commandId',
  );
  @override
  late final GeneratedColumn<String> commandId = GeneratedColumn<String>(
    'command_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatVersionMeta = const VerificationMeta(
    'formatVersion',
  );
  @override
  late final GeneratedColumn<int> formatVersion = GeneratedColumn<int>(
    'format_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _missingFieldsMeta = const VerificationMeta(
    'missingFields',
  );
  @override
  late final GeneratedColumn<String> missingFields = GeneratedColumn<String>(
    'missing_fields',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reviewCodesMeta = const VerificationMeta(
    'reviewCodes',
  );
  @override
  late final GeneratedColumn<String> reviewCodes = GeneratedColumn<String>(
    'review_codes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  @override
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<int> createdAtUtc = GeneratedColumn<int>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtUtcMeta = const VerificationMeta(
    'updatedAtUtc',
  );
  @override
  late final GeneratedColumn<int> updatedAtUtc = GeneratedColumn<int>(
    'updated_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    commandId,
    kind,
    formatVersion,
    body,
    missingFields,
    reviewCodes,
    templateId,
    occurrenceId,
    createdAtUtc,
    updatedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('command_id')) {
      context.handle(
        _commandIdMeta,
        commandId.isAcceptableOrUnknown(data['command_id']!, _commandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('format_version')) {
      context.handle(
        _formatVersionMeta,
        formatVersion.isAcceptableOrUnknown(
          data['format_version']!,
          _formatVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_formatVersionMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('missing_fields')) {
      context.handle(
        _missingFieldsMeta,
        missingFields.isAcceptableOrUnknown(
          data['missing_fields']!,
          _missingFieldsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_missingFieldsMeta);
    }
    if (data.containsKey('review_codes')) {
      context.handle(
        _reviewCodesMeta,
        reviewCodes.isAcceptableOrUnknown(
          data['review_codes']!,
          _reviewCodesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reviewCodesMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    if (data.containsKey('updated_at_utc')) {
      context.handle(
        _updatedAtUtcMeta,
        updatedAtUtc.isAcceptableOrUnknown(
          data['updated_at_utc']!,
          _updatedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DraftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      commandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      formatVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}format_version'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      missingFields: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}missing_fields'],
      )!,
      reviewCodes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review_codes'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      ),
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      ),
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_utc'],
      )!,
      updatedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_utc'],
      )!,
    );
  }

  @override
  $DraftsTable createAlias(String alias) {
    return $DraftsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class DraftRow extends DataClass implements Insertable<DraftRow> {
  final String id;
  final String commandId;
  final String kind;
  final int formatVersion;
  final String body;
  final String missingFields;
  final String reviewCodes;
  final String? templateId;
  final String? occurrenceId;
  final int createdAtUtc;
  final int updatedAtUtc;
  const DraftRow({
    required this.id,
    required this.commandId,
    required this.kind,
    required this.formatVersion,
    required this.body,
    required this.missingFields,
    required this.reviewCodes,
    this.templateId,
    this.occurrenceId,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['command_id'] = Variable<String>(commandId);
    map['kind'] = Variable<String>(kind);
    map['format_version'] = Variable<int>(formatVersion);
    map['body'] = Variable<String>(body);
    map['missing_fields'] = Variable<String>(missingFields);
    map['review_codes'] = Variable<String>(reviewCodes);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    if (!nullToAbsent || occurrenceId != null) {
      map['occurrence_id'] = Variable<String>(occurrenceId);
    }
    map['created_at_utc'] = Variable<int>(createdAtUtc);
    map['updated_at_utc'] = Variable<int>(updatedAtUtc);
    return map;
  }

  DraftsCompanion toCompanion(bool nullToAbsent) {
    return DraftsCompanion(
      id: Value(id),
      commandId: Value(commandId),
      kind: Value(kind),
      formatVersion: Value(formatVersion),
      body: Value(body),
      missingFields: Value(missingFields),
      reviewCodes: Value(reviewCodes),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      occurrenceId: occurrenceId == null && nullToAbsent
          ? const Value.absent()
          : Value(occurrenceId),
      createdAtUtc: Value(createdAtUtc),
      updatedAtUtc: Value(updatedAtUtc),
    );
  }

  factory DraftRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftRow(
      id: serializer.fromJson<String>(json['id']),
      commandId: serializer.fromJson<String>(json['commandId']),
      kind: serializer.fromJson<String>(json['kind']),
      formatVersion: serializer.fromJson<int>(json['formatVersion']),
      body: serializer.fromJson<String>(json['body']),
      missingFields: serializer.fromJson<String>(json['missingFields']),
      reviewCodes: serializer.fromJson<String>(json['reviewCodes']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      occurrenceId: serializer.fromJson<String?>(json['occurrenceId']),
      createdAtUtc: serializer.fromJson<int>(json['createdAtUtc']),
      updatedAtUtc: serializer.fromJson<int>(json['updatedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'commandId': serializer.toJson<String>(commandId),
      'kind': serializer.toJson<String>(kind),
      'formatVersion': serializer.toJson<int>(formatVersion),
      'body': serializer.toJson<String>(body),
      'missingFields': serializer.toJson<String>(missingFields),
      'reviewCodes': serializer.toJson<String>(reviewCodes),
      'templateId': serializer.toJson<String?>(templateId),
      'occurrenceId': serializer.toJson<String?>(occurrenceId),
      'createdAtUtc': serializer.toJson<int>(createdAtUtc),
      'updatedAtUtc': serializer.toJson<int>(updatedAtUtc),
    };
  }

  DraftRow copyWith({
    String? id,
    String? commandId,
    String? kind,
    int? formatVersion,
    String? body,
    String? missingFields,
    String? reviewCodes,
    Value<String?> templateId = const Value.absent(),
    Value<String?> occurrenceId = const Value.absent(),
    int? createdAtUtc,
    int? updatedAtUtc,
  }) => DraftRow(
    id: id ?? this.id,
    commandId: commandId ?? this.commandId,
    kind: kind ?? this.kind,
    formatVersion: formatVersion ?? this.formatVersion,
    body: body ?? this.body,
    missingFields: missingFields ?? this.missingFields,
    reviewCodes: reviewCodes ?? this.reviewCodes,
    templateId: templateId.present ? templateId.value : this.templateId,
    occurrenceId: occurrenceId.present ? occurrenceId.value : this.occurrenceId,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
  );
  DraftRow copyWithCompanion(DraftsCompanion data) {
    return DraftRow(
      id: data.id.present ? data.id.value : this.id,
      commandId: data.commandId.present ? data.commandId.value : this.commandId,
      kind: data.kind.present ? data.kind.value : this.kind,
      formatVersion: data.formatVersion.present
          ? data.formatVersion.value
          : this.formatVersion,
      body: data.body.present ? data.body.value : this.body,
      missingFields: data.missingFields.present
          ? data.missingFields.value
          : this.missingFields,
      reviewCodes: data.reviewCodes.present
          ? data.reviewCodes.value
          : this.reviewCodes,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
      updatedAtUtc: data.updatedAtUtc.present
          ? data.updatedAtUtc.value
          : this.updatedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftRow(')
          ..write('id: $id, ')
          ..write('commandId: $commandId, ')
          ..write('kind: $kind, ')
          ..write('formatVersion: $formatVersion, ')
          ..write('body: $body, ')
          ..write('missingFields: $missingFields, ')
          ..write('reviewCodes: $reviewCodes, ')
          ..write('templateId: $templateId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('updatedAtUtc: $updatedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    commandId,
    kind,
    formatVersion,
    body,
    missingFields,
    reviewCodes,
    templateId,
    occurrenceId,
    createdAtUtc,
    updatedAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftRow &&
          other.id == this.id &&
          other.commandId == this.commandId &&
          other.kind == this.kind &&
          other.formatVersion == this.formatVersion &&
          other.body == this.body &&
          other.missingFields == this.missingFields &&
          other.reviewCodes == this.reviewCodes &&
          other.templateId == this.templateId &&
          other.occurrenceId == this.occurrenceId &&
          other.createdAtUtc == this.createdAtUtc &&
          other.updatedAtUtc == this.updatedAtUtc);
}

class DraftsCompanion extends UpdateCompanion<DraftRow> {
  final Value<String> id;
  final Value<String> commandId;
  final Value<String> kind;
  final Value<int> formatVersion;
  final Value<String> body;
  final Value<String> missingFields;
  final Value<String> reviewCodes;
  final Value<String?> templateId;
  final Value<String?> occurrenceId;
  final Value<int> createdAtUtc;
  final Value<int> updatedAtUtc;
  final Value<int> rowid;
  const DraftsCompanion({
    this.id = const Value.absent(),
    this.commandId = const Value.absent(),
    this.kind = const Value.absent(),
    this.formatVersion = const Value.absent(),
    this.body = const Value.absent(),
    this.missingFields = const Value.absent(),
    this.reviewCodes = const Value.absent(),
    this.templateId = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
    this.updatedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DraftsCompanion.insert({
    required String id,
    required String commandId,
    required String kind,
    required int formatVersion,
    required String body,
    required String missingFields,
    required String reviewCodes,
    this.templateId = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    required int createdAtUtc,
    required int updatedAtUtc,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       commandId = Value(commandId),
       kind = Value(kind),
       formatVersion = Value(formatVersion),
       body = Value(body),
       missingFields = Value(missingFields),
       reviewCodes = Value(reviewCodes),
       createdAtUtc = Value(createdAtUtc),
       updatedAtUtc = Value(updatedAtUtc);
  static Insertable<DraftRow> custom({
    Expression<String>? id,
    Expression<String>? commandId,
    Expression<String>? kind,
    Expression<int>? formatVersion,
    Expression<String>? body,
    Expression<String>? missingFields,
    Expression<String>? reviewCodes,
    Expression<String>? templateId,
    Expression<String>? occurrenceId,
    Expression<int>? createdAtUtc,
    Expression<int>? updatedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (commandId != null) 'command_id': commandId,
      if (kind != null) 'kind': kind,
      if (formatVersion != null) 'format_version': formatVersion,
      if (body != null) 'body': body,
      if (missingFields != null) 'missing_fields': missingFields,
      if (reviewCodes != null) 'review_codes': reviewCodes,
      if (templateId != null) 'template_id': templateId,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
      if (updatedAtUtc != null) 'updated_at_utc': updatedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DraftsCompanion copyWith({
    Value<String>? id,
    Value<String>? commandId,
    Value<String>? kind,
    Value<int>? formatVersion,
    Value<String>? body,
    Value<String>? missingFields,
    Value<String>? reviewCodes,
    Value<String?>? templateId,
    Value<String?>? occurrenceId,
    Value<int>? createdAtUtc,
    Value<int>? updatedAtUtc,
    Value<int>? rowid,
  }) {
    return DraftsCompanion(
      id: id ?? this.id,
      commandId: commandId ?? this.commandId,
      kind: kind ?? this.kind,
      formatVersion: formatVersion ?? this.formatVersion,
      body: body ?? this.body,
      missingFields: missingFields ?? this.missingFields,
      reviewCodes: reviewCodes ?? this.reviewCodes,
      templateId: templateId ?? this.templateId,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (commandId.present) {
      map['command_id'] = Variable<String>(commandId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (formatVersion.present) {
      map['format_version'] = Variable<int>(formatVersion.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (missingFields.present) {
      map['missing_fields'] = Variable<String>(missingFields.value);
    }
    if (reviewCodes.present) {
      map['review_codes'] = Variable<String>(reviewCodes.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<int>(createdAtUtc.value);
    }
    if (updatedAtUtc.present) {
      map['updated_at_utc'] = Variable<int>(updatedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftsCompanion(')
          ..write('id: $id, ')
          ..write('commandId: $commandId, ')
          ..write('kind: $kind, ')
          ..write('formatVersion: $formatVersion, ')
          ..write('body: $body, ')
          ..write('missingFields: $missingFields, ')
          ..write('reviewCodes: $reviewCodes, ')
          ..write('templateId: $templateId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TemplateOccurrencesTable extends TemplateOccurrences
    with TableInfo<$TemplateOccurrencesTable, TemplateOccurrenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TemplateOccurrencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  @override
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _handledAtUtcMeta = const VerificationMeta(
    'handledAtUtc',
  );
  @override
  late final GeneratedColumn<int> handledAtUtc = GeneratedColumn<int>(
    'handled_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    occurrenceId,
    templateId,
    state,
    handledAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'template_occurrences';
  @override
  VerificationContext validateIntegrity(
    Insertable<TemplateOccurrenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIdMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('handled_at_utc')) {
      context.handle(
        _handledAtUtcMeta,
        handledAtUtc.isAcceptableOrUnknown(
          data['handled_at_utc']!,
          _handledAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_handledAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {occurrenceId};
  @override
  TemplateOccurrenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TemplateOccurrenceRow(
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      handledAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}handled_at_utc'],
      )!,
    );
  }

  @override
  $TemplateOccurrencesTable createAlias(String alias) {
    return $TemplateOccurrencesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class TemplateOccurrenceRow extends DataClass
    implements Insertable<TemplateOccurrenceRow> {
  final String occurrenceId;
  final String templateId;
  final String state;
  final int handledAtUtc;
  const TemplateOccurrenceRow({
    required this.occurrenceId,
    required this.templateId,
    required this.state,
    required this.handledAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['occurrence_id'] = Variable<String>(occurrenceId);
    map['template_id'] = Variable<String>(templateId);
    map['state'] = Variable<String>(state);
    map['handled_at_utc'] = Variable<int>(handledAtUtc);
    return map;
  }

  TemplateOccurrencesCompanion toCompanion(bool nullToAbsent) {
    return TemplateOccurrencesCompanion(
      occurrenceId: Value(occurrenceId),
      templateId: Value(templateId),
      state: Value(state),
      handledAtUtc: Value(handledAtUtc),
    );
  }

  factory TemplateOccurrenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TemplateOccurrenceRow(
      occurrenceId: serializer.fromJson<String>(json['occurrenceId']),
      templateId: serializer.fromJson<String>(json['templateId']),
      state: serializer.fromJson<String>(json['state']),
      handledAtUtc: serializer.fromJson<int>(json['handledAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'occurrenceId': serializer.toJson<String>(occurrenceId),
      'templateId': serializer.toJson<String>(templateId),
      'state': serializer.toJson<String>(state),
      'handledAtUtc': serializer.toJson<int>(handledAtUtc),
    };
  }

  TemplateOccurrenceRow copyWith({
    String? occurrenceId,
    String? templateId,
    String? state,
    int? handledAtUtc,
  }) => TemplateOccurrenceRow(
    occurrenceId: occurrenceId ?? this.occurrenceId,
    templateId: templateId ?? this.templateId,
    state: state ?? this.state,
    handledAtUtc: handledAtUtc ?? this.handledAtUtc,
  );
  TemplateOccurrenceRow copyWithCompanion(TemplateOccurrencesCompanion data) {
    return TemplateOccurrenceRow(
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      state: data.state.present ? data.state.value : this.state,
      handledAtUtc: data.handledAtUtc.present
          ? data.handledAtUtc.value
          : this.handledAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TemplateOccurrenceRow(')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('templateId: $templateId, ')
          ..write('state: $state, ')
          ..write('handledAtUtc: $handledAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(occurrenceId, templateId, state, handledAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TemplateOccurrenceRow &&
          other.occurrenceId == this.occurrenceId &&
          other.templateId == this.templateId &&
          other.state == this.state &&
          other.handledAtUtc == this.handledAtUtc);
}

class TemplateOccurrencesCompanion
    extends UpdateCompanion<TemplateOccurrenceRow> {
  final Value<String> occurrenceId;
  final Value<String> templateId;
  final Value<String> state;
  final Value<int> handledAtUtc;
  final Value<int> rowid;
  const TemplateOccurrencesCompanion({
    this.occurrenceId = const Value.absent(),
    this.templateId = const Value.absent(),
    this.state = const Value.absent(),
    this.handledAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TemplateOccurrencesCompanion.insert({
    required String occurrenceId,
    required String templateId,
    required String state,
    required int handledAtUtc,
    this.rowid = const Value.absent(),
  }) : occurrenceId = Value(occurrenceId),
       templateId = Value(templateId),
       state = Value(state),
       handledAtUtc = Value(handledAtUtc);
  static Insertable<TemplateOccurrenceRow> custom({
    Expression<String>? occurrenceId,
    Expression<String>? templateId,
    Expression<String>? state,
    Expression<int>? handledAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (templateId != null) 'template_id': templateId,
      if (state != null) 'state': state,
      if (handledAtUtc != null) 'handled_at_utc': handledAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TemplateOccurrencesCompanion copyWith({
    Value<String>? occurrenceId,
    Value<String>? templateId,
    Value<String>? state,
    Value<int>? handledAtUtc,
    Value<int>? rowid,
  }) {
    return TemplateOccurrencesCompanion(
      occurrenceId: occurrenceId ?? this.occurrenceId,
      templateId: templateId ?? this.templateId,
      state: state ?? this.state,
      handledAtUtc: handledAtUtc ?? this.handledAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (handledAtUtc.present) {
      map['handled_at_utc'] = Variable<int>(handledAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TemplateOccurrencesCompanion(')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('templateId: $templateId, ')
          ..write('state: $state, ')
          ..write('handledAtUtc: $handledAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReceiptOperationsTable extends ReceiptOperations
    with TableInfo<$ReceiptOperationsTable, ReceiptOperationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReceiptOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _commandIdMeta = const VerificationMeta(
    'commandId',
  );
  @override
  late final GeneratedColumn<String> commandId = GeneratedColumn<String>(
    'command_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [commandId, position, operationId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'receipt_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReceiptOperationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('command_id')) {
      context.handle(
        _commandIdMeta,
        commandId.isAcceptableOrUnknown(data['command_id']!, _commandIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {commandId, position};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {commandId, operationId},
  ];
  @override
  ReceiptOperationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReceiptOperationRow(
      commandId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
    );
  }

  @override
  $ReceiptOperationsTable createAlias(String alias) {
    return $ReceiptOperationsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class ReceiptOperationRow extends DataClass
    implements Insertable<ReceiptOperationRow> {
  final String commandId;
  final int position;
  final String operationId;
  const ReceiptOperationRow({
    required this.commandId,
    required this.position,
    required this.operationId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['command_id'] = Variable<String>(commandId);
    map['position'] = Variable<int>(position);
    map['operation_id'] = Variable<String>(operationId);
    return map;
  }

  ReceiptOperationsCompanion toCompanion(bool nullToAbsent) {
    return ReceiptOperationsCompanion(
      commandId: Value(commandId),
      position: Value(position),
      operationId: Value(operationId),
    );
  }

  factory ReceiptOperationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReceiptOperationRow(
      commandId: serializer.fromJson<String>(json['commandId']),
      position: serializer.fromJson<int>(json['position']),
      operationId: serializer.fromJson<String>(json['operationId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'commandId': serializer.toJson<String>(commandId),
      'position': serializer.toJson<int>(position),
      'operationId': serializer.toJson<String>(operationId),
    };
  }

  ReceiptOperationRow copyWith({
    String? commandId,
    int? position,
    String? operationId,
  }) => ReceiptOperationRow(
    commandId: commandId ?? this.commandId,
    position: position ?? this.position,
    operationId: operationId ?? this.operationId,
  );
  ReceiptOperationRow copyWithCompanion(ReceiptOperationsCompanion data) {
    return ReceiptOperationRow(
      commandId: data.commandId.present ? data.commandId.value : this.commandId,
      position: data.position.present ? data.position.value : this.position,
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReceiptOperationRow(')
          ..write('commandId: $commandId, ')
          ..write('position: $position, ')
          ..write('operationId: $operationId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(commandId, position, operationId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReceiptOperationRow &&
          other.commandId == this.commandId &&
          other.position == this.position &&
          other.operationId == this.operationId);
}

class ReceiptOperationsCompanion extends UpdateCompanion<ReceiptOperationRow> {
  final Value<String> commandId;
  final Value<int> position;
  final Value<String> operationId;
  final Value<int> rowid;
  const ReceiptOperationsCompanion({
    this.commandId = const Value.absent(),
    this.position = const Value.absent(),
    this.operationId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReceiptOperationsCompanion.insert({
    required String commandId,
    required int position,
    required String operationId,
    this.rowid = const Value.absent(),
  }) : commandId = Value(commandId),
       position = Value(position),
       operationId = Value(operationId);
  static Insertable<ReceiptOperationRow> custom({
    Expression<String>? commandId,
    Expression<int>? position,
    Expression<String>? operationId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (commandId != null) 'command_id': commandId,
      if (position != null) 'position': position,
      if (operationId != null) 'operation_id': operationId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReceiptOperationsCompanion copyWith({
    Value<String>? commandId,
    Value<int>? position,
    Value<String>? operationId,
    Value<int>? rowid,
  }) {
    return ReceiptOperationsCompanion(
      commandId: commandId ?? this.commandId,
      position: position ?? this.position,
      operationId: operationId ?? this.operationId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (commandId.present) {
      map['command_id'] = Variable<String>(commandId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReceiptOperationsCompanion(')
          ..write('commandId: $commandId, ')
          ..write('position: $position, ')
          ..write('operationId: $operationId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BalanceProjectionTable extends BalanceProjection
    with TableInfo<$BalanceProjectionTable, BalanceProjectionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BalanceProjectionTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _asOfMeta = const VerificationMeta('asOf');
  @override
  late final GeneratedColumn<String> asOf = GeneratedColumn<String>(
    'as_of',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inputRevisionMeta = const VerificationMeta(
    'inputRevision',
  );
  @override
  late final GeneratedColumn<int> inputRevision = GeneratedColumn<int>(
    'input_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _staleMeta = const VerificationMeta('stale');
  @override
  late final GeneratedColumn<bool> stale = GeneratedColumn<bool>(
    'stale',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("stale" IN (0, 1))',
    ),
  );
  static const VerificationMeta _knownMeta = const VerificationMeta('known');
  @override
  late final GeneratedColumn<bool> known = GeneratedColumn<bool>(
    'known',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("known" IN (0, 1))',
    ),
  );
  static const VerificationMeta _balanceMinorMeta = const VerificationMeta(
    'balanceMinor',
  );
  @override
  late final GeneratedColumn<int> balanceMinor = GeneratedColumn<int>(
    'balance_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _balanceCurrencyMeta = const VerificationMeta(
    'balanceCurrency',
  );
  @override
  late final GeneratedColumn<String> balanceCurrency = GeneratedColumn<String>(
    'balance_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unknownReasonMeta = const VerificationMeta(
    'unknownReason',
  );
  @override
  late final GeneratedColumn<String> unknownReason = GeneratedColumn<String>(
    'unknown_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    asOf,
    inputRevision,
    stale,
    known,
    balanceMinor,
    balanceCurrency,
    unknownReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'balance_projection';
  @override
  VerificationContext validateIntegrity(
    Insertable<BalanceProjectionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('as_of')) {
      context.handle(
        _asOfMeta,
        asOf.isAcceptableOrUnknown(data['as_of']!, _asOfMeta),
      );
    } else if (isInserting) {
      context.missing(_asOfMeta);
    }
    if (data.containsKey('input_revision')) {
      context.handle(
        _inputRevisionMeta,
        inputRevision.isAcceptableOrUnknown(
          data['input_revision']!,
          _inputRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_inputRevisionMeta);
    }
    if (data.containsKey('stale')) {
      context.handle(
        _staleMeta,
        stale.isAcceptableOrUnknown(data['stale']!, _staleMeta),
      );
    } else if (isInserting) {
      context.missing(_staleMeta);
    }
    if (data.containsKey('known')) {
      context.handle(
        _knownMeta,
        known.isAcceptableOrUnknown(data['known']!, _knownMeta),
      );
    } else if (isInserting) {
      context.missing(_knownMeta);
    }
    if (data.containsKey('balance_minor')) {
      context.handle(
        _balanceMinorMeta,
        balanceMinor.isAcceptableOrUnknown(
          data['balance_minor']!,
          _balanceMinorMeta,
        ),
      );
    }
    if (data.containsKey('balance_currency')) {
      context.handle(
        _balanceCurrencyMeta,
        balanceCurrency.isAcceptableOrUnknown(
          data['balance_currency']!,
          _balanceCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('unknown_reason')) {
      context.handle(
        _unknownReasonMeta,
        unknownReason.isAcceptableOrUnknown(
          data['unknown_reason']!,
          _unknownReasonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, asOf};
  @override
  BalanceProjectionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BalanceProjectionRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      asOf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}as_of'],
      )!,
      inputRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}input_revision'],
      )!,
      stale: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}stale'],
      )!,
      known: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}known'],
      )!,
      balanceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_minor'],
      ),
      balanceCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}balance_currency'],
      ),
      unknownReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unknown_reason'],
      ),
    );
  }

  @override
  $BalanceProjectionTable createAlias(String alias) {
    return $BalanceProjectionTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class BalanceProjectionRow extends DataClass
    implements Insertable<BalanceProjectionRow> {
  final String accountId;
  final String asOf;
  final int inputRevision;
  final bool stale;
  final bool known;
  final int? balanceMinor;
  final String? balanceCurrency;
  final String? unknownReason;
  const BalanceProjectionRow({
    required this.accountId,
    required this.asOf,
    required this.inputRevision,
    required this.stale,
    required this.known,
    this.balanceMinor,
    this.balanceCurrency,
    this.unknownReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['as_of'] = Variable<String>(asOf);
    map['input_revision'] = Variable<int>(inputRevision);
    map['stale'] = Variable<bool>(stale);
    map['known'] = Variable<bool>(known);
    if (!nullToAbsent || balanceMinor != null) {
      map['balance_minor'] = Variable<int>(balanceMinor);
    }
    if (!nullToAbsent || balanceCurrency != null) {
      map['balance_currency'] = Variable<String>(balanceCurrency);
    }
    if (!nullToAbsent || unknownReason != null) {
      map['unknown_reason'] = Variable<String>(unknownReason);
    }
    return map;
  }

  BalanceProjectionCompanion toCompanion(bool nullToAbsent) {
    return BalanceProjectionCompanion(
      accountId: Value(accountId),
      asOf: Value(asOf),
      inputRevision: Value(inputRevision),
      stale: Value(stale),
      known: Value(known),
      balanceMinor: balanceMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(balanceMinor),
      balanceCurrency: balanceCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(balanceCurrency),
      unknownReason: unknownReason == null && nullToAbsent
          ? const Value.absent()
          : Value(unknownReason),
    );
  }

  factory BalanceProjectionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BalanceProjectionRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      asOf: serializer.fromJson<String>(json['asOf']),
      inputRevision: serializer.fromJson<int>(json['inputRevision']),
      stale: serializer.fromJson<bool>(json['stale']),
      known: serializer.fromJson<bool>(json['known']),
      balanceMinor: serializer.fromJson<int?>(json['balanceMinor']),
      balanceCurrency: serializer.fromJson<String?>(json['balanceCurrency']),
      unknownReason: serializer.fromJson<String?>(json['unknownReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'asOf': serializer.toJson<String>(asOf),
      'inputRevision': serializer.toJson<int>(inputRevision),
      'stale': serializer.toJson<bool>(stale),
      'known': serializer.toJson<bool>(known),
      'balanceMinor': serializer.toJson<int?>(balanceMinor),
      'balanceCurrency': serializer.toJson<String?>(balanceCurrency),
      'unknownReason': serializer.toJson<String?>(unknownReason),
    };
  }

  BalanceProjectionRow copyWith({
    String? accountId,
    String? asOf,
    int? inputRevision,
    bool? stale,
    bool? known,
    Value<int?> balanceMinor = const Value.absent(),
    Value<String?> balanceCurrency = const Value.absent(),
    Value<String?> unknownReason = const Value.absent(),
  }) => BalanceProjectionRow(
    accountId: accountId ?? this.accountId,
    asOf: asOf ?? this.asOf,
    inputRevision: inputRevision ?? this.inputRevision,
    stale: stale ?? this.stale,
    known: known ?? this.known,
    balanceMinor: balanceMinor.present ? balanceMinor.value : this.balanceMinor,
    balanceCurrency: balanceCurrency.present
        ? balanceCurrency.value
        : this.balanceCurrency,
    unknownReason: unknownReason.present
        ? unknownReason.value
        : this.unknownReason,
  );
  BalanceProjectionRow copyWithCompanion(BalanceProjectionCompanion data) {
    return BalanceProjectionRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      asOf: data.asOf.present ? data.asOf.value : this.asOf,
      inputRevision: data.inputRevision.present
          ? data.inputRevision.value
          : this.inputRevision,
      stale: data.stale.present ? data.stale.value : this.stale,
      known: data.known.present ? data.known.value : this.known,
      balanceMinor: data.balanceMinor.present
          ? data.balanceMinor.value
          : this.balanceMinor,
      balanceCurrency: data.balanceCurrency.present
          ? data.balanceCurrency.value
          : this.balanceCurrency,
      unknownReason: data.unknownReason.present
          ? data.unknownReason.value
          : this.unknownReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BalanceProjectionRow(')
          ..write('accountId: $accountId, ')
          ..write('asOf: $asOf, ')
          ..write('inputRevision: $inputRevision, ')
          ..write('stale: $stale, ')
          ..write('known: $known, ')
          ..write('balanceMinor: $balanceMinor, ')
          ..write('balanceCurrency: $balanceCurrency, ')
          ..write('unknownReason: $unknownReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    asOf,
    inputRevision,
    stale,
    known,
    balanceMinor,
    balanceCurrency,
    unknownReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BalanceProjectionRow &&
          other.accountId == this.accountId &&
          other.asOf == this.asOf &&
          other.inputRevision == this.inputRevision &&
          other.stale == this.stale &&
          other.known == this.known &&
          other.balanceMinor == this.balanceMinor &&
          other.balanceCurrency == this.balanceCurrency &&
          other.unknownReason == this.unknownReason);
}

class BalanceProjectionCompanion extends UpdateCompanion<BalanceProjectionRow> {
  final Value<String> accountId;
  final Value<String> asOf;
  final Value<int> inputRevision;
  final Value<bool> stale;
  final Value<bool> known;
  final Value<int?> balanceMinor;
  final Value<String?> balanceCurrency;
  final Value<String?> unknownReason;
  final Value<int> rowid;
  const BalanceProjectionCompanion({
    this.accountId = const Value.absent(),
    this.asOf = const Value.absent(),
    this.inputRevision = const Value.absent(),
    this.stale = const Value.absent(),
    this.known = const Value.absent(),
    this.balanceMinor = const Value.absent(),
    this.balanceCurrency = const Value.absent(),
    this.unknownReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BalanceProjectionCompanion.insert({
    required String accountId,
    required String asOf,
    required int inputRevision,
    required bool stale,
    required bool known,
    this.balanceMinor = const Value.absent(),
    this.balanceCurrency = const Value.absent(),
    this.unknownReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       asOf = Value(asOf),
       inputRevision = Value(inputRevision),
       stale = Value(stale),
       known = Value(known);
  static Insertable<BalanceProjectionRow> custom({
    Expression<String>? accountId,
    Expression<String>? asOf,
    Expression<int>? inputRevision,
    Expression<bool>? stale,
    Expression<bool>? known,
    Expression<int>? balanceMinor,
    Expression<String>? balanceCurrency,
    Expression<String>? unknownReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (asOf != null) 'as_of': asOf,
      if (inputRevision != null) 'input_revision': inputRevision,
      if (stale != null) 'stale': stale,
      if (known != null) 'known': known,
      if (balanceMinor != null) 'balance_minor': balanceMinor,
      if (balanceCurrency != null) 'balance_currency': balanceCurrency,
      if (unknownReason != null) 'unknown_reason': unknownReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BalanceProjectionCompanion copyWith({
    Value<String>? accountId,
    Value<String>? asOf,
    Value<int>? inputRevision,
    Value<bool>? stale,
    Value<bool>? known,
    Value<int?>? balanceMinor,
    Value<String?>? balanceCurrency,
    Value<String?>? unknownReason,
    Value<int>? rowid,
  }) {
    return BalanceProjectionCompanion(
      accountId: accountId ?? this.accountId,
      asOf: asOf ?? this.asOf,
      inputRevision: inputRevision ?? this.inputRevision,
      stale: stale ?? this.stale,
      known: known ?? this.known,
      balanceMinor: balanceMinor ?? this.balanceMinor,
      balanceCurrency: balanceCurrency ?? this.balanceCurrency,
      unknownReason: unknownReason ?? this.unknownReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (asOf.present) {
      map['as_of'] = Variable<String>(asOf.value);
    }
    if (inputRevision.present) {
      map['input_revision'] = Variable<int>(inputRevision.value);
    }
    if (stale.present) {
      map['stale'] = Variable<bool>(stale.value);
    }
    if (known.present) {
      map['known'] = Variable<bool>(known.value);
    }
    if (balanceMinor.present) {
      map['balance_minor'] = Variable<int>(balanceMinor.value);
    }
    if (balanceCurrency.present) {
      map['balance_currency'] = Variable<String>(balanceCurrency.value);
    }
    if (unknownReason.present) {
      map['unknown_reason'] = Variable<String>(unknownReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BalanceProjectionCompanion(')
          ..write('accountId: $accountId, ')
          ..write('asOf: $asOf, ')
          ..write('inputRevision: $inputRevision, ')
          ..write('stale: $stale, ')
          ..write('known: $known, ')
          ..write('balanceMinor: $balanceMinor, ')
          ..write('balanceCurrency: $balanceCurrency, ')
          ..write('unknownReason: $unknownReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReviewItemsTable extends ReviewItems
    with TableInfo<$ReviewItemsTable, ReviewItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _asOfMeta = const VerificationMeta('asOf');
  @override
  late final GeneratedColumn<String> asOf = GeneratedColumn<String>(
    'as_of',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectsMeta = const VerificationMeta(
    'subjects',
  );
  @override
  late final GeneratedColumn<String> subjects = GeneratedColumn<String>(
    'subjects',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inputRevisionMeta = const VerificationMeta(
    'inputRevision',
  );
  @override
  late final GeneratedColumn<int> inputRevision = GeneratedColumn<int>(
    'input_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _staleMeta = const VerificationMeta('stale');
  @override
  late final GeneratedColumn<bool> stale = GeneratedColumn<bool>(
    'stale',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("stale" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    asOf,
    code,
    subjects,
    inputRevision,
    stale,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReviewItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('as_of')) {
      context.handle(
        _asOfMeta,
        asOf.isAcceptableOrUnknown(data['as_of']!, _asOfMeta),
      );
    } else if (isInserting) {
      context.missing(_asOfMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('subjects')) {
      context.handle(
        _subjectsMeta,
        subjects.isAcceptableOrUnknown(data['subjects']!, _subjectsMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectsMeta);
    }
    if (data.containsKey('input_revision')) {
      context.handle(
        _inputRevisionMeta,
        inputRevision.isAcceptableOrUnknown(
          data['input_revision']!,
          _inputRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_inputRevisionMeta);
    }
    if (data.containsKey('stale')) {
      context.handle(
        _staleMeta,
        stale.isAcceptableOrUnknown(data['stale']!, _staleMeta),
      );
    } else if (isInserting) {
      context.missing(_staleMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      asOf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}as_of'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      subjects: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subjects'],
      )!,
      inputRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}input_revision'],
      )!,
      stale: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}stale'],
      )!,
    );
  }

  @override
  $ReviewItemsTable createAlias(String alias) {
    return $ReviewItemsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class ReviewItemRow extends DataClass implements Insertable<ReviewItemRow> {
  final int id;
  final String asOf;
  final String code;
  final String subjects;
  final int inputRevision;
  final bool stale;
  const ReviewItemRow({
    required this.id,
    required this.asOf,
    required this.code,
    required this.subjects,
    required this.inputRevision,
    required this.stale,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['as_of'] = Variable<String>(asOf);
    map['code'] = Variable<String>(code);
    map['subjects'] = Variable<String>(subjects);
    map['input_revision'] = Variable<int>(inputRevision);
    map['stale'] = Variable<bool>(stale);
    return map;
  }

  ReviewItemsCompanion toCompanion(bool nullToAbsent) {
    return ReviewItemsCompanion(
      id: Value(id),
      asOf: Value(asOf),
      code: Value(code),
      subjects: Value(subjects),
      inputRevision: Value(inputRevision),
      stale: Value(stale),
    );
  }

  factory ReviewItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewItemRow(
      id: serializer.fromJson<int>(json['id']),
      asOf: serializer.fromJson<String>(json['asOf']),
      code: serializer.fromJson<String>(json['code']),
      subjects: serializer.fromJson<String>(json['subjects']),
      inputRevision: serializer.fromJson<int>(json['inputRevision']),
      stale: serializer.fromJson<bool>(json['stale']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'asOf': serializer.toJson<String>(asOf),
      'code': serializer.toJson<String>(code),
      'subjects': serializer.toJson<String>(subjects),
      'inputRevision': serializer.toJson<int>(inputRevision),
      'stale': serializer.toJson<bool>(stale),
    };
  }

  ReviewItemRow copyWith({
    int? id,
    String? asOf,
    String? code,
    String? subjects,
    int? inputRevision,
    bool? stale,
  }) => ReviewItemRow(
    id: id ?? this.id,
    asOf: asOf ?? this.asOf,
    code: code ?? this.code,
    subjects: subjects ?? this.subjects,
    inputRevision: inputRevision ?? this.inputRevision,
    stale: stale ?? this.stale,
  );
  ReviewItemRow copyWithCompanion(ReviewItemsCompanion data) {
    return ReviewItemRow(
      id: data.id.present ? data.id.value : this.id,
      asOf: data.asOf.present ? data.asOf.value : this.asOf,
      code: data.code.present ? data.code.value : this.code,
      subjects: data.subjects.present ? data.subjects.value : this.subjects,
      inputRevision: data.inputRevision.present
          ? data.inputRevision.value
          : this.inputRevision,
      stale: data.stale.present ? data.stale.value : this.stale,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewItemRow(')
          ..write('id: $id, ')
          ..write('asOf: $asOf, ')
          ..write('code: $code, ')
          ..write('subjects: $subjects, ')
          ..write('inputRevision: $inputRevision, ')
          ..write('stale: $stale')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, asOf, code, subjects, inputRevision, stale);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewItemRow &&
          other.id == this.id &&
          other.asOf == this.asOf &&
          other.code == this.code &&
          other.subjects == this.subjects &&
          other.inputRevision == this.inputRevision &&
          other.stale == this.stale);
}

class ReviewItemsCompanion extends UpdateCompanion<ReviewItemRow> {
  final Value<int> id;
  final Value<String> asOf;
  final Value<String> code;
  final Value<String> subjects;
  final Value<int> inputRevision;
  final Value<bool> stale;
  const ReviewItemsCompanion({
    this.id = const Value.absent(),
    this.asOf = const Value.absent(),
    this.code = const Value.absent(),
    this.subjects = const Value.absent(),
    this.inputRevision = const Value.absent(),
    this.stale = const Value.absent(),
  });
  ReviewItemsCompanion.insert({
    this.id = const Value.absent(),
    required String asOf,
    required String code,
    required String subjects,
    required int inputRevision,
    required bool stale,
  }) : asOf = Value(asOf),
       code = Value(code),
       subjects = Value(subjects),
       inputRevision = Value(inputRevision),
       stale = Value(stale);
  static Insertable<ReviewItemRow> custom({
    Expression<int>? id,
    Expression<String>? asOf,
    Expression<String>? code,
    Expression<String>? subjects,
    Expression<int>? inputRevision,
    Expression<bool>? stale,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (asOf != null) 'as_of': asOf,
      if (code != null) 'code': code,
      if (subjects != null) 'subjects': subjects,
      if (inputRevision != null) 'input_revision': inputRevision,
      if (stale != null) 'stale': stale,
    });
  }

  ReviewItemsCompanion copyWith({
    Value<int>? id,
    Value<String>? asOf,
    Value<String>? code,
    Value<String>? subjects,
    Value<int>? inputRevision,
    Value<bool>? stale,
  }) {
    return ReviewItemsCompanion(
      id: id ?? this.id,
      asOf: asOf ?? this.asOf,
      code: code ?? this.code,
      subjects: subjects ?? this.subjects,
      inputRevision: inputRevision ?? this.inputRevision,
      stale: stale ?? this.stale,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (asOf.present) {
      map['as_of'] = Variable<String>(asOf.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (subjects.present) {
      map['subjects'] = Variable<String>(subjects.value);
    }
    if (inputRevision.present) {
      map['input_revision'] = Variable<int>(inputRevision.value);
    }
    if (stale.present) {
      map['stale'] = Variable<bool>(stale.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewItemsCompanion(')
          ..write('id: $id, ')
          ..write('asOf: $asOf, ')
          ..write('code: $code, ')
          ..write('subjects: $subjects, ')
          ..write('inputRevision: $inputRevision, ')
          ..write('stale: $stale')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LedgerDatabase extends GeneratedDatabase {
  _$LedgerDatabase(QueryExecutor e) : super(e);
  $LedgerDatabaseManager get managers => $LedgerDatabaseManager(this);
  late final $DatasetMetaTable datasetMeta = $DatasetMetaTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $CommandReceiptsTable commandReceipts = $CommandReceiptsTable(
    this,
  );
  late final $AccountRevisionsTable accountRevisions = $AccountRevisionsTable(
    this,
  );
  late final $OperationsTable operations = $OperationsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $OperationRevisionsTable operationRevisions =
      $OperationRevisionsTable(this);
  late final $MovementsTable movements = $MovementsTable(this);
  late final $FxEvidenceTable fxEvidence = $FxEvidenceTable(this);
  late final $TransferDetailsTableTable transferDetailsTable =
      $TransferDetailsTableTable(this);
  late final $ObservationsTable observations = $ObservationsTable(this);
  late final $ObservationCoverageTableTable observationCoverageTable =
      $ObservationCoverageTableTable(this);
  late final $OwnershipEvidenceTableTable ownershipEvidenceTable =
      $OwnershipEvidenceTableTable(this);
  late final $SelectionRevisionsTable selectionRevisions =
      $SelectionRevisionsTable(this);
  late final $AggregationGroupsTable aggregationGroups =
      $AggregationGroupsTable(this);
  late final $AggregationMembersTable aggregationMembers =
      $AggregationMembersTable(this);
  late final $AggregationRevisionsTable aggregationRevisions =
      $AggregationRevisionsTable(this);
  late final $FxEvidenceRetirementsTable fxEvidenceRetirements =
      $FxEvidenceRetirementsTable(this);
  late final $TemplatesTable templates = $TemplatesTable(this);
  late final $DraftsTable drafts = $DraftsTable(this);
  late final $TemplateOccurrencesTable templateOccurrences =
      $TemplateOccurrencesTable(this);
  late final $ReceiptOperationsTable receiptOperations =
      $ReceiptOperationsTable(this);
  late final $BalanceProjectionTable balanceProjection =
      $BalanceProjectionTable(this);
  late final $ReviewItemsTable reviewItems = $ReviewItemsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final Index operationRevisionsDisplay = Index(
    'operation_revisions_display',
    'CREATE INDEX operation_revisions_display ON operation_revisions (display_key)',
  );
  late final Index operationRevisionsDate = Index(
    'operation_revisions_date',
    'CREATE INDEX operation_revisions_date ON operation_revisions (effective_date)',
  );
  late final Index movementsAccount = Index(
    'movements_account',
    'CREATE INDEX movements_account ON movements (account_id)',
  );
  late final Index aggregationMembersOneTotal = Index(
    'aggregation_members_one_total',
    'CREATE UNIQUE INDEX aggregation_members_one_total ON aggregation_members (group_id) WHERE role = \'total\'',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    datasetMeta,
    accounts,
    commandReceipts,
    accountRevisions,
    operations,
    categories,
    operationRevisions,
    movements,
    fxEvidence,
    transferDetailsTable,
    observations,
    observationCoverageTable,
    ownershipEvidenceTable,
    selectionRevisions,
    aggregationGroups,
    aggregationMembers,
    aggregationRevisions,
    fxEvidenceRetirements,
    templates,
    drafts,
    templateOccurrences,
    receiptOperations,
    balanceProjection,
    reviewItems,
    settings,
    operationRevisionsDisplay,
    operationRevisionsDate,
    movementsAccount,
    aggregationMembersOneTotal,
  ];
}

typedef $$DatasetMetaTableCreateCompanionBuilder =
    DatasetMetaCompanion Function({
      Value<int> singleton,
      required String datasetId,
      required int generation,
      required int schemaVersion,
      required int ledgerRevision,
      required int createdAtUtc,
    });
typedef $$DatasetMetaTableUpdateCompanionBuilder =
    DatasetMetaCompanion Function({
      Value<int> singleton,
      Value<String> datasetId,
      Value<int> generation,
      Value<int> schemaVersion,
      Value<int> ledgerRevision,
      Value<int> createdAtUtc,
    });

class $$DatasetMetaTableFilterComposer
    extends Composer<_$LedgerDatabase, $DatasetMetaTable> {
  $$DatasetMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get singleton => $composableBuilder(
    column: $table.singleton,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get datasetId => $composableBuilder(
    column: $table.datasetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ledgerRevision => $composableBuilder(
    column: $table.ledgerRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DatasetMetaTableOrderingComposer
    extends Composer<_$LedgerDatabase, $DatasetMetaTable> {
  $$DatasetMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get singleton => $composableBuilder(
    column: $table.singleton,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get datasetId => $composableBuilder(
    column: $table.datasetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ledgerRevision => $composableBuilder(
    column: $table.ledgerRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DatasetMetaTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $DatasetMetaTable> {
  $$DatasetMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get singleton =>
      $composableBuilder(column: $table.singleton, builder: (column) => column);

  GeneratedColumn<String> get datasetId =>
      $composableBuilder(column: $table.datasetId, builder: (column) => column);

  GeneratedColumn<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => column,
  );

  GeneratedColumn<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ledgerRevision => $composableBuilder(
    column: $table.ledgerRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );
}

class $$DatasetMetaTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $DatasetMetaTable,
          DatasetMetaRow,
          $$DatasetMetaTableFilterComposer,
          $$DatasetMetaTableOrderingComposer,
          $$DatasetMetaTableAnnotationComposer,
          $$DatasetMetaTableCreateCompanionBuilder,
          $$DatasetMetaTableUpdateCompanionBuilder,
          (
            DatasetMetaRow,
            BaseReferences<_$LedgerDatabase, $DatasetMetaTable, DatasetMetaRow>,
          ),
          DatasetMetaRow,
          PrefetchHooks Function()
        > {
  $$DatasetMetaTableTableManager(_$LedgerDatabase db, $DatasetMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DatasetMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DatasetMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DatasetMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> singleton = const Value.absent(),
                Value<String> datasetId = const Value.absent(),
                Value<int> generation = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<int> ledgerRevision = const Value.absent(),
                Value<int> createdAtUtc = const Value.absent(),
              }) => DatasetMetaCompanion(
                singleton: singleton,
                datasetId: datasetId,
                generation: generation,
                schemaVersion: schemaVersion,
                ledgerRevision: ledgerRevision,
                createdAtUtc: createdAtUtc,
              ),
          createCompanionCallback:
              ({
                Value<int> singleton = const Value.absent(),
                required String datasetId,
                required int generation,
                required int schemaVersion,
                required int ledgerRevision,
                required int createdAtUtc,
              }) => DatasetMetaCompanion.insert(
                singleton: singleton,
                datasetId: datasetId,
                generation: generation,
                schemaVersion: schemaVersion,
                ledgerRevision: ledgerRevision,
                createdAtUtc: createdAtUtc,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DatasetMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $DatasetMetaTable,
      DatasetMetaRow,
      $$DatasetMetaTableFilterComposer,
      $$DatasetMetaTableOrderingComposer,
      $$DatasetMetaTableAnnotationComposer,
      $$DatasetMetaTableCreateCompanionBuilder,
      $$DatasetMetaTableUpdateCompanionBuilder,
      (
        DatasetMetaRow,
        BaseReferences<_$LedgerDatabase, $DatasetMetaTable, DatasetMetaRow>,
      ),
      DatasetMetaRow,
      PrefetchHooks Function()
    >;
typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String name,
  required String type,
  required String currency,
  required bool archived,
  Value<String?> investmentSubtype,
  Value<String?> tickerLabel,
  required int currentRevision,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> type,
  Value<String> currency,
  Value<bool> archived,
  Value<String?> investmentSubtype,
  Value<String?> tickerLabel,
  Value<int> currentRevision,
  Value<int> rowid,
});

class $$AccountsTableFilterComposer
    extends Composer<_$LedgerDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get investmentSubtype => $composableBuilder(
    column: $table.investmentSubtype,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tickerLabel => $composableBuilder(
    column: $table.tickerLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AccountsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get investmentSubtype => $composableBuilder(
    column: $table.investmentSubtype,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tickerLabel => $composableBuilder(
    column: $table.tickerLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<String> get investmentSubtype => $composableBuilder(
    column: $table.investmentSubtype,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tickerLabel => $composableBuilder(
    column: $table.tickerLabel,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => column,
  );
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $AccountsTable,
          AccountRow,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (
            AccountRow,
            BaseReferences<_$LedgerDatabase, $AccountsTable, AccountRow>,
          ),
          AccountRow,
          PrefetchHooks Function()
        > {
  $$AccountsTableTableManager(_$LedgerDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<String?> investmentSubtype = const Value.absent(),
                Value<String?> tickerLabel = const Value.absent(),
                Value<int> currentRevision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                name: name,
                type: type,
                currency: currency,
                archived: archived,
                investmentSubtype: investmentSubtype,
                tickerLabel: tickerLabel,
                currentRevision: currentRevision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String type,
                required String currency,
                required bool archived,
                Value<String?> investmentSubtype = const Value.absent(),
                Value<String?> tickerLabel = const Value.absent(),
                required int currentRevision,
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                name: name,
                type: type,
                currency: currency,
                archived: archived,
                investmentSubtype: investmentSubtype,
                tickerLabel: tickerLabel,
                currentRevision: currentRevision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $AccountsTable,
      AccountRow,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (
        AccountRow,
        BaseReferences<_$LedgerDatabase, $AccountsTable, AccountRow>,
      ),
      AccountRow,
      PrefetchHooks Function()
    >;
typedef $$CommandReceiptsTableCreateCompanionBuilder =
    CommandReceiptsCompanion Function({
      required String commandId,
      required String kind,
      required String payloadDigest,
      required int resultingRevision,
      required int committedAtUtc,
      Value<int> rowid,
    });
typedef $$CommandReceiptsTableUpdateCompanionBuilder =
    CommandReceiptsCompanion Function({
      Value<String> commandId,
      Value<String> kind,
      Value<String> payloadDigest,
      Value<int> resultingRevision,
      Value<int> committedAtUtc,
      Value<int> rowid,
    });

class $$CommandReceiptsTableFilterComposer
    extends Composer<_$LedgerDatabase, $CommandReceiptsTable> {
  $$CommandReceiptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadDigest => $composableBuilder(
    column: $table.payloadDigest,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resultingRevision => $composableBuilder(
    column: $table.resultingRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get committedAtUtc => $composableBuilder(
    column: $table.committedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CommandReceiptsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $CommandReceiptsTable> {
  $$CommandReceiptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadDigest => $composableBuilder(
    column: $table.payloadDigest,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resultingRevision => $composableBuilder(
    column: $table.resultingRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get committedAtUtc => $composableBuilder(
    column: $table.committedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CommandReceiptsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $CommandReceiptsTable> {
  $$CommandReceiptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get commandId =>
      $composableBuilder(column: $table.commandId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get payloadDigest => $composableBuilder(
    column: $table.payloadDigest,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resultingRevision => $composableBuilder(
    column: $table.resultingRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get committedAtUtc => $composableBuilder(
    column: $table.committedAtUtc,
    builder: (column) => column,
  );
}

class $$CommandReceiptsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $CommandReceiptsTable,
          CommandReceiptRow,
          $$CommandReceiptsTableFilterComposer,
          $$CommandReceiptsTableOrderingComposer,
          $$CommandReceiptsTableAnnotationComposer,
          $$CommandReceiptsTableCreateCompanionBuilder,
          $$CommandReceiptsTableUpdateCompanionBuilder,
          (
            CommandReceiptRow,
            BaseReferences<
              _$LedgerDatabase,
              $CommandReceiptsTable,
              CommandReceiptRow
            >,
          ),
          CommandReceiptRow,
          PrefetchHooks Function()
        > {
  $$CommandReceiptsTableTableManager(
    _$LedgerDatabase db,
    $CommandReceiptsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CommandReceiptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CommandReceiptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CommandReceiptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> commandId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> payloadDigest = const Value.absent(),
                Value<int> resultingRevision = const Value.absent(),
                Value<int> committedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CommandReceiptsCompanion(
                commandId: commandId,
                kind: kind,
                payloadDigest: payloadDigest,
                resultingRevision: resultingRevision,
                committedAtUtc: committedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String commandId,
                required String kind,
                required String payloadDigest,
                required int resultingRevision,
                required int committedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => CommandReceiptsCompanion.insert(
                commandId: commandId,
                kind: kind,
                payloadDigest: payloadDigest,
                resultingRevision: resultingRevision,
                committedAtUtc: committedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CommandReceiptsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $CommandReceiptsTable,
      CommandReceiptRow,
      $$CommandReceiptsTableFilterComposer,
      $$CommandReceiptsTableOrderingComposer,
      $$CommandReceiptsTableAnnotationComposer,
      $$CommandReceiptsTableCreateCompanionBuilder,
      $$CommandReceiptsTableUpdateCompanionBuilder,
      (
        CommandReceiptRow,
        BaseReferences<
          _$LedgerDatabase,
          $CommandReceiptsTable,
          CommandReceiptRow
        >,
      ),
      CommandReceiptRow,
      PrefetchHooks Function()
    >;
typedef $$AccountRevisionsTableCreateCompanionBuilder =
    AccountRevisionsCompanion Function({
      required String accountId,
      required int revision,
      Value<int?> previousRevision,
      required String commandId,
      required String name,
      required String type,
      required String currency,
      required bool archived,
      Value<String?> investmentSubtype,
      Value<String?> tickerLabel,
      Value<String?> reason,
      required int recordedAtUtc,
      Value<int> rowid,
    });
typedef $$AccountRevisionsTableUpdateCompanionBuilder =
    AccountRevisionsCompanion Function({
      Value<String> accountId,
      Value<int> revision,
      Value<int?> previousRevision,
      Value<String> commandId,
      Value<String> name,
      Value<String> type,
      Value<String> currency,
      Value<bool> archived,
      Value<String?> investmentSubtype,
      Value<String?> tickerLabel,
      Value<String?> reason,
      Value<int> recordedAtUtc,
      Value<int> rowid,
    });

class $$AccountRevisionsTableFilterComposer
    extends Composer<_$LedgerDatabase, $AccountRevisionsTable> {
  $$AccountRevisionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get previousRevision => $composableBuilder(
    column: $table.previousRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get investmentSubtype => $composableBuilder(
    column: $table.investmentSubtype,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tickerLabel => $composableBuilder(
    column: $table.tickerLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AccountRevisionsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $AccountRevisionsTable> {
  $$AccountRevisionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get previousRevision => $composableBuilder(
    column: $table.previousRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get investmentSubtype => $composableBuilder(
    column: $table.investmentSubtype,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tickerLabel => $composableBuilder(
    column: $table.tickerLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountRevisionsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $AccountRevisionsTable> {
  $$AccountRevisionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get previousRevision => $composableBuilder(
    column: $table.previousRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get commandId =>
      $composableBuilder(column: $table.commandId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<String> get investmentSubtype => $composableBuilder(
    column: $table.investmentSubtype,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tickerLabel => $composableBuilder(
    column: $table.tickerLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => column,
  );
}

class $$AccountRevisionsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $AccountRevisionsTable,
          AccountRevisionRow,
          $$AccountRevisionsTableFilterComposer,
          $$AccountRevisionsTableOrderingComposer,
          $$AccountRevisionsTableAnnotationComposer,
          $$AccountRevisionsTableCreateCompanionBuilder,
          $$AccountRevisionsTableUpdateCompanionBuilder,
          (
            AccountRevisionRow,
            BaseReferences<
              _$LedgerDatabase,
              $AccountRevisionsTable,
              AccountRevisionRow
            >,
          ),
          AccountRevisionRow,
          PrefetchHooks Function()
        > {
  $$AccountRevisionsTableTableManager(
    _$LedgerDatabase db,
    $AccountRevisionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountRevisionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountRevisionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountRevisionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int?> previousRevision = const Value.absent(),
                Value<String> commandId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<String?> investmentSubtype = const Value.absent(),
                Value<String?> tickerLabel = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int> recordedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountRevisionsCompanion(
                accountId: accountId,
                revision: revision,
                previousRevision: previousRevision,
                commandId: commandId,
                name: name,
                type: type,
                currency: currency,
                archived: archived,
                investmentSubtype: investmentSubtype,
                tickerLabel: tickerLabel,
                reason: reason,
                recordedAtUtc: recordedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required int revision,
                Value<int?> previousRevision = const Value.absent(),
                required String commandId,
                required String name,
                required String type,
                required String currency,
                required bool archived,
                Value<String?> investmentSubtype = const Value.absent(),
                Value<String?> tickerLabel = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                required int recordedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => AccountRevisionsCompanion.insert(
                accountId: accountId,
                revision: revision,
                previousRevision: previousRevision,
                commandId: commandId,
                name: name,
                type: type,
                currency: currency,
                archived: archived,
                investmentSubtype: investmentSubtype,
                tickerLabel: tickerLabel,
                reason: reason,
                recordedAtUtc: recordedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccountRevisionsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $AccountRevisionsTable,
      AccountRevisionRow,
      $$AccountRevisionsTableFilterComposer,
      $$AccountRevisionsTableOrderingComposer,
      $$AccountRevisionsTableAnnotationComposer,
      $$AccountRevisionsTableCreateCompanionBuilder,
      $$AccountRevisionsTableUpdateCompanionBuilder,
      (
        AccountRevisionRow,
        BaseReferences<
          _$LedgerDatabase,
          $AccountRevisionsTable,
          AccountRevisionRow
        >,
      ),
      AccountRevisionRow,
      PrefetchHooks Function()
    >;
typedef $$OperationsTableCreateCompanionBuilder = OperationsCompanion Function({
  required String id,
  required int currentRevision,
  Value<int> rowid,
});
typedef $$OperationsTableUpdateCompanionBuilder = OperationsCompanion Function({
  Value<String> id,
  Value<int> currentRevision,
  Value<int> rowid,
});

class $$OperationsTableFilterComposer
    extends Composer<_$LedgerDatabase, $OperationsTable> {
  $$OperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OperationsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $OperationsTable> {
  $$OperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OperationsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $OperationsTable> {
  $$OperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get currentRevision => $composableBuilder(
    column: $table.currentRevision,
    builder: (column) => column,
  );
}

class $$OperationsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $OperationsTable,
          OperationRow,
          $$OperationsTableFilterComposer,
          $$OperationsTableOrderingComposer,
          $$OperationsTableAnnotationComposer,
          $$OperationsTableCreateCompanionBuilder,
          $$OperationsTableUpdateCompanionBuilder,
          (
            OperationRow,
            BaseReferences<_$LedgerDatabase, $OperationsTable, OperationRow>,
          ),
          OperationRow,
          PrefetchHooks Function()
        > {
  $$OperationsTableTableManager(_$LedgerDatabase db, $OperationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> currentRevision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OperationsCompanion(
                id: id,
                currentRevision: currentRevision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int currentRevision,
                Value<int> rowid = const Value.absent(),
              }) => OperationsCompanion.insert(
                id: id,
                currentRevision: currentRevision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $OperationsTable,
      OperationRow,
      $$OperationsTableFilterComposer,
      $$OperationsTableOrderingComposer,
      $$OperationsTableAnnotationComposer,
      $$OperationsTableCreateCompanionBuilder,
      $$OperationsTableUpdateCompanionBuilder,
      (
        OperationRow,
        BaseReferences<_$LedgerDatabase, $OperationsTable, OperationRow>,
      ),
      OperationRow,
      PrefetchHooks Function()
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String id,
  required String name,
  required bool archived,
  required int createdAtUtc,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<bool> archived,
  Value<int> createdAtUtc,
  Value<int> rowid,
});

class $$CategoriesTableFilterComposer
    extends Composer<_$LedgerDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$LedgerDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $CategoriesTable,
          CategoryRow,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (
            CategoryRow,
            BaseReferences<_$LedgerDatabase, $CategoriesTable, CategoryRow>,
          ),
          CategoryRow,
          PrefetchHooks Function()
        > {
  $$CategoriesTableTableManager(_$LedgerDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> createdAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                archived: archived,
                createdAtUtc: createdAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required bool archived,
                required int createdAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                archived: archived,
                createdAtUtc: createdAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $CategoriesTable,
      CategoryRow,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (
        CategoryRow,
        BaseReferences<_$LedgerDatabase, $CategoriesTable, CategoryRow>,
      ),
      CategoryRow,
      PrefetchHooks Function()
    >;
typedef $$OperationRevisionsTableCreateCompanionBuilder =
    OperationRevisionsCompanion Function({
      required String operationId,
      required int revision,
      Value<int?> parentRevision,
      required String commandId,
      required String type,
      required String state,
      required String effectiveDate,
      required String timeZoneId,
      required String dateSource,
      required String timePrecision,
      Value<int?> localTimeSeconds,
      Value<int?> utcOffsetMinutes,
      Value<int?> instantUtcMicros,
      Value<String?> interpretationCalendar,
      Value<String?> interpretationOrder,
      Value<String?> interpretationText,
      required String displayKey,
      required String entrySource,
      Value<String?> categoryId,
      Value<String?> note,
      Value<String?> reason,
      required int recordedAtUtc,
      Value<String?> linkedOperationId,
      Value<String?> offsetsEntryType,
      required bool hasOpeningCoverage,
      Value<String?> openingPriorObservationId,
      Value<int?> basisMinor,
      Value<String?> basisCurrency,
      Value<int> rowid,
    });
typedef $$OperationRevisionsTableUpdateCompanionBuilder =
    OperationRevisionsCompanion Function({
      Value<String> operationId,
      Value<int> revision,
      Value<int?> parentRevision,
      Value<String> commandId,
      Value<String> type,
      Value<String> state,
      Value<String> effectiveDate,
      Value<String> timeZoneId,
      Value<String> dateSource,
      Value<String> timePrecision,
      Value<int?> localTimeSeconds,
      Value<int?> utcOffsetMinutes,
      Value<int?> instantUtcMicros,
      Value<String?> interpretationCalendar,
      Value<String?> interpretationOrder,
      Value<String?> interpretationText,
      Value<String> displayKey,
      Value<String> entrySource,
      Value<String?> categoryId,
      Value<String?> note,
      Value<String?> reason,
      Value<int> recordedAtUtc,
      Value<String?> linkedOperationId,
      Value<String?> offsetsEntryType,
      Value<bool> hasOpeningCoverage,
      Value<String?> openingPriorObservationId,
      Value<int?> basisMinor,
      Value<String?> basisCurrency,
      Value<int> rowid,
    });

class $$OperationRevisionsTableFilterComposer
    extends Composer<_$LedgerDatabase, $OperationRevisionsTable> {
  $$OperationRevisionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get parentRevision => $composableBuilder(
    column: $table.parentRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateSource => $composableBuilder(
    column: $table.dateSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timePrecision => $composableBuilder(
    column: $table.timePrecision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localTimeSeconds => $composableBuilder(
    column: $table.localTimeSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get instantUtcMicros => $composableBuilder(
    column: $table.instantUtcMicros,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get interpretationCalendar => $composableBuilder(
    column: $table.interpretationCalendar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get interpretationOrder => $composableBuilder(
    column: $table.interpretationOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get interpretationText => $composableBuilder(
    column: $table.interpretationText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayKey => $composableBuilder(
    column: $table.displayKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entrySource => $composableBuilder(
    column: $table.entrySource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get linkedOperationId => $composableBuilder(
    column: $table.linkedOperationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get offsetsEntryType => $composableBuilder(
    column: $table.offsetsEntryType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasOpeningCoverage => $composableBuilder(
    column: $table.hasOpeningCoverage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get openingPriorObservationId => $composableBuilder(
    column: $table.openingPriorObservationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get basisMinor => $composableBuilder(
    column: $table.basisMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get basisCurrency => $composableBuilder(
    column: $table.basisCurrency,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OperationRevisionsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $OperationRevisionsTable> {
  $$OperationRevisionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get parentRevision => $composableBuilder(
    column: $table.parentRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateSource => $composableBuilder(
    column: $table.dateSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timePrecision => $composableBuilder(
    column: $table.timePrecision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localTimeSeconds => $composableBuilder(
    column: $table.localTimeSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get instantUtcMicros => $composableBuilder(
    column: $table.instantUtcMicros,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get interpretationCalendar => $composableBuilder(
    column: $table.interpretationCalendar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get interpretationOrder => $composableBuilder(
    column: $table.interpretationOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get interpretationText => $composableBuilder(
    column: $table.interpretationText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayKey => $composableBuilder(
    column: $table.displayKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entrySource => $composableBuilder(
    column: $table.entrySource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get linkedOperationId => $composableBuilder(
    column: $table.linkedOperationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get offsetsEntryType => $composableBuilder(
    column: $table.offsetsEntryType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasOpeningCoverage => $composableBuilder(
    column: $table.hasOpeningCoverage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get openingPriorObservationId => $composableBuilder(
    column: $table.openingPriorObservationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get basisMinor => $composableBuilder(
    column: $table.basisMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get basisCurrency => $composableBuilder(
    column: $table.basisCurrency,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OperationRevisionsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $OperationRevisionsTable> {
  $$OperationRevisionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get parentRevision => $composableBuilder(
    column: $table.parentRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get commandId =>
      $composableBuilder(column: $table.commandId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dateSource => $composableBuilder(
    column: $table.dateSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timePrecision => $composableBuilder(
    column: $table.timePrecision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get localTimeSeconds => $composableBuilder(
    column: $table.localTimeSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get instantUtcMicros => $composableBuilder(
    column: $table.instantUtcMicros,
    builder: (column) => column,
  );

  GeneratedColumn<String> get interpretationCalendar => $composableBuilder(
    column: $table.interpretationCalendar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get interpretationOrder => $composableBuilder(
    column: $table.interpretationOrder,
    builder: (column) => column,
  );

  GeneratedColumn<String> get interpretationText => $composableBuilder(
    column: $table.interpretationText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayKey => $composableBuilder(
    column: $table.displayKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entrySource => $composableBuilder(
    column: $table.entrySource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get linkedOperationId => $composableBuilder(
    column: $table.linkedOperationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get offsetsEntryType => $composableBuilder(
    column: $table.offsetsEntryType,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasOpeningCoverage => $composableBuilder(
    column: $table.hasOpeningCoverage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get openingPriorObservationId => $composableBuilder(
    column: $table.openingPriorObservationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get basisMinor => $composableBuilder(
    column: $table.basisMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get basisCurrency => $composableBuilder(
    column: $table.basisCurrency,
    builder: (column) => column,
  );
}

class $$OperationRevisionsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $OperationRevisionsTable,
          OperationRevisionRow,
          $$OperationRevisionsTableFilterComposer,
          $$OperationRevisionsTableOrderingComposer,
          $$OperationRevisionsTableAnnotationComposer,
          $$OperationRevisionsTableCreateCompanionBuilder,
          $$OperationRevisionsTableUpdateCompanionBuilder,
          (
            OperationRevisionRow,
            BaseReferences<
              _$LedgerDatabase,
              $OperationRevisionsTable,
              OperationRevisionRow
            >,
          ),
          OperationRevisionRow,
          PrefetchHooks Function()
        > {
  $$OperationRevisionsTableTableManager(
    _$LedgerDatabase db,
    $OperationRevisionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OperationRevisionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OperationRevisionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OperationRevisionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> operationId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int?> parentRevision = const Value.absent(),
                Value<String> commandId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String> effectiveDate = const Value.absent(),
                Value<String> timeZoneId = const Value.absent(),
                Value<String> dateSource = const Value.absent(),
                Value<String> timePrecision = const Value.absent(),
                Value<int?> localTimeSeconds = const Value.absent(),
                Value<int?> utcOffsetMinutes = const Value.absent(),
                Value<int?> instantUtcMicros = const Value.absent(),
                Value<String?> interpretationCalendar = const Value.absent(),
                Value<String?> interpretationOrder = const Value.absent(),
                Value<String?> interpretationText = const Value.absent(),
                Value<String> displayKey = const Value.absent(),
                Value<String> entrySource = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int> recordedAtUtc = const Value.absent(),
                Value<String?> linkedOperationId = const Value.absent(),
                Value<String?> offsetsEntryType = const Value.absent(),
                Value<bool> hasOpeningCoverage = const Value.absent(),
                Value<String?> openingPriorObservationId = const Value.absent(),
                Value<int?> basisMinor = const Value.absent(),
                Value<String?> basisCurrency = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OperationRevisionsCompanion(
                operationId: operationId,
                revision: revision,
                parentRevision: parentRevision,
                commandId: commandId,
                type: type,
                state: state,
                effectiveDate: effectiveDate,
                timeZoneId: timeZoneId,
                dateSource: dateSource,
                timePrecision: timePrecision,
                localTimeSeconds: localTimeSeconds,
                utcOffsetMinutes: utcOffsetMinutes,
                instantUtcMicros: instantUtcMicros,
                interpretationCalendar: interpretationCalendar,
                interpretationOrder: interpretationOrder,
                interpretationText: interpretationText,
                displayKey: displayKey,
                entrySource: entrySource,
                categoryId: categoryId,
                note: note,
                reason: reason,
                recordedAtUtc: recordedAtUtc,
                linkedOperationId: linkedOperationId,
                offsetsEntryType: offsetsEntryType,
                hasOpeningCoverage: hasOpeningCoverage,
                openingPriorObservationId: openingPriorObservationId,
                basisMinor: basisMinor,
                basisCurrency: basisCurrency,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String operationId,
                required int revision,
                Value<int?> parentRevision = const Value.absent(),
                required String commandId,
                required String type,
                required String state,
                required String effectiveDate,
                required String timeZoneId,
                required String dateSource,
                required String timePrecision,
                Value<int?> localTimeSeconds = const Value.absent(),
                Value<int?> utcOffsetMinutes = const Value.absent(),
                Value<int?> instantUtcMicros = const Value.absent(),
                Value<String?> interpretationCalendar = const Value.absent(),
                Value<String?> interpretationOrder = const Value.absent(),
                Value<String?> interpretationText = const Value.absent(),
                required String displayKey,
                required String entrySource,
                Value<String?> categoryId = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                required int recordedAtUtc,
                Value<String?> linkedOperationId = const Value.absent(),
                Value<String?> offsetsEntryType = const Value.absent(),
                required bool hasOpeningCoverage,
                Value<String?> openingPriorObservationId = const Value.absent(),
                Value<int?> basisMinor = const Value.absent(),
                Value<String?> basisCurrency = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OperationRevisionsCompanion.insert(
                operationId: operationId,
                revision: revision,
                parentRevision: parentRevision,
                commandId: commandId,
                type: type,
                state: state,
                effectiveDate: effectiveDate,
                timeZoneId: timeZoneId,
                dateSource: dateSource,
                timePrecision: timePrecision,
                localTimeSeconds: localTimeSeconds,
                utcOffsetMinutes: utcOffsetMinutes,
                instantUtcMicros: instantUtcMicros,
                interpretationCalendar: interpretationCalendar,
                interpretationOrder: interpretationOrder,
                interpretationText: interpretationText,
                displayKey: displayKey,
                entrySource: entrySource,
                categoryId: categoryId,
                note: note,
                reason: reason,
                recordedAtUtc: recordedAtUtc,
                linkedOperationId: linkedOperationId,
                offsetsEntryType: offsetsEntryType,
                hasOpeningCoverage: hasOpeningCoverage,
                openingPriorObservationId: openingPriorObservationId,
                basisMinor: basisMinor,
                basisCurrency: basisCurrency,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OperationRevisionsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $OperationRevisionsTable,
      OperationRevisionRow,
      $$OperationRevisionsTableFilterComposer,
      $$OperationRevisionsTableOrderingComposer,
      $$OperationRevisionsTableAnnotationComposer,
      $$OperationRevisionsTableCreateCompanionBuilder,
      $$OperationRevisionsTableUpdateCompanionBuilder,
      (
        OperationRevisionRow,
        BaseReferences<
          _$LedgerDatabase,
          $OperationRevisionsTable,
          OperationRevisionRow
        >,
      ),
      OperationRevisionRow,
      PrefetchHooks Function()
    >;
typedef $$MovementsTableCreateCompanionBuilder = MovementsCompanion Function({
  required String operationId,
  required int revision,
  required int position,
  required String accountId,
  required int amountMinor,
  required String amountCurrency,
  required String role,
  Value<int> rowid,
});
typedef $$MovementsTableUpdateCompanionBuilder = MovementsCompanion Function({
  Value<String> operationId,
  Value<int> revision,
  Value<int> position,
  Value<String> accountId,
  Value<int> amountMinor,
  Value<String> amountCurrency,
  Value<String> role,
  Value<int> rowid,
});

class $$MovementsTableFilterComposer
    extends Composer<_$LedgerDatabase, $MovementsTable> {
  $$MovementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get amountCurrency => $composableBuilder(
    column: $table.amountCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MovementsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $MovementsTable> {
  $$MovementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get amountCurrency => $composableBuilder(
    column: $table.amountCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MovementsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $MovementsTable> {
  $$MovementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get amountCurrency => $composableBuilder(
    column: $table.amountCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);
}

class $$MovementsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $MovementsTable,
          MovementRow,
          $$MovementsTableFilterComposer,
          $$MovementsTableOrderingComposer,
          $$MovementsTableAnnotationComposer,
          $$MovementsTableCreateCompanionBuilder,
          $$MovementsTableUpdateCompanionBuilder,
          (
            MovementRow,
            BaseReferences<_$LedgerDatabase, $MovementsTable, MovementRow>,
          ),
          MovementRow,
          PrefetchHooks Function()
        > {
  $$MovementsTableTableManager(_$LedgerDatabase db, $MovementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MovementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MovementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MovementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> operationId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<String> amountCurrency = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MovementsCompanion(
                operationId: operationId,
                revision: revision,
                position: position,
                accountId: accountId,
                amountMinor: amountMinor,
                amountCurrency: amountCurrency,
                role: role,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String operationId,
                required int revision,
                required int position,
                required String accountId,
                required int amountMinor,
                required String amountCurrency,
                required String role,
                Value<int> rowid = const Value.absent(),
              }) => MovementsCompanion.insert(
                operationId: operationId,
                revision: revision,
                position: position,
                accountId: accountId,
                amountMinor: amountMinor,
                amountCurrency: amountCurrency,
                role: role,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MovementsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $MovementsTable,
      MovementRow,
      $$MovementsTableFilterComposer,
      $$MovementsTableOrderingComposer,
      $$MovementsTableAnnotationComposer,
      $$MovementsTableCreateCompanionBuilder,
      $$MovementsTableUpdateCompanionBuilder,
      (
        MovementRow,
        BaseReferences<_$LedgerDatabase, $MovementsTable, MovementRow>,
      ),
      MovementRow,
      PrefetchHooks Function()
    >;
typedef $$FxEvidenceTableCreateCompanionBuilder = FxEvidenceCompanion Function({
  required String id,
  required String base,
  required String quote,
  required String rateNumerator,
  required String rateDenominator,
  required String asOf,
  required String origin,
  required String source,
  required bool userSupplied,
  required int recordedAtUtc,
  required int ledgerRevision,
  Value<String?> replacesId,
  Value<int> rowid,
});
typedef $$FxEvidenceTableUpdateCompanionBuilder = FxEvidenceCompanion Function({
  Value<String> id,
  Value<String> base,
  Value<String> quote,
  Value<String> rateNumerator,
  Value<String> rateDenominator,
  Value<String> asOf,
  Value<String> origin,
  Value<String> source,
  Value<bool> userSupplied,
  Value<int> recordedAtUtc,
  Value<int> ledgerRevision,
  Value<String?> replacesId,
  Value<int> rowid,
});

class $$FxEvidenceTableFilterComposer
    extends Composer<_$LedgerDatabase, $FxEvidenceTable> {
  $$FxEvidenceTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get base => $composableBuilder(
    column: $table.base,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quote => $composableBuilder(
    column: $table.quote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rateNumerator => $composableBuilder(
    column: $table.rateNumerator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rateDenominator => $composableBuilder(
    column: $table.rateDenominator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get userSupplied => $composableBuilder(
    column: $table.userSupplied,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ledgerRevision => $composableBuilder(
    column: $table.ledgerRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get replacesId => $composableBuilder(
    column: $table.replacesId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FxEvidenceTableOrderingComposer
    extends Composer<_$LedgerDatabase, $FxEvidenceTable> {
  $$FxEvidenceTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get base => $composableBuilder(
    column: $table.base,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quote => $composableBuilder(
    column: $table.quote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rateNumerator => $composableBuilder(
    column: $table.rateNumerator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rateDenominator => $composableBuilder(
    column: $table.rateDenominator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get userSupplied => $composableBuilder(
    column: $table.userSupplied,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ledgerRevision => $composableBuilder(
    column: $table.ledgerRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get replacesId => $composableBuilder(
    column: $table.replacesId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FxEvidenceTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $FxEvidenceTable> {
  $$FxEvidenceTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get base =>
      $composableBuilder(column: $table.base, builder: (column) => column);

  GeneratedColumn<String> get quote =>
      $composableBuilder(column: $table.quote, builder: (column) => column);

  GeneratedColumn<String> get rateNumerator => $composableBuilder(
    column: $table.rateNumerator,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rateDenominator => $composableBuilder(
    column: $table.rateDenominator,
    builder: (column) => column,
  );

  GeneratedColumn<String> get asOf =>
      $composableBuilder(column: $table.asOf, builder: (column) => column);

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<bool> get userSupplied => $composableBuilder(
    column: $table.userSupplied,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ledgerRevision => $composableBuilder(
    column: $table.ledgerRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get replacesId => $composableBuilder(
    column: $table.replacesId,
    builder: (column) => column,
  );
}

class $$FxEvidenceTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $FxEvidenceTable,
          FxEvidenceRow,
          $$FxEvidenceTableFilterComposer,
          $$FxEvidenceTableOrderingComposer,
          $$FxEvidenceTableAnnotationComposer,
          $$FxEvidenceTableCreateCompanionBuilder,
          $$FxEvidenceTableUpdateCompanionBuilder,
          (
            FxEvidenceRow,
            BaseReferences<_$LedgerDatabase, $FxEvidenceTable, FxEvidenceRow>,
          ),
          FxEvidenceRow,
          PrefetchHooks Function()
        > {
  $$FxEvidenceTableTableManager(_$LedgerDatabase db, $FxEvidenceTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FxEvidenceTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FxEvidenceTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FxEvidenceTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> base = const Value.absent(),
                Value<String> quote = const Value.absent(),
                Value<String> rateNumerator = const Value.absent(),
                Value<String> rateDenominator = const Value.absent(),
                Value<String> asOf = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<bool> userSupplied = const Value.absent(),
                Value<int> recordedAtUtc = const Value.absent(),
                Value<int> ledgerRevision = const Value.absent(),
                Value<String?> replacesId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FxEvidenceCompanion(
                id: id,
                base: base,
                quote: quote,
                rateNumerator: rateNumerator,
                rateDenominator: rateDenominator,
                asOf: asOf,
                origin: origin,
                source: source,
                userSupplied: userSupplied,
                recordedAtUtc: recordedAtUtc,
                ledgerRevision: ledgerRevision,
                replacesId: replacesId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String base,
                required String quote,
                required String rateNumerator,
                required String rateDenominator,
                required String asOf,
                required String origin,
                required String source,
                required bool userSupplied,
                required int recordedAtUtc,
                required int ledgerRevision,
                Value<String?> replacesId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FxEvidenceCompanion.insert(
                id: id,
                base: base,
                quote: quote,
                rateNumerator: rateNumerator,
                rateDenominator: rateDenominator,
                asOf: asOf,
                origin: origin,
                source: source,
                userSupplied: userSupplied,
                recordedAtUtc: recordedAtUtc,
                ledgerRevision: ledgerRevision,
                replacesId: replacesId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FxEvidenceTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $FxEvidenceTable,
      FxEvidenceRow,
      $$FxEvidenceTableFilterComposer,
      $$FxEvidenceTableOrderingComposer,
      $$FxEvidenceTableAnnotationComposer,
      $$FxEvidenceTableCreateCompanionBuilder,
      $$FxEvidenceTableUpdateCompanionBuilder,
      (
        FxEvidenceRow,
        BaseReferences<_$LedgerDatabase, $FxEvidenceTable, FxEvidenceRow>,
      ),
      FxEvidenceRow,
      PrefetchHooks Function()
    >;
typedef $$TransferDetailsTableTableCreateCompanionBuilder =
    TransferDetailsTableCompanion Function({
      required String operationId,
      required int revision,
      Value<String?> sourceAccountId,
      Value<String?> sourceUntrackedLabel,
      Value<String?> destinationAccountId,
      Value<String?> destinationUntrackedLabel,
      required bool isComplete,
      required int sourceAmountMinor,
      required String sourceAmountCurrency,
      required int destinationAmountMinor,
      required String destinationAmountCurrency,
      Value<String?> impliedRateBase,
      Value<String?> impliedRateQuote,
      Value<String?> impliedRateNumerator,
      Value<String?> impliedRateDenominator,
      Value<String?> suppliedRateId,
      Value<int?> feeMinor,
      Value<String?> feeCurrency,
      Value<String?> feeAccountId,
      Value<String?> saleKind,
      Value<int?> salePreMinor,
      Value<String?> salePreCurrency,
      Value<int?> saleRemovedMinor,
      Value<String?> saleRemovedCurrency,
      Value<int?> saleGrossMinor,
      Value<String?> saleGrossCurrency,
      Value<int?> saleNetMinor,
      Value<String?> saleNetCurrency,
      Value<bool?> saleFeeConfirmed,
      Value<int> rowid,
    });
typedef $$TransferDetailsTableTableUpdateCompanionBuilder =
    TransferDetailsTableCompanion Function({
      Value<String> operationId,
      Value<int> revision,
      Value<String?> sourceAccountId,
      Value<String?> sourceUntrackedLabel,
      Value<String?> destinationAccountId,
      Value<String?> destinationUntrackedLabel,
      Value<bool> isComplete,
      Value<int> sourceAmountMinor,
      Value<String> sourceAmountCurrency,
      Value<int> destinationAmountMinor,
      Value<String> destinationAmountCurrency,
      Value<String?> impliedRateBase,
      Value<String?> impliedRateQuote,
      Value<String?> impliedRateNumerator,
      Value<String?> impliedRateDenominator,
      Value<String?> suppliedRateId,
      Value<int?> feeMinor,
      Value<String?> feeCurrency,
      Value<String?> feeAccountId,
      Value<String?> saleKind,
      Value<int?> salePreMinor,
      Value<String?> salePreCurrency,
      Value<int?> saleRemovedMinor,
      Value<String?> saleRemovedCurrency,
      Value<int?> saleGrossMinor,
      Value<String?> saleGrossCurrency,
      Value<int?> saleNetMinor,
      Value<String?> saleNetCurrency,
      Value<bool?> saleFeeConfirmed,
      Value<int> rowid,
    });

class $$TransferDetailsTableTableFilterComposer
    extends Composer<_$LedgerDatabase, $TransferDetailsTableTable> {
  $$TransferDetailsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceAccountId => $composableBuilder(
    column: $table.sourceAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceUntrackedLabel => $composableBuilder(
    column: $table.sourceUntrackedLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get destinationAccountId => $composableBuilder(
    column: $table.destinationAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get destinationUntrackedLabel => $composableBuilder(
    column: $table.destinationUntrackedLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isComplete => $composableBuilder(
    column: $table.isComplete,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sourceAmountMinor => $composableBuilder(
    column: $table.sourceAmountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceAmountCurrency => $composableBuilder(
    column: $table.sourceAmountCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get destinationAmountMinor => $composableBuilder(
    column: $table.destinationAmountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get destinationAmountCurrency => $composableBuilder(
    column: $table.destinationAmountCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get impliedRateBase => $composableBuilder(
    column: $table.impliedRateBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get impliedRateQuote => $composableBuilder(
    column: $table.impliedRateQuote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get impliedRateNumerator => $composableBuilder(
    column: $table.impliedRateNumerator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get impliedRateDenominator => $composableBuilder(
    column: $table.impliedRateDenominator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get suppliedRateId => $composableBuilder(
    column: $table.suppliedRateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get feeMinor => $composableBuilder(
    column: $table.feeMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feeCurrency => $composableBuilder(
    column: $table.feeCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feeAccountId => $composableBuilder(
    column: $table.feeAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get saleKind => $composableBuilder(
    column: $table.saleKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get salePreMinor => $composableBuilder(
    column: $table.salePreMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get salePreCurrency => $composableBuilder(
    column: $table.salePreCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get saleRemovedMinor => $composableBuilder(
    column: $table.saleRemovedMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get saleRemovedCurrency => $composableBuilder(
    column: $table.saleRemovedCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get saleGrossMinor => $composableBuilder(
    column: $table.saleGrossMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get saleGrossCurrency => $composableBuilder(
    column: $table.saleGrossCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get saleNetMinor => $composableBuilder(
    column: $table.saleNetMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get saleNetCurrency => $composableBuilder(
    column: $table.saleNetCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get saleFeeConfirmed => $composableBuilder(
    column: $table.saleFeeConfirmed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TransferDetailsTableTableOrderingComposer
    extends Composer<_$LedgerDatabase, $TransferDetailsTableTable> {
  $$TransferDetailsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceAccountId => $composableBuilder(
    column: $table.sourceAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceUntrackedLabel => $composableBuilder(
    column: $table.sourceUntrackedLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destinationAccountId => $composableBuilder(
    column: $table.destinationAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destinationUntrackedLabel => $composableBuilder(
    column: $table.destinationUntrackedLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isComplete => $composableBuilder(
    column: $table.isComplete,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sourceAmountMinor => $composableBuilder(
    column: $table.sourceAmountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceAmountCurrency => $composableBuilder(
    column: $table.sourceAmountCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get destinationAmountMinor => $composableBuilder(
    column: $table.destinationAmountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destinationAmountCurrency => $composableBuilder(
    column: $table.destinationAmountCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get impliedRateBase => $composableBuilder(
    column: $table.impliedRateBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get impliedRateQuote => $composableBuilder(
    column: $table.impliedRateQuote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get impliedRateNumerator => $composableBuilder(
    column: $table.impliedRateNumerator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get impliedRateDenominator => $composableBuilder(
    column: $table.impliedRateDenominator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get suppliedRateId => $composableBuilder(
    column: $table.suppliedRateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get feeMinor => $composableBuilder(
    column: $table.feeMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feeCurrency => $composableBuilder(
    column: $table.feeCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feeAccountId => $composableBuilder(
    column: $table.feeAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get saleKind => $composableBuilder(
    column: $table.saleKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get salePreMinor => $composableBuilder(
    column: $table.salePreMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get salePreCurrency => $composableBuilder(
    column: $table.salePreCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get saleRemovedMinor => $composableBuilder(
    column: $table.saleRemovedMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get saleRemovedCurrency => $composableBuilder(
    column: $table.saleRemovedCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get saleGrossMinor => $composableBuilder(
    column: $table.saleGrossMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get saleGrossCurrency => $composableBuilder(
    column: $table.saleGrossCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get saleNetMinor => $composableBuilder(
    column: $table.saleNetMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get saleNetCurrency => $composableBuilder(
    column: $table.saleNetCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get saleFeeConfirmed => $composableBuilder(
    column: $table.saleFeeConfirmed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TransferDetailsTableTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $TransferDetailsTableTable> {
  $$TransferDetailsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get sourceAccountId => $composableBuilder(
    column: $table.sourceAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceUntrackedLabel => $composableBuilder(
    column: $table.sourceUntrackedLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get destinationAccountId => $composableBuilder(
    column: $table.destinationAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get destinationUntrackedLabel => $composableBuilder(
    column: $table.destinationUntrackedLabel,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isComplete => $composableBuilder(
    column: $table.isComplete,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sourceAmountMinor => $composableBuilder(
    column: $table.sourceAmountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceAmountCurrency => $composableBuilder(
    column: $table.sourceAmountCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<int> get destinationAmountMinor => $composableBuilder(
    column: $table.destinationAmountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get destinationAmountCurrency => $composableBuilder(
    column: $table.destinationAmountCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get impliedRateBase => $composableBuilder(
    column: $table.impliedRateBase,
    builder: (column) => column,
  );

  GeneratedColumn<String> get impliedRateQuote => $composableBuilder(
    column: $table.impliedRateQuote,
    builder: (column) => column,
  );

  GeneratedColumn<String> get impliedRateNumerator => $composableBuilder(
    column: $table.impliedRateNumerator,
    builder: (column) => column,
  );

  GeneratedColumn<String> get impliedRateDenominator => $composableBuilder(
    column: $table.impliedRateDenominator,
    builder: (column) => column,
  );

  GeneratedColumn<String> get suppliedRateId => $composableBuilder(
    column: $table.suppliedRateId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get feeMinor =>
      $composableBuilder(column: $table.feeMinor, builder: (column) => column);

  GeneratedColumn<String> get feeCurrency => $composableBuilder(
    column: $table.feeCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get feeAccountId => $composableBuilder(
    column: $table.feeAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get saleKind =>
      $composableBuilder(column: $table.saleKind, builder: (column) => column);

  GeneratedColumn<int> get salePreMinor => $composableBuilder(
    column: $table.salePreMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get salePreCurrency => $composableBuilder(
    column: $table.salePreCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<int> get saleRemovedMinor => $composableBuilder(
    column: $table.saleRemovedMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get saleRemovedCurrency => $composableBuilder(
    column: $table.saleRemovedCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<int> get saleGrossMinor => $composableBuilder(
    column: $table.saleGrossMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get saleGrossCurrency => $composableBuilder(
    column: $table.saleGrossCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<int> get saleNetMinor => $composableBuilder(
    column: $table.saleNetMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get saleNetCurrency => $composableBuilder(
    column: $table.saleNetCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get saleFeeConfirmed => $composableBuilder(
    column: $table.saleFeeConfirmed,
    builder: (column) => column,
  );
}

class $$TransferDetailsTableTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $TransferDetailsTableTable,
          TransferDetailRow,
          $$TransferDetailsTableTableFilterComposer,
          $$TransferDetailsTableTableOrderingComposer,
          $$TransferDetailsTableTableAnnotationComposer,
          $$TransferDetailsTableTableCreateCompanionBuilder,
          $$TransferDetailsTableTableUpdateCompanionBuilder,
          (
            TransferDetailRow,
            BaseReferences<
              _$LedgerDatabase,
              $TransferDetailsTableTable,
              TransferDetailRow
            >,
          ),
          TransferDetailRow,
          PrefetchHooks Function()
        > {
  $$TransferDetailsTableTableTableManager(
    _$LedgerDatabase db,
    $TransferDetailsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransferDetailsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransferDetailsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$TransferDetailsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> operationId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String?> sourceAccountId = const Value.absent(),
                Value<String?> sourceUntrackedLabel = const Value.absent(),
                Value<String?> destinationAccountId = const Value.absent(),
                Value<String?> destinationUntrackedLabel = const Value.absent(),
                Value<bool> isComplete = const Value.absent(),
                Value<int> sourceAmountMinor = const Value.absent(),
                Value<String> sourceAmountCurrency = const Value.absent(),
                Value<int> destinationAmountMinor = const Value.absent(),
                Value<String> destinationAmountCurrency = const Value.absent(),
                Value<String?> impliedRateBase = const Value.absent(),
                Value<String?> impliedRateQuote = const Value.absent(),
                Value<String?> impliedRateNumerator = const Value.absent(),
                Value<String?> impliedRateDenominator = const Value.absent(),
                Value<String?> suppliedRateId = const Value.absent(),
                Value<int?> feeMinor = const Value.absent(),
                Value<String?> feeCurrency = const Value.absent(),
                Value<String?> feeAccountId = const Value.absent(),
                Value<String?> saleKind = const Value.absent(),
                Value<int?> salePreMinor = const Value.absent(),
                Value<String?> salePreCurrency = const Value.absent(),
                Value<int?> saleRemovedMinor = const Value.absent(),
                Value<String?> saleRemovedCurrency = const Value.absent(),
                Value<int?> saleGrossMinor = const Value.absent(),
                Value<String?> saleGrossCurrency = const Value.absent(),
                Value<int?> saleNetMinor = const Value.absent(),
                Value<String?> saleNetCurrency = const Value.absent(),
                Value<bool?> saleFeeConfirmed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransferDetailsTableCompanion(
                operationId: operationId,
                revision: revision,
                sourceAccountId: sourceAccountId,
                sourceUntrackedLabel: sourceUntrackedLabel,
                destinationAccountId: destinationAccountId,
                destinationUntrackedLabel: destinationUntrackedLabel,
                isComplete: isComplete,
                sourceAmountMinor: sourceAmountMinor,
                sourceAmountCurrency: sourceAmountCurrency,
                destinationAmountMinor: destinationAmountMinor,
                destinationAmountCurrency: destinationAmountCurrency,
                impliedRateBase: impliedRateBase,
                impliedRateQuote: impliedRateQuote,
                impliedRateNumerator: impliedRateNumerator,
                impliedRateDenominator: impliedRateDenominator,
                suppliedRateId: suppliedRateId,
                feeMinor: feeMinor,
                feeCurrency: feeCurrency,
                feeAccountId: feeAccountId,
                saleKind: saleKind,
                salePreMinor: salePreMinor,
                salePreCurrency: salePreCurrency,
                saleRemovedMinor: saleRemovedMinor,
                saleRemovedCurrency: saleRemovedCurrency,
                saleGrossMinor: saleGrossMinor,
                saleGrossCurrency: saleGrossCurrency,
                saleNetMinor: saleNetMinor,
                saleNetCurrency: saleNetCurrency,
                saleFeeConfirmed: saleFeeConfirmed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String operationId,
                required int revision,
                Value<String?> sourceAccountId = const Value.absent(),
                Value<String?> sourceUntrackedLabel = const Value.absent(),
                Value<String?> destinationAccountId = const Value.absent(),
                Value<String?> destinationUntrackedLabel = const Value.absent(),
                required bool isComplete,
                required int sourceAmountMinor,
                required String sourceAmountCurrency,
                required int destinationAmountMinor,
                required String destinationAmountCurrency,
                Value<String?> impliedRateBase = const Value.absent(),
                Value<String?> impliedRateQuote = const Value.absent(),
                Value<String?> impliedRateNumerator = const Value.absent(),
                Value<String?> impliedRateDenominator = const Value.absent(),
                Value<String?> suppliedRateId = const Value.absent(),
                Value<int?> feeMinor = const Value.absent(),
                Value<String?> feeCurrency = const Value.absent(),
                Value<String?> feeAccountId = const Value.absent(),
                Value<String?> saleKind = const Value.absent(),
                Value<int?> salePreMinor = const Value.absent(),
                Value<String?> salePreCurrency = const Value.absent(),
                Value<int?> saleRemovedMinor = const Value.absent(),
                Value<String?> saleRemovedCurrency = const Value.absent(),
                Value<int?> saleGrossMinor = const Value.absent(),
                Value<String?> saleGrossCurrency = const Value.absent(),
                Value<int?> saleNetMinor = const Value.absent(),
                Value<String?> saleNetCurrency = const Value.absent(),
                Value<bool?> saleFeeConfirmed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransferDetailsTableCompanion.insert(
                operationId: operationId,
                revision: revision,
                sourceAccountId: sourceAccountId,
                sourceUntrackedLabel: sourceUntrackedLabel,
                destinationAccountId: destinationAccountId,
                destinationUntrackedLabel: destinationUntrackedLabel,
                isComplete: isComplete,
                sourceAmountMinor: sourceAmountMinor,
                sourceAmountCurrency: sourceAmountCurrency,
                destinationAmountMinor: destinationAmountMinor,
                destinationAmountCurrency: destinationAmountCurrency,
                impliedRateBase: impliedRateBase,
                impliedRateQuote: impliedRateQuote,
                impliedRateNumerator: impliedRateNumerator,
                impliedRateDenominator: impliedRateDenominator,
                suppliedRateId: suppliedRateId,
                feeMinor: feeMinor,
                feeCurrency: feeCurrency,
                feeAccountId: feeAccountId,
                saleKind: saleKind,
                salePreMinor: salePreMinor,
                salePreCurrency: salePreCurrency,
                saleRemovedMinor: saleRemovedMinor,
                saleRemovedCurrency: saleRemovedCurrency,
                saleGrossMinor: saleGrossMinor,
                saleGrossCurrency: saleGrossCurrency,
                saleNetMinor: saleNetMinor,
                saleNetCurrency: saleNetCurrency,
                saleFeeConfirmed: saleFeeConfirmed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TransferDetailsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $TransferDetailsTableTable,
      TransferDetailRow,
      $$TransferDetailsTableTableFilterComposer,
      $$TransferDetailsTableTableOrderingComposer,
      $$TransferDetailsTableTableAnnotationComposer,
      $$TransferDetailsTableTableCreateCompanionBuilder,
      $$TransferDetailsTableTableUpdateCompanionBuilder,
      (
        TransferDetailRow,
        BaseReferences<
          _$LedgerDatabase,
          $TransferDetailsTableTable,
          TransferDetailRow
        >,
      ),
      TransferDetailRow,
      PrefetchHooks Function()
    >;
typedef $$ObservationsTableCreateCompanionBuilder =
    ObservationsCompanion Function({
      required String operationId,
      required int revision,
      required String accountId,
      required int targetMinor,
      required String targetCurrency,
      required String kind,
      Value<String?> priorObservationId,
      Value<int> rowid,
    });
typedef $$ObservationsTableUpdateCompanionBuilder =
    ObservationsCompanion Function({
      Value<String> operationId,
      Value<int> revision,
      Value<String> accountId,
      Value<int> targetMinor,
      Value<String> targetCurrency,
      Value<String> kind,
      Value<String?> priorObservationId,
      Value<int> rowid,
    });

class $$ObservationsTableFilterComposer
    extends Composer<_$LedgerDatabase, $ObservationsTable> {
  $$ObservationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetMinor => $composableBuilder(
    column: $table.targetMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetCurrency => $composableBuilder(
    column: $table.targetCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priorObservationId => $composableBuilder(
    column: $table.priorObservationId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ObservationsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $ObservationsTable> {
  $$ObservationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetMinor => $composableBuilder(
    column: $table.targetMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetCurrency => $composableBuilder(
    column: $table.targetCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priorObservationId => $composableBuilder(
    column: $table.priorObservationId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ObservationsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $ObservationsTable> {
  $$ObservationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get targetMinor => $composableBuilder(
    column: $table.targetMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetCurrency => $composableBuilder(
    column: $table.targetCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get priorObservationId => $composableBuilder(
    column: $table.priorObservationId,
    builder: (column) => column,
  );
}

class $$ObservationsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $ObservationsTable,
          ObservationRow,
          $$ObservationsTableFilterComposer,
          $$ObservationsTableOrderingComposer,
          $$ObservationsTableAnnotationComposer,
          $$ObservationsTableCreateCompanionBuilder,
          $$ObservationsTableUpdateCompanionBuilder,
          (
            ObservationRow,
            BaseReferences<
              _$LedgerDatabase,
              $ObservationsTable,
              ObservationRow
            >,
          ),
          ObservationRow,
          PrefetchHooks Function()
        > {
  $$ObservationsTableTableManager(_$LedgerDatabase db, $ObservationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ObservationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ObservationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ObservationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> operationId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> targetMinor = const Value.absent(),
                Value<String> targetCurrency = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> priorObservationId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ObservationsCompanion(
                operationId: operationId,
                revision: revision,
                accountId: accountId,
                targetMinor: targetMinor,
                targetCurrency: targetCurrency,
                kind: kind,
                priorObservationId: priorObservationId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String operationId,
                required int revision,
                required String accountId,
                required int targetMinor,
                required String targetCurrency,
                required String kind,
                Value<String?> priorObservationId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ObservationsCompanion.insert(
                operationId: operationId,
                revision: revision,
                accountId: accountId,
                targetMinor: targetMinor,
                targetCurrency: targetCurrency,
                kind: kind,
                priorObservationId: priorObservationId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ObservationsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $ObservationsTable,
      ObservationRow,
      $$ObservationsTableFilterComposer,
      $$ObservationsTableOrderingComposer,
      $$ObservationsTableAnnotationComposer,
      $$ObservationsTableCreateCompanionBuilder,
      $$ObservationsTableUpdateCompanionBuilder,
      (
        ObservationRow,
        BaseReferences<_$LedgerDatabase, $ObservationsTable, ObservationRow>,
      ),
      ObservationRow,
      PrefetchHooks Function()
    >;
typedef $$ObservationCoverageTableTableCreateCompanionBuilder =
    ObservationCoverageTableCompanion Function({
      required String operationId,
      required int revision,
      required String scope,
      required String disposition,
      required int position,
      required String coveredOperationId,
      Value<int?> pinnedRevision,
      Value<int> rowid,
    });
typedef $$ObservationCoverageTableTableUpdateCompanionBuilder =
    ObservationCoverageTableCompanion Function({
      Value<String> operationId,
      Value<int> revision,
      Value<String> scope,
      Value<String> disposition,
      Value<int> position,
      Value<String> coveredOperationId,
      Value<int?> pinnedRevision,
      Value<int> rowid,
    });

class $$ObservationCoverageTableTableFilterComposer
    extends Composer<_$LedgerDatabase, $ObservationCoverageTableTable> {
  $$ObservationCoverageTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get disposition => $composableBuilder(
    column: $table.disposition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coveredOperationId => $composableBuilder(
    column: $table.coveredOperationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pinnedRevision => $composableBuilder(
    column: $table.pinnedRevision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ObservationCoverageTableTableOrderingComposer
    extends Composer<_$LedgerDatabase, $ObservationCoverageTableTable> {
  $$ObservationCoverageTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get disposition => $composableBuilder(
    column: $table.disposition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coveredOperationId => $composableBuilder(
    column: $table.coveredOperationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pinnedRevision => $composableBuilder(
    column: $table.pinnedRevision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ObservationCoverageTableTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $ObservationCoverageTableTable> {
  $$ObservationCoverageTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get disposition => $composableBuilder(
    column: $table.disposition,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get coveredOperationId => $composableBuilder(
    column: $table.coveredOperationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pinnedRevision => $composableBuilder(
    column: $table.pinnedRevision,
    builder: (column) => column,
  );
}

class $$ObservationCoverageTableTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $ObservationCoverageTableTable,
          ObservationCoverageRow,
          $$ObservationCoverageTableTableFilterComposer,
          $$ObservationCoverageTableTableOrderingComposer,
          $$ObservationCoverageTableTableAnnotationComposer,
          $$ObservationCoverageTableTableCreateCompanionBuilder,
          $$ObservationCoverageTableTableUpdateCompanionBuilder,
          (
            ObservationCoverageRow,
            BaseReferences<
              _$LedgerDatabase,
              $ObservationCoverageTableTable,
              ObservationCoverageRow
            >,
          ),
          ObservationCoverageRow,
          PrefetchHooks Function()
        > {
  $$ObservationCoverageTableTableTableManager(
    _$LedgerDatabase db,
    $ObservationCoverageTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ObservationCoverageTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ObservationCoverageTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ObservationCoverageTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> operationId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<String> disposition = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> coveredOperationId = const Value.absent(),
                Value<int?> pinnedRevision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ObservationCoverageTableCompanion(
                operationId: operationId,
                revision: revision,
                scope: scope,
                disposition: disposition,
                position: position,
                coveredOperationId: coveredOperationId,
                pinnedRevision: pinnedRevision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String operationId,
                required int revision,
                required String scope,
                required String disposition,
                required int position,
                required String coveredOperationId,
                Value<int?> pinnedRevision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ObservationCoverageTableCompanion.insert(
                operationId: operationId,
                revision: revision,
                scope: scope,
                disposition: disposition,
                position: position,
                coveredOperationId: coveredOperationId,
                pinnedRevision: pinnedRevision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ObservationCoverageTableTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $ObservationCoverageTableTable,
      ObservationCoverageRow,
      $$ObservationCoverageTableTableFilterComposer,
      $$ObservationCoverageTableTableOrderingComposer,
      $$ObservationCoverageTableTableAnnotationComposer,
      $$ObservationCoverageTableTableCreateCompanionBuilder,
      $$ObservationCoverageTableTableUpdateCompanionBuilder,
      (
        ObservationCoverageRow,
        BaseReferences<
          _$LedgerDatabase,
          $ObservationCoverageTableTable,
          ObservationCoverageRow
        >,
      ),
      ObservationCoverageRow,
      PrefetchHooks Function()
    >;
typedef $$OwnershipEvidenceTableTableCreateCompanionBuilder =
    OwnershipEvidenceTableCompanion Function({
      required String operationId,
      required int revision,
      required String accountId,
      required int wholeMinor,
      required String wholeCurrency,
      required String shareNumerator,
      required String shareDenominator,
      required int ownedMinor,
      required String ownedCurrency,
      required String exactNumerator,
      required String exactDenominator,
      required bool wasRounded,
      Value<int> rowid,
    });
typedef $$OwnershipEvidenceTableTableUpdateCompanionBuilder =
    OwnershipEvidenceTableCompanion Function({
      Value<String> operationId,
      Value<int> revision,
      Value<String> accountId,
      Value<int> wholeMinor,
      Value<String> wholeCurrency,
      Value<String> shareNumerator,
      Value<String> shareDenominator,
      Value<int> ownedMinor,
      Value<String> ownedCurrency,
      Value<String> exactNumerator,
      Value<String> exactDenominator,
      Value<bool> wasRounded,
      Value<int> rowid,
    });

class $$OwnershipEvidenceTableTableFilterComposer
    extends Composer<_$LedgerDatabase, $OwnershipEvidenceTableTable> {
  $$OwnershipEvidenceTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wholeMinor => $composableBuilder(
    column: $table.wholeMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wholeCurrency => $composableBuilder(
    column: $table.wholeCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shareNumerator => $composableBuilder(
    column: $table.shareNumerator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shareDenominator => $composableBuilder(
    column: $table.shareDenominator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ownedMinor => $composableBuilder(
    column: $table.ownedMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownedCurrency => $composableBuilder(
    column: $table.ownedCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exactNumerator => $composableBuilder(
    column: $table.exactNumerator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exactDenominator => $composableBuilder(
    column: $table.exactDenominator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wasRounded => $composableBuilder(
    column: $table.wasRounded,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OwnershipEvidenceTableTableOrderingComposer
    extends Composer<_$LedgerDatabase, $OwnershipEvidenceTableTable> {
  $$OwnershipEvidenceTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wholeMinor => $composableBuilder(
    column: $table.wholeMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wholeCurrency => $composableBuilder(
    column: $table.wholeCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shareNumerator => $composableBuilder(
    column: $table.shareNumerator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shareDenominator => $composableBuilder(
    column: $table.shareDenominator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ownedMinor => $composableBuilder(
    column: $table.ownedMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownedCurrency => $composableBuilder(
    column: $table.ownedCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exactNumerator => $composableBuilder(
    column: $table.exactNumerator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exactDenominator => $composableBuilder(
    column: $table.exactDenominator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wasRounded => $composableBuilder(
    column: $table.wasRounded,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OwnershipEvidenceTableTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $OwnershipEvidenceTableTable> {
  $$OwnershipEvidenceTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get wholeMinor => $composableBuilder(
    column: $table.wholeMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get wholeCurrency => $composableBuilder(
    column: $table.wholeCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get shareNumerator => $composableBuilder(
    column: $table.shareNumerator,
    builder: (column) => column,
  );

  GeneratedColumn<String> get shareDenominator => $composableBuilder(
    column: $table.shareDenominator,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ownedMinor => $composableBuilder(
    column: $table.ownedMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownedCurrency => $composableBuilder(
    column: $table.ownedCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exactNumerator => $composableBuilder(
    column: $table.exactNumerator,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exactDenominator => $composableBuilder(
    column: $table.exactDenominator,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get wasRounded => $composableBuilder(
    column: $table.wasRounded,
    builder: (column) => column,
  );
}

class $$OwnershipEvidenceTableTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $OwnershipEvidenceTableTable,
          OwnershipEvidenceRow,
          $$OwnershipEvidenceTableTableFilterComposer,
          $$OwnershipEvidenceTableTableOrderingComposer,
          $$OwnershipEvidenceTableTableAnnotationComposer,
          $$OwnershipEvidenceTableTableCreateCompanionBuilder,
          $$OwnershipEvidenceTableTableUpdateCompanionBuilder,
          (
            OwnershipEvidenceRow,
            BaseReferences<
              _$LedgerDatabase,
              $OwnershipEvidenceTableTable,
              OwnershipEvidenceRow
            >,
          ),
          OwnershipEvidenceRow,
          PrefetchHooks Function()
        > {
  $$OwnershipEvidenceTableTableTableManager(
    _$LedgerDatabase db,
    $OwnershipEvidenceTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OwnershipEvidenceTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$OwnershipEvidenceTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$OwnershipEvidenceTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> operationId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> wholeMinor = const Value.absent(),
                Value<String> wholeCurrency = const Value.absent(),
                Value<String> shareNumerator = const Value.absent(),
                Value<String> shareDenominator = const Value.absent(),
                Value<int> ownedMinor = const Value.absent(),
                Value<String> ownedCurrency = const Value.absent(),
                Value<String> exactNumerator = const Value.absent(),
                Value<String> exactDenominator = const Value.absent(),
                Value<bool> wasRounded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OwnershipEvidenceTableCompanion(
                operationId: operationId,
                revision: revision,
                accountId: accountId,
                wholeMinor: wholeMinor,
                wholeCurrency: wholeCurrency,
                shareNumerator: shareNumerator,
                shareDenominator: shareDenominator,
                ownedMinor: ownedMinor,
                ownedCurrency: ownedCurrency,
                exactNumerator: exactNumerator,
                exactDenominator: exactDenominator,
                wasRounded: wasRounded,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String operationId,
                required int revision,
                required String accountId,
                required int wholeMinor,
                required String wholeCurrency,
                required String shareNumerator,
                required String shareDenominator,
                required int ownedMinor,
                required String ownedCurrency,
                required String exactNumerator,
                required String exactDenominator,
                required bool wasRounded,
                Value<int> rowid = const Value.absent(),
              }) => OwnershipEvidenceTableCompanion.insert(
                operationId: operationId,
                revision: revision,
                accountId: accountId,
                wholeMinor: wholeMinor,
                wholeCurrency: wholeCurrency,
                shareNumerator: shareNumerator,
                shareDenominator: shareDenominator,
                ownedMinor: ownedMinor,
                ownedCurrency: ownedCurrency,
                exactNumerator: exactNumerator,
                exactDenominator: exactDenominator,
                wasRounded: wasRounded,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OwnershipEvidenceTableTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $OwnershipEvidenceTableTable,
      OwnershipEvidenceRow,
      $$OwnershipEvidenceTableTableFilterComposer,
      $$OwnershipEvidenceTableTableOrderingComposer,
      $$OwnershipEvidenceTableTableAnnotationComposer,
      $$OwnershipEvidenceTableTableCreateCompanionBuilder,
      $$OwnershipEvidenceTableTableUpdateCompanionBuilder,
      (
        OwnershipEvidenceRow,
        BaseReferences<
          _$LedgerDatabase,
          $OwnershipEvidenceTableTable,
          OwnershipEvidenceRow
        >,
      ),
      OwnershipEvidenceRow,
      PrefetchHooks Function()
    >;
typedef $$SelectionRevisionsTableCreateCompanionBuilder =
    SelectionRevisionsCompanion Function({
      required String id,
      required String accountId,
      required String currency,
      required String effectiveDate,
      required String timeZoneId,
      required String dateSource,
      required String timePrecision,
      Value<int?> localTimeSeconds,
      Value<int?> utcOffsetMinutes,
      Value<int?> instantUtcMicros,
      Value<String?> interpretationCalendar,
      Value<String?> interpretationOrder,
      Value<String?> interpretationText,
      required String mode,
      Value<int?> specifiedMinor,
      Value<String?> rationale,
      Value<String?> priorRevisionId,
      required bool hasFingerprint,
      Value<String?> fingerprintCurrency,
      Value<int?> fingerprintOwnedMinor,
      Value<String?> fingerprintContributors,
      required String commandId,
      required int recordedAtUtc,
      Value<int> rowid,
    });
typedef $$SelectionRevisionsTableUpdateCompanionBuilder =
    SelectionRevisionsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<String> currency,
      Value<String> effectiveDate,
      Value<String> timeZoneId,
      Value<String> dateSource,
      Value<String> timePrecision,
      Value<int?> localTimeSeconds,
      Value<int?> utcOffsetMinutes,
      Value<int?> instantUtcMicros,
      Value<String?> interpretationCalendar,
      Value<String?> interpretationOrder,
      Value<String?> interpretationText,
      Value<String> mode,
      Value<int?> specifiedMinor,
      Value<String?> rationale,
      Value<String?> priorRevisionId,
      Value<bool> hasFingerprint,
      Value<String?> fingerprintCurrency,
      Value<int?> fingerprintOwnedMinor,
      Value<String?> fingerprintContributors,
      Value<String> commandId,
      Value<int> recordedAtUtc,
      Value<int> rowid,
    });

class $$SelectionRevisionsTableFilterComposer
    extends Composer<_$LedgerDatabase, $SelectionRevisionsTable> {
  $$SelectionRevisionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateSource => $composableBuilder(
    column: $table.dateSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timePrecision => $composableBuilder(
    column: $table.timePrecision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localTimeSeconds => $composableBuilder(
    column: $table.localTimeSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get instantUtcMicros => $composableBuilder(
    column: $table.instantUtcMicros,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get interpretationCalendar => $composableBuilder(
    column: $table.interpretationCalendar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get interpretationOrder => $composableBuilder(
    column: $table.interpretationOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get interpretationText => $composableBuilder(
    column: $table.interpretationText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get specifiedMinor => $composableBuilder(
    column: $table.specifiedMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rationale => $composableBuilder(
    column: $table.rationale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priorRevisionId => $composableBuilder(
    column: $table.priorRevisionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasFingerprint => $composableBuilder(
    column: $table.hasFingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fingerprintCurrency => $composableBuilder(
    column: $table.fingerprintCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fingerprintOwnedMinor => $composableBuilder(
    column: $table.fingerprintOwnedMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fingerprintContributors => $composableBuilder(
    column: $table.fingerprintContributors,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SelectionRevisionsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $SelectionRevisionsTable> {
  $$SelectionRevisionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateSource => $composableBuilder(
    column: $table.dateSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timePrecision => $composableBuilder(
    column: $table.timePrecision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localTimeSeconds => $composableBuilder(
    column: $table.localTimeSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get instantUtcMicros => $composableBuilder(
    column: $table.instantUtcMicros,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get interpretationCalendar => $composableBuilder(
    column: $table.interpretationCalendar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get interpretationOrder => $composableBuilder(
    column: $table.interpretationOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get interpretationText => $composableBuilder(
    column: $table.interpretationText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get specifiedMinor => $composableBuilder(
    column: $table.specifiedMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rationale => $composableBuilder(
    column: $table.rationale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priorRevisionId => $composableBuilder(
    column: $table.priorRevisionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasFingerprint => $composableBuilder(
    column: $table.hasFingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fingerprintCurrency => $composableBuilder(
    column: $table.fingerprintCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fingerprintOwnedMinor => $composableBuilder(
    column: $table.fingerprintOwnedMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fingerprintContributors => $composableBuilder(
    column: $table.fingerprintContributors,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SelectionRevisionsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $SelectionRevisionsTable> {
  $$SelectionRevisionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dateSource => $composableBuilder(
    column: $table.dateSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timePrecision => $composableBuilder(
    column: $table.timePrecision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get localTimeSeconds => $composableBuilder(
    column: $table.localTimeSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get instantUtcMicros => $composableBuilder(
    column: $table.instantUtcMicros,
    builder: (column) => column,
  );

  GeneratedColumn<String> get interpretationCalendar => $composableBuilder(
    column: $table.interpretationCalendar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get interpretationOrder => $composableBuilder(
    column: $table.interpretationOrder,
    builder: (column) => column,
  );

  GeneratedColumn<String> get interpretationText => $composableBuilder(
    column: $table.interpretationText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get specifiedMinor => $composableBuilder(
    column: $table.specifiedMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rationale =>
      $composableBuilder(column: $table.rationale, builder: (column) => column);

  GeneratedColumn<String> get priorRevisionId => $composableBuilder(
    column: $table.priorRevisionId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasFingerprint => $composableBuilder(
    column: $table.hasFingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fingerprintCurrency => $composableBuilder(
    column: $table.fingerprintCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fingerprintOwnedMinor => $composableBuilder(
    column: $table.fingerprintOwnedMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fingerprintContributors => $composableBuilder(
    column: $table.fingerprintContributors,
    builder: (column) => column,
  );

  GeneratedColumn<String> get commandId =>
      $composableBuilder(column: $table.commandId, builder: (column) => column);

  GeneratedColumn<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => column,
  );
}

class $$SelectionRevisionsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $SelectionRevisionsTable,
          SelectionRevisionRow,
          $$SelectionRevisionsTableFilterComposer,
          $$SelectionRevisionsTableOrderingComposer,
          $$SelectionRevisionsTableAnnotationComposer,
          $$SelectionRevisionsTableCreateCompanionBuilder,
          $$SelectionRevisionsTableUpdateCompanionBuilder,
          (
            SelectionRevisionRow,
            BaseReferences<
              _$LedgerDatabase,
              $SelectionRevisionsTable,
              SelectionRevisionRow
            >,
          ),
          SelectionRevisionRow,
          PrefetchHooks Function()
        > {
  $$SelectionRevisionsTableTableManager(
    _$LedgerDatabase db,
    $SelectionRevisionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SelectionRevisionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SelectionRevisionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SelectionRevisionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String> effectiveDate = const Value.absent(),
                Value<String> timeZoneId = const Value.absent(),
                Value<String> dateSource = const Value.absent(),
                Value<String> timePrecision = const Value.absent(),
                Value<int?> localTimeSeconds = const Value.absent(),
                Value<int?> utcOffsetMinutes = const Value.absent(),
                Value<int?> instantUtcMicros = const Value.absent(),
                Value<String?> interpretationCalendar = const Value.absent(),
                Value<String?> interpretationOrder = const Value.absent(),
                Value<String?> interpretationText = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<int?> specifiedMinor = const Value.absent(),
                Value<String?> rationale = const Value.absent(),
                Value<String?> priorRevisionId = const Value.absent(),
                Value<bool> hasFingerprint = const Value.absent(),
                Value<String?> fingerprintCurrency = const Value.absent(),
                Value<int?> fingerprintOwnedMinor = const Value.absent(),
                Value<String?> fingerprintContributors = const Value.absent(),
                Value<String> commandId = const Value.absent(),
                Value<int> recordedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SelectionRevisionsCompanion(
                id: id,
                accountId: accountId,
                currency: currency,
                effectiveDate: effectiveDate,
                timeZoneId: timeZoneId,
                dateSource: dateSource,
                timePrecision: timePrecision,
                localTimeSeconds: localTimeSeconds,
                utcOffsetMinutes: utcOffsetMinutes,
                instantUtcMicros: instantUtcMicros,
                interpretationCalendar: interpretationCalendar,
                interpretationOrder: interpretationOrder,
                interpretationText: interpretationText,
                mode: mode,
                specifiedMinor: specifiedMinor,
                rationale: rationale,
                priorRevisionId: priorRevisionId,
                hasFingerprint: hasFingerprint,
                fingerprintCurrency: fingerprintCurrency,
                fingerprintOwnedMinor: fingerprintOwnedMinor,
                fingerprintContributors: fingerprintContributors,
                commandId: commandId,
                recordedAtUtc: recordedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String currency,
                required String effectiveDate,
                required String timeZoneId,
                required String dateSource,
                required String timePrecision,
                Value<int?> localTimeSeconds = const Value.absent(),
                Value<int?> utcOffsetMinutes = const Value.absent(),
                Value<int?> instantUtcMicros = const Value.absent(),
                Value<String?> interpretationCalendar = const Value.absent(),
                Value<String?> interpretationOrder = const Value.absent(),
                Value<String?> interpretationText = const Value.absent(),
                required String mode,
                Value<int?> specifiedMinor = const Value.absent(),
                Value<String?> rationale = const Value.absent(),
                Value<String?> priorRevisionId = const Value.absent(),
                required bool hasFingerprint,
                Value<String?> fingerprintCurrency = const Value.absent(),
                Value<int?> fingerprintOwnedMinor = const Value.absent(),
                Value<String?> fingerprintContributors = const Value.absent(),
                required String commandId,
                required int recordedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => SelectionRevisionsCompanion.insert(
                id: id,
                accountId: accountId,
                currency: currency,
                effectiveDate: effectiveDate,
                timeZoneId: timeZoneId,
                dateSource: dateSource,
                timePrecision: timePrecision,
                localTimeSeconds: localTimeSeconds,
                utcOffsetMinutes: utcOffsetMinutes,
                instantUtcMicros: instantUtcMicros,
                interpretationCalendar: interpretationCalendar,
                interpretationOrder: interpretationOrder,
                interpretationText: interpretationText,
                mode: mode,
                specifiedMinor: specifiedMinor,
                rationale: rationale,
                priorRevisionId: priorRevisionId,
                hasFingerprint: hasFingerprint,
                fingerprintCurrency: fingerprintCurrency,
                fingerprintOwnedMinor: fingerprintOwnedMinor,
                fingerprintContributors: fingerprintContributors,
                commandId: commandId,
                recordedAtUtc: recordedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SelectionRevisionsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $SelectionRevisionsTable,
      SelectionRevisionRow,
      $$SelectionRevisionsTableFilterComposer,
      $$SelectionRevisionsTableOrderingComposer,
      $$SelectionRevisionsTableAnnotationComposer,
      $$SelectionRevisionsTableCreateCompanionBuilder,
      $$SelectionRevisionsTableUpdateCompanionBuilder,
      (
        SelectionRevisionRow,
        BaseReferences<
          _$LedgerDatabase,
          $SelectionRevisionsTable,
          SelectionRevisionRow
        >,
      ),
      SelectionRevisionRow,
      PrefetchHooks Function()
    >;
typedef $$AggregationGroupsTableCreateCompanionBuilder =
    AggregationGroupsCompanion Function({
      required String id,
      required String commandId,
      required int recordedAtUtc,
      Value<int> rowid,
    });
typedef $$AggregationGroupsTableUpdateCompanionBuilder =
    AggregationGroupsCompanion Function({
      Value<String> id,
      Value<String> commandId,
      Value<int> recordedAtUtc,
      Value<int> rowid,
    });

class $$AggregationGroupsTableFilterComposer
    extends Composer<_$LedgerDatabase, $AggregationGroupsTable> {
  $$AggregationGroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AggregationGroupsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $AggregationGroupsTable> {
  $$AggregationGroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AggregationGroupsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $AggregationGroupsTable> {
  $$AggregationGroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get commandId =>
      $composableBuilder(column: $table.commandId, builder: (column) => column);

  GeneratedColumn<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => column,
  );
}

class $$AggregationGroupsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $AggregationGroupsTable,
          AggregationGroupRow,
          $$AggregationGroupsTableFilterComposer,
          $$AggregationGroupsTableOrderingComposer,
          $$AggregationGroupsTableAnnotationComposer,
          $$AggregationGroupsTableCreateCompanionBuilder,
          $$AggregationGroupsTableUpdateCompanionBuilder,
          (
            AggregationGroupRow,
            BaseReferences<
              _$LedgerDatabase,
              $AggregationGroupsTable,
              AggregationGroupRow
            >,
          ),
          AggregationGroupRow,
          PrefetchHooks Function()
        > {
  $$AggregationGroupsTableTableManager(
    _$LedgerDatabase db,
    $AggregationGroupsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AggregationGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AggregationGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AggregationGroupsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> commandId = const Value.absent(),
                Value<int> recordedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AggregationGroupsCompanion(
                id: id,
                commandId: commandId,
                recordedAtUtc: recordedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String commandId,
                required int recordedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => AggregationGroupsCompanion.insert(
                id: id,
                commandId: commandId,
                recordedAtUtc: recordedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AggregationGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $AggregationGroupsTable,
      AggregationGroupRow,
      $$AggregationGroupsTableFilterComposer,
      $$AggregationGroupsTableOrderingComposer,
      $$AggregationGroupsTableAnnotationComposer,
      $$AggregationGroupsTableCreateCompanionBuilder,
      $$AggregationGroupsTableUpdateCompanionBuilder,
      (
        AggregationGroupRow,
        BaseReferences<
          _$LedgerDatabase,
          $AggregationGroupsTable,
          AggregationGroupRow
        >,
      ),
      AggregationGroupRow,
      PrefetchHooks Function()
    >;
typedef $$AggregationMembersTableCreateCompanionBuilder =
    AggregationMembersCompanion Function({
      required String groupId,
      required String accountId,
      required String role,
      required int position,
      Value<int> rowid,
    });
typedef $$AggregationMembersTableUpdateCompanionBuilder =
    AggregationMembersCompanion Function({
      Value<String> groupId,
      Value<String> accountId,
      Value<String> role,
      Value<int> position,
      Value<int> rowid,
    });

class $$AggregationMembersTableFilterComposer
    extends Composer<_$LedgerDatabase, $AggregationMembersTable> {
  $$AggregationMembersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AggregationMembersTableOrderingComposer
    extends Composer<_$LedgerDatabase, $AggregationMembersTable> {
  $$AggregationMembersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AggregationMembersTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $AggregationMembersTable> {
  $$AggregationMembersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$AggregationMembersTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $AggregationMembersTable,
          AggregationMemberRow,
          $$AggregationMembersTableFilterComposer,
          $$AggregationMembersTableOrderingComposer,
          $$AggregationMembersTableAnnotationComposer,
          $$AggregationMembersTableCreateCompanionBuilder,
          $$AggregationMembersTableUpdateCompanionBuilder,
          (
            AggregationMemberRow,
            BaseReferences<
              _$LedgerDatabase,
              $AggregationMembersTable,
              AggregationMemberRow
            >,
          ),
          AggregationMemberRow,
          PrefetchHooks Function()
        > {
  $$AggregationMembersTableTableManager(
    _$LedgerDatabase db,
    $AggregationMembersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AggregationMembersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AggregationMembersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AggregationMembersTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> groupId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AggregationMembersCompanion(
                groupId: groupId,
                accountId: accountId,
                role: role,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String groupId,
                required String accountId,
                required String role,
                required int position,
                Value<int> rowid = const Value.absent(),
              }) => AggregationMembersCompanion.insert(
                groupId: groupId,
                accountId: accountId,
                role: role,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AggregationMembersTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $AggregationMembersTable,
      AggregationMemberRow,
      $$AggregationMembersTableFilterComposer,
      $$AggregationMembersTableOrderingComposer,
      $$AggregationMembersTableAnnotationComposer,
      $$AggregationMembersTableCreateCompanionBuilder,
      $$AggregationMembersTableUpdateCompanionBuilder,
      (
        AggregationMemberRow,
        BaseReferences<
          _$LedgerDatabase,
          $AggregationMembersTable,
          AggregationMemberRow
        >,
      ),
      AggregationMemberRow,
      PrefetchHooks Function()
    >;
typedef $$AggregationRevisionsTableCreateCompanionBuilder =
    AggregationRevisionsCompanion Function({
      required String id,
      required String groupId,
      required String effectiveDate,
      required String representation,
      Value<String?> priorRevisionId,
      Value<String?> reason,
      Value<int?> reconciledMinor,
      Value<String?> reconciledCurrency,
      Value<String?> adjustmentAccountId,
      Value<int?> adjustmentMinor,
      Value<String?> adjustmentCurrency,
      Value<String?> adjustmentReason,
      Value<String?> adjustmentOperationId,
      Value<String?> supersedesId,
      required String reviewStatus,
      required String commandId,
      required int recordedAtUtc,
      Value<int> rowid,
    });
typedef $$AggregationRevisionsTableUpdateCompanionBuilder =
    AggregationRevisionsCompanion Function({
      Value<String> id,
      Value<String> groupId,
      Value<String> effectiveDate,
      Value<String> representation,
      Value<String?> priorRevisionId,
      Value<String?> reason,
      Value<int?> reconciledMinor,
      Value<String?> reconciledCurrency,
      Value<String?> adjustmentAccountId,
      Value<int?> adjustmentMinor,
      Value<String?> adjustmentCurrency,
      Value<String?> adjustmentReason,
      Value<String?> adjustmentOperationId,
      Value<String?> supersedesId,
      Value<String> reviewStatus,
      Value<String> commandId,
      Value<int> recordedAtUtc,
      Value<int> rowid,
    });

class $$AggregationRevisionsTableFilterComposer
    extends Composer<_$LedgerDatabase, $AggregationRevisionsTable> {
  $$AggregationRevisionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get representation => $composableBuilder(
    column: $table.representation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priorRevisionId => $composableBuilder(
    column: $table.priorRevisionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reconciledMinor => $composableBuilder(
    column: $table.reconciledMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reconciledCurrency => $composableBuilder(
    column: $table.reconciledCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adjustmentAccountId => $composableBuilder(
    column: $table.adjustmentAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get adjustmentMinor => $composableBuilder(
    column: $table.adjustmentMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adjustmentCurrency => $composableBuilder(
    column: $table.adjustmentCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adjustmentReason => $composableBuilder(
    column: $table.adjustmentReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adjustmentOperationId => $composableBuilder(
    column: $table.adjustmentOperationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get supersedesId => $composableBuilder(
    column: $table.supersedesId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reviewStatus => $composableBuilder(
    column: $table.reviewStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AggregationRevisionsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $AggregationRevisionsTable> {
  $$AggregationRevisionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get representation => $composableBuilder(
    column: $table.representation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priorRevisionId => $composableBuilder(
    column: $table.priorRevisionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reconciledMinor => $composableBuilder(
    column: $table.reconciledMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reconciledCurrency => $composableBuilder(
    column: $table.reconciledCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adjustmentAccountId => $composableBuilder(
    column: $table.adjustmentAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get adjustmentMinor => $composableBuilder(
    column: $table.adjustmentMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adjustmentCurrency => $composableBuilder(
    column: $table.adjustmentCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adjustmentReason => $composableBuilder(
    column: $table.adjustmentReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adjustmentOperationId => $composableBuilder(
    column: $table.adjustmentOperationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get supersedesId => $composableBuilder(
    column: $table.supersedesId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewStatus => $composableBuilder(
    column: $table.reviewStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AggregationRevisionsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $AggregationRevisionsTable> {
  $$AggregationRevisionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get representation => $composableBuilder(
    column: $table.representation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get priorRevisionId => $composableBuilder(
    column: $table.priorRevisionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<int> get reconciledMinor => $composableBuilder(
    column: $table.reconciledMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reconciledCurrency => $composableBuilder(
    column: $table.reconciledCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get adjustmentAccountId => $composableBuilder(
    column: $table.adjustmentAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get adjustmentMinor => $composableBuilder(
    column: $table.adjustmentMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get adjustmentCurrency => $composableBuilder(
    column: $table.adjustmentCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get adjustmentReason => $composableBuilder(
    column: $table.adjustmentReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get adjustmentOperationId => $composableBuilder(
    column: $table.adjustmentOperationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get supersedesId => $composableBuilder(
    column: $table.supersedesId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reviewStatus => $composableBuilder(
    column: $table.reviewStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get commandId =>
      $composableBuilder(column: $table.commandId, builder: (column) => column);

  GeneratedColumn<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => column,
  );
}

class $$AggregationRevisionsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $AggregationRevisionsTable,
          AggregationRevisionRow,
          $$AggregationRevisionsTableFilterComposer,
          $$AggregationRevisionsTableOrderingComposer,
          $$AggregationRevisionsTableAnnotationComposer,
          $$AggregationRevisionsTableCreateCompanionBuilder,
          $$AggregationRevisionsTableUpdateCompanionBuilder,
          (
            AggregationRevisionRow,
            BaseReferences<
              _$LedgerDatabase,
              $AggregationRevisionsTable,
              AggregationRevisionRow
            >,
          ),
          AggregationRevisionRow,
          PrefetchHooks Function()
        > {
  $$AggregationRevisionsTableTableManager(
    _$LedgerDatabase db,
    $AggregationRevisionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AggregationRevisionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AggregationRevisionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$AggregationRevisionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<String> effectiveDate = const Value.absent(),
                Value<String> representation = const Value.absent(),
                Value<String?> priorRevisionId = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int?> reconciledMinor = const Value.absent(),
                Value<String?> reconciledCurrency = const Value.absent(),
                Value<String?> adjustmentAccountId = const Value.absent(),
                Value<int?> adjustmentMinor = const Value.absent(),
                Value<String?> adjustmentCurrency = const Value.absent(),
                Value<String?> adjustmentReason = const Value.absent(),
                Value<String?> adjustmentOperationId = const Value.absent(),
                Value<String?> supersedesId = const Value.absent(),
                Value<String> reviewStatus = const Value.absent(),
                Value<String> commandId = const Value.absent(),
                Value<int> recordedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AggregationRevisionsCompanion(
                id: id,
                groupId: groupId,
                effectiveDate: effectiveDate,
                representation: representation,
                priorRevisionId: priorRevisionId,
                reason: reason,
                reconciledMinor: reconciledMinor,
                reconciledCurrency: reconciledCurrency,
                adjustmentAccountId: adjustmentAccountId,
                adjustmentMinor: adjustmentMinor,
                adjustmentCurrency: adjustmentCurrency,
                adjustmentReason: adjustmentReason,
                adjustmentOperationId: adjustmentOperationId,
                supersedesId: supersedesId,
                reviewStatus: reviewStatus,
                commandId: commandId,
                recordedAtUtc: recordedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String groupId,
                required String effectiveDate,
                required String representation,
                Value<String?> priorRevisionId = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int?> reconciledMinor = const Value.absent(),
                Value<String?> reconciledCurrency = const Value.absent(),
                Value<String?> adjustmentAccountId = const Value.absent(),
                Value<int?> adjustmentMinor = const Value.absent(),
                Value<String?> adjustmentCurrency = const Value.absent(),
                Value<String?> adjustmentReason = const Value.absent(),
                Value<String?> adjustmentOperationId = const Value.absent(),
                Value<String?> supersedesId = const Value.absent(),
                required String reviewStatus,
                required String commandId,
                required int recordedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => AggregationRevisionsCompanion.insert(
                id: id,
                groupId: groupId,
                effectiveDate: effectiveDate,
                representation: representation,
                priorRevisionId: priorRevisionId,
                reason: reason,
                reconciledMinor: reconciledMinor,
                reconciledCurrency: reconciledCurrency,
                adjustmentAccountId: adjustmentAccountId,
                adjustmentMinor: adjustmentMinor,
                adjustmentCurrency: adjustmentCurrency,
                adjustmentReason: adjustmentReason,
                adjustmentOperationId: adjustmentOperationId,
                supersedesId: supersedesId,
                reviewStatus: reviewStatus,
                commandId: commandId,
                recordedAtUtc: recordedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AggregationRevisionsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $AggregationRevisionsTable,
      AggregationRevisionRow,
      $$AggregationRevisionsTableFilterComposer,
      $$AggregationRevisionsTableOrderingComposer,
      $$AggregationRevisionsTableAnnotationComposer,
      $$AggregationRevisionsTableCreateCompanionBuilder,
      $$AggregationRevisionsTableUpdateCompanionBuilder,
      (
        AggregationRevisionRow,
        BaseReferences<
          _$LedgerDatabase,
          $AggregationRevisionsTable,
          AggregationRevisionRow
        >,
      ),
      AggregationRevisionRow,
      PrefetchHooks Function()
    >;
typedef $$FxEvidenceRetirementsTableCreateCompanionBuilder =
    FxEvidenceRetirementsCompanion Function({
      required String evidenceId,
      required String reason,
      required int recordedAtUtc,
      required int ledgerRevision,
      Value<int> rowid,
    });
typedef $$FxEvidenceRetirementsTableUpdateCompanionBuilder =
    FxEvidenceRetirementsCompanion Function({
      Value<String> evidenceId,
      Value<String> reason,
      Value<int> recordedAtUtc,
      Value<int> ledgerRevision,
      Value<int> rowid,
    });

class $$FxEvidenceRetirementsTableFilterComposer
    extends Composer<_$LedgerDatabase, $FxEvidenceRetirementsTable> {
  $$FxEvidenceRetirementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get evidenceId => $composableBuilder(
    column: $table.evidenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ledgerRevision => $composableBuilder(
    column: $table.ledgerRevision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FxEvidenceRetirementsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $FxEvidenceRetirementsTable> {
  $$FxEvidenceRetirementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get evidenceId => $composableBuilder(
    column: $table.evidenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ledgerRevision => $composableBuilder(
    column: $table.ledgerRevision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FxEvidenceRetirementsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $FxEvidenceRetirementsTable> {
  $$FxEvidenceRetirementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get evidenceId => $composableBuilder(
    column: $table.evidenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<int> get recordedAtUtc => $composableBuilder(
    column: $table.recordedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ledgerRevision => $composableBuilder(
    column: $table.ledgerRevision,
    builder: (column) => column,
  );
}

class $$FxEvidenceRetirementsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $FxEvidenceRetirementsTable,
          FxRetirementRow,
          $$FxEvidenceRetirementsTableFilterComposer,
          $$FxEvidenceRetirementsTableOrderingComposer,
          $$FxEvidenceRetirementsTableAnnotationComposer,
          $$FxEvidenceRetirementsTableCreateCompanionBuilder,
          $$FxEvidenceRetirementsTableUpdateCompanionBuilder,
          (
            FxRetirementRow,
            BaseReferences<
              _$LedgerDatabase,
              $FxEvidenceRetirementsTable,
              FxRetirementRow
            >,
          ),
          FxRetirementRow,
          PrefetchHooks Function()
        > {
  $$FxEvidenceRetirementsTableTableManager(
    _$LedgerDatabase db,
    $FxEvidenceRetirementsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FxEvidenceRetirementsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$FxEvidenceRetirementsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$FxEvidenceRetirementsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> evidenceId = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<int> recordedAtUtc = const Value.absent(),
                Value<int> ledgerRevision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FxEvidenceRetirementsCompanion(
                evidenceId: evidenceId,
                reason: reason,
                recordedAtUtc: recordedAtUtc,
                ledgerRevision: ledgerRevision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String evidenceId,
                required String reason,
                required int recordedAtUtc,
                required int ledgerRevision,
                Value<int> rowid = const Value.absent(),
              }) => FxEvidenceRetirementsCompanion.insert(
                evidenceId: evidenceId,
                reason: reason,
                recordedAtUtc: recordedAtUtc,
                ledgerRevision: ledgerRevision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FxEvidenceRetirementsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $FxEvidenceRetirementsTable,
      FxRetirementRow,
      $$FxEvidenceRetirementsTableFilterComposer,
      $$FxEvidenceRetirementsTableOrderingComposer,
      $$FxEvidenceRetirementsTableAnnotationComposer,
      $$FxEvidenceRetirementsTableCreateCompanionBuilder,
      $$FxEvidenceRetirementsTableUpdateCompanionBuilder,
      (
        FxRetirementRow,
        BaseReferences<
          _$LedgerDatabase,
          $FxEvidenceRetirementsTable,
          FxRetirementRow
        >,
      ),
      FxRetirementRow,
      PrefetchHooks Function()
    >;
typedef $$TemplatesTableCreateCompanionBuilder = TemplatesCompanion Function({
  required String id,
  required String name,
  required String type,
  Value<String?> accountId,
  Value<int?> amountMinor,
  Value<String?> amountCurrency,
  Value<String?> categoryId,
  Value<String?> note,
  Value<int?> recurrenceDay,
  Value<String?> recurrenceStartsOn,
  Value<String?> recurrenceEndsOn,
  required bool archived,
  required int updatedAtUtc,
  Value<int> rowid,
});
typedef $$TemplatesTableUpdateCompanionBuilder = TemplatesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> type,
  Value<String?> accountId,
  Value<int?> amountMinor,
  Value<String?> amountCurrency,
  Value<String?> categoryId,
  Value<String?> note,
  Value<int?> recurrenceDay,
  Value<String?> recurrenceStartsOn,
  Value<String?> recurrenceEndsOn,
  Value<bool> archived,
  Value<int> updatedAtUtc,
  Value<int> rowid,
});

class $$TemplatesTableFilterComposer
    extends Composer<_$LedgerDatabase, $TemplatesTable> {
  $$TemplatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get amountCurrency => $composableBuilder(
    column: $table.amountCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recurrenceDay => $composableBuilder(
    column: $table.recurrenceDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceStartsOn => $composableBuilder(
    column: $table.recurrenceStartsOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceEndsOn => $composableBuilder(
    column: $table.recurrenceEndsOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TemplatesTableOrderingComposer
    extends Composer<_$LedgerDatabase, $TemplatesTable> {
  $$TemplatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get amountCurrency => $composableBuilder(
    column: $table.amountCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recurrenceDay => $composableBuilder(
    column: $table.recurrenceDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceStartsOn => $composableBuilder(
    column: $table.recurrenceStartsOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceEndsOn => $composableBuilder(
    column: $table.recurrenceEndsOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TemplatesTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $TemplatesTable> {
  $$TemplatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get amountCurrency => $composableBuilder(
    column: $table.amountCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get recurrenceDay => $composableBuilder(
    column: $table.recurrenceDay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurrenceStartsOn => $composableBuilder(
    column: $table.recurrenceStartsOn,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurrenceEndsOn => $composableBuilder(
    column: $table.recurrenceEndsOn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<int> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => column,
  );
}

class $$TemplatesTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $TemplatesTable,
          TemplateRow,
          $$TemplatesTableFilterComposer,
          $$TemplatesTableOrderingComposer,
          $$TemplatesTableAnnotationComposer,
          $$TemplatesTableCreateCompanionBuilder,
          $$TemplatesTableUpdateCompanionBuilder,
          (
            TemplateRow,
            BaseReferences<_$LedgerDatabase, $TemplatesTable, TemplateRow>,
          ),
          TemplateRow,
          PrefetchHooks Function()
        > {
  $$TemplatesTableTableManager(_$LedgerDatabase db, $TemplatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TemplatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TemplatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TemplatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<int?> amountMinor = const Value.absent(),
                Value<String?> amountCurrency = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> recurrenceDay = const Value.absent(),
                Value<String?> recurrenceStartsOn = const Value.absent(),
                Value<String?> recurrenceEndsOn = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> updatedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplatesCompanion(
                id: id,
                name: name,
                type: type,
                accountId: accountId,
                amountMinor: amountMinor,
                amountCurrency: amountCurrency,
                categoryId: categoryId,
                note: note,
                recurrenceDay: recurrenceDay,
                recurrenceStartsOn: recurrenceStartsOn,
                recurrenceEndsOn: recurrenceEndsOn,
                archived: archived,
                updatedAtUtc: updatedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String type,
                Value<String?> accountId = const Value.absent(),
                Value<int?> amountMinor = const Value.absent(),
                Value<String?> amountCurrency = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> recurrenceDay = const Value.absent(),
                Value<String?> recurrenceStartsOn = const Value.absent(),
                Value<String?> recurrenceEndsOn = const Value.absent(),
                required bool archived,
                required int updatedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => TemplatesCompanion.insert(
                id: id,
                name: name,
                type: type,
                accountId: accountId,
                amountMinor: amountMinor,
                amountCurrency: amountCurrency,
                categoryId: categoryId,
                note: note,
                recurrenceDay: recurrenceDay,
                recurrenceStartsOn: recurrenceStartsOn,
                recurrenceEndsOn: recurrenceEndsOn,
                archived: archived,
                updatedAtUtc: updatedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TemplatesTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $TemplatesTable,
      TemplateRow,
      $$TemplatesTableFilterComposer,
      $$TemplatesTableOrderingComposer,
      $$TemplatesTableAnnotationComposer,
      $$TemplatesTableCreateCompanionBuilder,
      $$TemplatesTableUpdateCompanionBuilder,
      (
        TemplateRow,
        BaseReferences<_$LedgerDatabase, $TemplatesTable, TemplateRow>,
      ),
      TemplateRow,
      PrefetchHooks Function()
    >;
typedef $$DraftsTableCreateCompanionBuilder = DraftsCompanion Function({
  required String id,
  required String commandId,
  required String kind,
  required int formatVersion,
  required String body,
  required String missingFields,
  required String reviewCodes,
  Value<String?> templateId,
  Value<String?> occurrenceId,
  required int createdAtUtc,
  required int updatedAtUtc,
  Value<int> rowid,
});
typedef $$DraftsTableUpdateCompanionBuilder = DraftsCompanion Function({
  Value<String> id,
  Value<String> commandId,
  Value<String> kind,
  Value<int> formatVersion,
  Value<String> body,
  Value<String> missingFields,
  Value<String> reviewCodes,
  Value<String?> templateId,
  Value<String?> occurrenceId,
  Value<int> createdAtUtc,
  Value<int> updatedAtUtc,
  Value<int> rowid,
});

class $$DraftsTableFilterComposer
    extends Composer<_$LedgerDatabase, $DraftsTable> {
  $$DraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get formatVersion => $composableBuilder(
    column: $table.formatVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get missingFields => $composableBuilder(
    column: $table.missingFields,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reviewCodes => $composableBuilder(
    column: $table.reviewCodes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DraftsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $DraftsTable> {
  $$DraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get formatVersion => $composableBuilder(
    column: $table.formatVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get missingFields => $composableBuilder(
    column: $table.missingFields,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewCodes => $composableBuilder(
    column: $table.reviewCodes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DraftsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $DraftsTable> {
  $$DraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get commandId =>
      $composableBuilder(column: $table.commandId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get formatVersion => $composableBuilder(
    column: $table.formatVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get missingFields => $composableBuilder(
    column: $table.missingFields,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reviewCodes => $composableBuilder(
    column: $table.reviewCodes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => column,
  );
}

class $$DraftsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $DraftsTable,
          DraftRow,
          $$DraftsTableFilterComposer,
          $$DraftsTableOrderingComposer,
          $$DraftsTableAnnotationComposer,
          $$DraftsTableCreateCompanionBuilder,
          $$DraftsTableUpdateCompanionBuilder,
          (DraftRow, BaseReferences<_$LedgerDatabase, $DraftsTable, DraftRow>),
          DraftRow,
          PrefetchHooks Function()
        > {
  $$DraftsTableTableManager(_$LedgerDatabase db, $DraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> commandId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> formatVersion = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> missingFields = const Value.absent(),
                Value<String> reviewCodes = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<String?> occurrenceId = const Value.absent(),
                Value<int> createdAtUtc = const Value.absent(),
                Value<int> updatedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftsCompanion(
                id: id,
                commandId: commandId,
                kind: kind,
                formatVersion: formatVersion,
                body: body,
                missingFields: missingFields,
                reviewCodes: reviewCodes,
                templateId: templateId,
                occurrenceId: occurrenceId,
                createdAtUtc: createdAtUtc,
                updatedAtUtc: updatedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String commandId,
                required String kind,
                required int formatVersion,
                required String body,
                required String missingFields,
                required String reviewCodes,
                Value<String?> templateId = const Value.absent(),
                Value<String?> occurrenceId = const Value.absent(),
                required int createdAtUtc,
                required int updatedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => DraftsCompanion.insert(
                id: id,
                commandId: commandId,
                kind: kind,
                formatVersion: formatVersion,
                body: body,
                missingFields: missingFields,
                reviewCodes: reviewCodes,
                templateId: templateId,
                occurrenceId: occurrenceId,
                createdAtUtc: createdAtUtc,
                updatedAtUtc: updatedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $DraftsTable,
      DraftRow,
      $$DraftsTableFilterComposer,
      $$DraftsTableOrderingComposer,
      $$DraftsTableAnnotationComposer,
      $$DraftsTableCreateCompanionBuilder,
      $$DraftsTableUpdateCompanionBuilder,
      (DraftRow, BaseReferences<_$LedgerDatabase, $DraftsTable, DraftRow>),
      DraftRow,
      PrefetchHooks Function()
    >;
typedef $$TemplateOccurrencesTableCreateCompanionBuilder =
    TemplateOccurrencesCompanion Function({
      required String occurrenceId,
      required String templateId,
      required String state,
      required int handledAtUtc,
      Value<int> rowid,
    });
typedef $$TemplateOccurrencesTableUpdateCompanionBuilder =
    TemplateOccurrencesCompanion Function({
      Value<String> occurrenceId,
      Value<String> templateId,
      Value<String> state,
      Value<int> handledAtUtc,
      Value<int> rowid,
    });

class $$TemplateOccurrencesTableFilterComposer
    extends Composer<_$LedgerDatabase, $TemplateOccurrencesTable> {
  $$TemplateOccurrencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get handledAtUtc => $composableBuilder(
    column: $table.handledAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TemplateOccurrencesTableOrderingComposer
    extends Composer<_$LedgerDatabase, $TemplateOccurrencesTable> {
  $$TemplateOccurrencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get handledAtUtc => $composableBuilder(
    column: $table.handledAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TemplateOccurrencesTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $TemplateOccurrencesTable> {
  $$TemplateOccurrencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get handledAtUtc => $composableBuilder(
    column: $table.handledAtUtc,
    builder: (column) => column,
  );
}

class $$TemplateOccurrencesTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $TemplateOccurrencesTable,
          TemplateOccurrenceRow,
          $$TemplateOccurrencesTableFilterComposer,
          $$TemplateOccurrencesTableOrderingComposer,
          $$TemplateOccurrencesTableAnnotationComposer,
          $$TemplateOccurrencesTableCreateCompanionBuilder,
          $$TemplateOccurrencesTableUpdateCompanionBuilder,
          (
            TemplateOccurrenceRow,
            BaseReferences<
              _$LedgerDatabase,
              $TemplateOccurrencesTable,
              TemplateOccurrenceRow
            >,
          ),
          TemplateOccurrenceRow,
          PrefetchHooks Function()
        > {
  $$TemplateOccurrencesTableTableManager(
    _$LedgerDatabase db,
    $TemplateOccurrencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TemplateOccurrencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TemplateOccurrencesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$TemplateOccurrencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> occurrenceId = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> handledAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplateOccurrencesCompanion(
                occurrenceId: occurrenceId,
                templateId: templateId,
                state: state,
                handledAtUtc: handledAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String occurrenceId,
                required String templateId,
                required String state,
                required int handledAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => TemplateOccurrencesCompanion.insert(
                occurrenceId: occurrenceId,
                templateId: templateId,
                state: state,
                handledAtUtc: handledAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TemplateOccurrencesTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $TemplateOccurrencesTable,
      TemplateOccurrenceRow,
      $$TemplateOccurrencesTableFilterComposer,
      $$TemplateOccurrencesTableOrderingComposer,
      $$TemplateOccurrencesTableAnnotationComposer,
      $$TemplateOccurrencesTableCreateCompanionBuilder,
      $$TemplateOccurrencesTableUpdateCompanionBuilder,
      (
        TemplateOccurrenceRow,
        BaseReferences<
          _$LedgerDatabase,
          $TemplateOccurrencesTable,
          TemplateOccurrenceRow
        >,
      ),
      TemplateOccurrenceRow,
      PrefetchHooks Function()
    >;
typedef $$ReceiptOperationsTableCreateCompanionBuilder =
    ReceiptOperationsCompanion Function({
      required String commandId,
      required int position,
      required String operationId,
      Value<int> rowid,
    });
typedef $$ReceiptOperationsTableUpdateCompanionBuilder =
    ReceiptOperationsCompanion Function({
      Value<String> commandId,
      Value<int> position,
      Value<String> operationId,
      Value<int> rowid,
    });

class $$ReceiptOperationsTableFilterComposer
    extends Composer<_$LedgerDatabase, $ReceiptOperationsTable> {
  $$ReceiptOperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReceiptOperationsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $ReceiptOperationsTable> {
  $$ReceiptOperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get commandId => $composableBuilder(
    column: $table.commandId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReceiptOperationsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $ReceiptOperationsTable> {
  $$ReceiptOperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get commandId =>
      $composableBuilder(column: $table.commandId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );
}

class $$ReceiptOperationsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $ReceiptOperationsTable,
          ReceiptOperationRow,
          $$ReceiptOperationsTableFilterComposer,
          $$ReceiptOperationsTableOrderingComposer,
          $$ReceiptOperationsTableAnnotationComposer,
          $$ReceiptOperationsTableCreateCompanionBuilder,
          $$ReceiptOperationsTableUpdateCompanionBuilder,
          (
            ReceiptOperationRow,
            BaseReferences<
              _$LedgerDatabase,
              $ReceiptOperationsTable,
              ReceiptOperationRow
            >,
          ),
          ReceiptOperationRow,
          PrefetchHooks Function()
        > {
  $$ReceiptOperationsTableTableManager(
    _$LedgerDatabase db,
    $ReceiptOperationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReceiptOperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReceiptOperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReceiptOperationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> commandId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> operationId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReceiptOperationsCompanion(
                commandId: commandId,
                position: position,
                operationId: operationId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String commandId,
                required int position,
                required String operationId,
                Value<int> rowid = const Value.absent(),
              }) => ReceiptOperationsCompanion.insert(
                commandId: commandId,
                position: position,
                operationId: operationId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReceiptOperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $ReceiptOperationsTable,
      ReceiptOperationRow,
      $$ReceiptOperationsTableFilterComposer,
      $$ReceiptOperationsTableOrderingComposer,
      $$ReceiptOperationsTableAnnotationComposer,
      $$ReceiptOperationsTableCreateCompanionBuilder,
      $$ReceiptOperationsTableUpdateCompanionBuilder,
      (
        ReceiptOperationRow,
        BaseReferences<
          _$LedgerDatabase,
          $ReceiptOperationsTable,
          ReceiptOperationRow
        >,
      ),
      ReceiptOperationRow,
      PrefetchHooks Function()
    >;
typedef $$BalanceProjectionTableCreateCompanionBuilder =
    BalanceProjectionCompanion Function({
      required String accountId,
      required String asOf,
      required int inputRevision,
      required bool stale,
      required bool known,
      Value<int?> balanceMinor,
      Value<String?> balanceCurrency,
      Value<String?> unknownReason,
      Value<int> rowid,
    });
typedef $$BalanceProjectionTableUpdateCompanionBuilder =
    BalanceProjectionCompanion Function({
      Value<String> accountId,
      Value<String> asOf,
      Value<int> inputRevision,
      Value<bool> stale,
      Value<bool> known,
      Value<int?> balanceMinor,
      Value<String?> balanceCurrency,
      Value<String?> unknownReason,
      Value<int> rowid,
    });

class $$BalanceProjectionTableFilterComposer
    extends Composer<_$LedgerDatabase, $BalanceProjectionTable> {
  $$BalanceProjectionTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get inputRevision => $composableBuilder(
    column: $table.inputRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get stale => $composableBuilder(
    column: $table.stale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get known => $composableBuilder(
    column: $table.known,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get balanceMinor => $composableBuilder(
    column: $table.balanceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get balanceCurrency => $composableBuilder(
    column: $table.balanceCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unknownReason => $composableBuilder(
    column: $table.unknownReason,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BalanceProjectionTableOrderingComposer
    extends Composer<_$LedgerDatabase, $BalanceProjectionTable> {
  $$BalanceProjectionTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get inputRevision => $composableBuilder(
    column: $table.inputRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get stale => $composableBuilder(
    column: $table.stale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get known => $composableBuilder(
    column: $table.known,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get balanceMinor => $composableBuilder(
    column: $table.balanceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get balanceCurrency => $composableBuilder(
    column: $table.balanceCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unknownReason => $composableBuilder(
    column: $table.unknownReason,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BalanceProjectionTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $BalanceProjectionTable> {
  $$BalanceProjectionTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get asOf =>
      $composableBuilder(column: $table.asOf, builder: (column) => column);

  GeneratedColumn<int> get inputRevision => $composableBuilder(
    column: $table.inputRevision,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get stale =>
      $composableBuilder(column: $table.stale, builder: (column) => column);

  GeneratedColumn<bool> get known =>
      $composableBuilder(column: $table.known, builder: (column) => column);

  GeneratedColumn<int> get balanceMinor => $composableBuilder(
    column: $table.balanceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get balanceCurrency => $composableBuilder(
    column: $table.balanceCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unknownReason => $composableBuilder(
    column: $table.unknownReason,
    builder: (column) => column,
  );
}

class $$BalanceProjectionTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $BalanceProjectionTable,
          BalanceProjectionRow,
          $$BalanceProjectionTableFilterComposer,
          $$BalanceProjectionTableOrderingComposer,
          $$BalanceProjectionTableAnnotationComposer,
          $$BalanceProjectionTableCreateCompanionBuilder,
          $$BalanceProjectionTableUpdateCompanionBuilder,
          (
            BalanceProjectionRow,
            BaseReferences<
              _$LedgerDatabase,
              $BalanceProjectionTable,
              BalanceProjectionRow
            >,
          ),
          BalanceProjectionRow,
          PrefetchHooks Function()
        > {
  $$BalanceProjectionTableTableManager(
    _$LedgerDatabase db,
    $BalanceProjectionTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BalanceProjectionTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BalanceProjectionTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BalanceProjectionTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> asOf = const Value.absent(),
                Value<int> inputRevision = const Value.absent(),
                Value<bool> stale = const Value.absent(),
                Value<bool> known = const Value.absent(),
                Value<int?> balanceMinor = const Value.absent(),
                Value<String?> balanceCurrency = const Value.absent(),
                Value<String?> unknownReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BalanceProjectionCompanion(
                accountId: accountId,
                asOf: asOf,
                inputRevision: inputRevision,
                stale: stale,
                known: known,
                balanceMinor: balanceMinor,
                balanceCurrency: balanceCurrency,
                unknownReason: unknownReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String asOf,
                required int inputRevision,
                required bool stale,
                required bool known,
                Value<int?> balanceMinor = const Value.absent(),
                Value<String?> balanceCurrency = const Value.absent(),
                Value<String?> unknownReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BalanceProjectionCompanion.insert(
                accountId: accountId,
                asOf: asOf,
                inputRevision: inputRevision,
                stale: stale,
                known: known,
                balanceMinor: balanceMinor,
                balanceCurrency: balanceCurrency,
                unknownReason: unknownReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BalanceProjectionTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $BalanceProjectionTable,
      BalanceProjectionRow,
      $$BalanceProjectionTableFilterComposer,
      $$BalanceProjectionTableOrderingComposer,
      $$BalanceProjectionTableAnnotationComposer,
      $$BalanceProjectionTableCreateCompanionBuilder,
      $$BalanceProjectionTableUpdateCompanionBuilder,
      (
        BalanceProjectionRow,
        BaseReferences<
          _$LedgerDatabase,
          $BalanceProjectionTable,
          BalanceProjectionRow
        >,
      ),
      BalanceProjectionRow,
      PrefetchHooks Function()
    >;
typedef $$ReviewItemsTableCreateCompanionBuilder =
    ReviewItemsCompanion Function({
      Value<int> id,
      required String asOf,
      required String code,
      required String subjects,
      required int inputRevision,
      required bool stale,
    });
typedef $$ReviewItemsTableUpdateCompanionBuilder =
    ReviewItemsCompanion Function({
      Value<int> id,
      Value<String> asOf,
      Value<String> code,
      Value<String> subjects,
      Value<int> inputRevision,
      Value<bool> stale,
    });

class $$ReviewItemsTableFilterComposer
    extends Composer<_$LedgerDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableFilterComposer({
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

  ColumnFilters<String> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjects => $composableBuilder(
    column: $table.subjects,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get inputRevision => $composableBuilder(
    column: $table.inputRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get stale => $composableBuilder(
    column: $table.stale,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReviewItemsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableOrderingComposer({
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

  ColumnOrderings<String> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjects => $composableBuilder(
    column: $table.subjects,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get inputRevision => $composableBuilder(
    column: $table.inputRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get stale => $composableBuilder(
    column: $table.stale,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReviewItemsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get asOf =>
      $composableBuilder(column: $table.asOf, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get subjects =>
      $composableBuilder(column: $table.subjects, builder: (column) => column);

  GeneratedColumn<int> get inputRevision => $composableBuilder(
    column: $table.inputRevision,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get stale =>
      $composableBuilder(column: $table.stale, builder: (column) => column);
}

class $$ReviewItemsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $ReviewItemsTable,
          ReviewItemRow,
          $$ReviewItemsTableFilterComposer,
          $$ReviewItemsTableOrderingComposer,
          $$ReviewItemsTableAnnotationComposer,
          $$ReviewItemsTableCreateCompanionBuilder,
          $$ReviewItemsTableUpdateCompanionBuilder,
          (
            ReviewItemRow,
            BaseReferences<_$LedgerDatabase, $ReviewItemsTable, ReviewItemRow>,
          ),
          ReviewItemRow,
          PrefetchHooks Function()
        > {
  $$ReviewItemsTableTableManager(_$LedgerDatabase db, $ReviewItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReviewItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReviewItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReviewItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> asOf = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> subjects = const Value.absent(),
                Value<int> inputRevision = const Value.absent(),
                Value<bool> stale = const Value.absent(),
              }) => ReviewItemsCompanion(
                id: id,
                asOf: asOf,
                code: code,
                subjects: subjects,
                inputRevision: inputRevision,
                stale: stale,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String asOf,
                required String code,
                required String subjects,
                required int inputRevision,
                required bool stale,
              }) => ReviewItemsCompanion.insert(
                id: id,
                asOf: asOf,
                code: code,
                subjects: subjects,
                inputRevision: inputRevision,
                stale: stale,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReviewItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $ReviewItemsTable,
      ReviewItemRow,
      $$ReviewItemsTableFilterComposer,
      $$ReviewItemsTableOrderingComposer,
      $$ReviewItemsTableAnnotationComposer,
      $$ReviewItemsTableCreateCompanionBuilder,
      $$ReviewItemsTableUpdateCompanionBuilder,
      (
        ReviewItemRow,
        BaseReferences<_$LedgerDatabase, $ReviewItemsTable, ReviewItemRow>,
      ),
      ReviewItemRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$LedgerDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$LedgerDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$LedgerDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$LedgerDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$LedgerDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$LedgerDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$LedgerDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (
        SettingRow,
        BaseReferences<_$LedgerDatabase, $SettingsTable, SettingRow>,
      ),
      SettingRow,
      PrefetchHooks Function()
    >;

class $LedgerDatabaseManager {
  final _$LedgerDatabase _db;
  $LedgerDatabaseManager(this._db);
  $$DatasetMetaTableTableManager get datasetMeta =>
      $$DatasetMetaTableTableManager(_db, _db.datasetMeta);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$CommandReceiptsTableTableManager get commandReceipts =>
      $$CommandReceiptsTableTableManager(_db, _db.commandReceipts);
  $$AccountRevisionsTableTableManager get accountRevisions =>
      $$AccountRevisionsTableTableManager(_db, _db.accountRevisions);
  $$OperationsTableTableManager get operations =>
      $$OperationsTableTableManager(_db, _db.operations);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$OperationRevisionsTableTableManager get operationRevisions =>
      $$OperationRevisionsTableTableManager(_db, _db.operationRevisions);
  $$MovementsTableTableManager get movements =>
      $$MovementsTableTableManager(_db, _db.movements);
  $$FxEvidenceTableTableManager get fxEvidence =>
      $$FxEvidenceTableTableManager(_db, _db.fxEvidence);
  $$TransferDetailsTableTableTableManager get transferDetailsTable =>
      $$TransferDetailsTableTableTableManager(_db, _db.transferDetailsTable);
  $$ObservationsTableTableManager get observations =>
      $$ObservationsTableTableManager(_db, _db.observations);
  $$ObservationCoverageTableTableTableManager get observationCoverageTable =>
      $$ObservationCoverageTableTableTableManager(
        _db,
        _db.observationCoverageTable,
      );
  $$OwnershipEvidenceTableTableTableManager get ownershipEvidenceTable =>
      $$OwnershipEvidenceTableTableTableManager(
        _db,
        _db.ownershipEvidenceTable,
      );
  $$SelectionRevisionsTableTableManager get selectionRevisions =>
      $$SelectionRevisionsTableTableManager(_db, _db.selectionRevisions);
  $$AggregationGroupsTableTableManager get aggregationGroups =>
      $$AggregationGroupsTableTableManager(_db, _db.aggregationGroups);
  $$AggregationMembersTableTableManager get aggregationMembers =>
      $$AggregationMembersTableTableManager(_db, _db.aggregationMembers);
  $$AggregationRevisionsTableTableManager get aggregationRevisions =>
      $$AggregationRevisionsTableTableManager(_db, _db.aggregationRevisions);
  $$FxEvidenceRetirementsTableTableManager get fxEvidenceRetirements =>
      $$FxEvidenceRetirementsTableTableManager(_db, _db.fxEvidenceRetirements);
  $$TemplatesTableTableManager get templates =>
      $$TemplatesTableTableManager(_db, _db.templates);
  $$DraftsTableTableManager get drafts =>
      $$DraftsTableTableManager(_db, _db.drafts);
  $$TemplateOccurrencesTableTableManager get templateOccurrences =>
      $$TemplateOccurrencesTableTableManager(_db, _db.templateOccurrences);
  $$ReceiptOperationsTableTableManager get receiptOperations =>
      $$ReceiptOperationsTableTableManager(_db, _db.receiptOperations);
  $$BalanceProjectionTableTableManager get balanceProjection =>
      $$BalanceProjectionTableTableManager(_db, _db.balanceProjection);
  $$ReviewItemsTableTableManager get reviewItems =>
      $$ReviewItemsTableTableManager(_db, _db.reviewItems);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
}
