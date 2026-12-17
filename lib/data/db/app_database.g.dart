// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CancionesTable extends Canciones
    with TableInfo<$CancionesTable, CancionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CancionesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  @override
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _youtubeUrlMeta = const VerificationMeta(
    'youtubeUrl',
  );
  @override
  late final GeneratedColumn<String> youtubeUrl = GeneratedColumn<String>(
    'youtube_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _tabUrlMeta = const VerificationMeta('tabUrl');
  @override
  late final GeneratedColumn<String> tabUrl = GeneratedColumn<String>(
    'tab_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _audioPathMeta = const VerificationMeta(
    'audioPath',
  );
  @override
  late final GeneratedColumn<String> audioPath = GeneratedColumn<String>(
    'audio_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtUtcMsMeta = const VerificationMeta(
    'createdAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> createdAtUtcMs = GeneratedColumn<int>(
    'created_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    artist,
    youtubeUrl,
    tabUrl,
    notes,
    audioPath,
    createdAtUtcMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'canciones';
  @override
  VerificationContext validateIntegrity(
    Insertable<CancionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    }
    if (data.containsKey('youtube_url')) {
      context.handle(
        _youtubeUrlMeta,
        youtubeUrl.isAcceptableOrUnknown(data['youtube_url']!, _youtubeUrlMeta),
      );
    }
    if (data.containsKey('tab_url')) {
      context.handle(
        _tabUrlMeta,
        tabUrl.isAcceptableOrUnknown(data['tab_url']!, _tabUrlMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('audio_path')) {
      context.handle(
        _audioPathMeta,
        audioPath.isAcceptableOrUnknown(data['audio_path']!, _audioPathMeta),
      );
    }
    if (data.containsKey('created_at_utc_ms')) {
      context.handle(
        _createdAtUtcMsMeta,
        createdAtUtcMs.isAcceptableOrUnknown(
          data['created_at_utc_ms']!,
          _createdAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CancionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CancionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      )!,
      youtubeUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}youtube_url'],
      )!,
      tabUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tab_url'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      audioPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_path'],
      ),
      createdAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_utc_ms'],
      )!,
    );
  }

  @override
  $CancionesTable createAlias(String alias) {
    return $CancionesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class CancionRow extends DataClass implements Insertable<CancionRow> {
  final String id;
  final String title;
  final String artist;
  final String youtubeUrl;
  final String tabUrl;
  final String notes;
  final String? audioPath;

  /// Instante real (UTC, milisegundos desde época), nunca local.
  final int createdAtUtcMs;
  const CancionRow({
    required this.id,
    required this.title,
    required this.artist,
    required this.youtubeUrl,
    required this.tabUrl,
    required this.notes,
    this.audioPath,
    required this.createdAtUtcMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['artist'] = Variable<String>(artist);
    map['youtube_url'] = Variable<String>(youtubeUrl);
    map['tab_url'] = Variable<String>(tabUrl);
    map['notes'] = Variable<String>(notes);
    if (!nullToAbsent || audioPath != null) {
      map['audio_path'] = Variable<String>(audioPath);
    }
    map['created_at_utc_ms'] = Variable<int>(createdAtUtcMs);
    return map;
  }

  CancionesCompanion toCompanion(bool nullToAbsent) {
    return CancionesCompanion(
      id: Value(id),
      title: Value(title),
      artist: Value(artist),
      youtubeUrl: Value(youtubeUrl),
      tabUrl: Value(tabUrl),
      notes: Value(notes),
      audioPath: audioPath == null && nullToAbsent
          ? const Value.absent()
          : Value(audioPath),
      createdAtUtcMs: Value(createdAtUtcMs),
    );
  }

  factory CancionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CancionRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      artist: serializer.fromJson<String>(json['artist']),
      youtubeUrl: serializer.fromJson<String>(json['youtubeUrl']),
      tabUrl: serializer.fromJson<String>(json['tabUrl']),
      notes: serializer.fromJson<String>(json['notes']),
      audioPath: serializer.fromJson<String?>(json['audioPath']),
      createdAtUtcMs: serializer.fromJson<int>(json['createdAtUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'artist': serializer.toJson<String>(artist),
      'youtubeUrl': serializer.toJson<String>(youtubeUrl),
      'tabUrl': serializer.toJson<String>(tabUrl),
      'notes': serializer.toJson<String>(notes),
      'audioPath': serializer.toJson<String?>(audioPath),
      'createdAtUtcMs': serializer.toJson<int>(createdAtUtcMs),
    };
  }

  CancionRow copyWith({
    String? id,
    String? title,
    String? artist,
    String? youtubeUrl,
    String? tabUrl,
    String? notes,
    Value<String?> audioPath = const Value.absent(),
    int? createdAtUtcMs,
  }) => CancionRow(
    id: id ?? this.id,
    title: title ?? this.title,
    artist: artist ?? this.artist,
    youtubeUrl: youtubeUrl ?? this.youtubeUrl,
    tabUrl: tabUrl ?? this.tabUrl,
    notes: notes ?? this.notes,
    audioPath: audioPath.present ? audioPath.value : this.audioPath,
    createdAtUtcMs: createdAtUtcMs ?? this.createdAtUtcMs,
  );
  CancionRow copyWithCompanion(CancionesCompanion data) {
    return CancionRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      artist: data.artist.present ? data.artist.value : this.artist,
      youtubeUrl: data.youtubeUrl.present
          ? data.youtubeUrl.value
          : this.youtubeUrl,
      tabUrl: data.tabUrl.present ? data.tabUrl.value : this.tabUrl,
      notes: data.notes.present ? data.notes.value : this.notes,
      audioPath: data.audioPath.present ? data.audioPath.value : this.audioPath,
      createdAtUtcMs: data.createdAtUtcMs.present
          ? data.createdAtUtcMs.value
          : this.createdAtUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CancionRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('youtubeUrl: $youtubeUrl, ')
          ..write('tabUrl: $tabUrl, ')
          ..write('notes: $notes, ')
          ..write('audioPath: $audioPath, ')
          ..write('createdAtUtcMs: $createdAtUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    artist,
    youtubeUrl,
    tabUrl,
    notes,
    audioPath,
    createdAtUtcMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CancionRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.artist == this.artist &&
          other.youtubeUrl == this.youtubeUrl &&
          other.tabUrl == this.tabUrl &&
          other.notes == this.notes &&
          other.audioPath == this.audioPath &&
          other.createdAtUtcMs == this.createdAtUtcMs);
}

class CancionesCompanion extends UpdateCompanion<CancionRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> artist;
  final Value<String> youtubeUrl;
  final Value<String> tabUrl;
  final Value<String> notes;
  final Value<String?> audioPath;
  final Value<int> createdAtUtcMs;
  final Value<int> rowid;
  const CancionesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.artist = const Value.absent(),
    this.youtubeUrl = const Value.absent(),
    this.tabUrl = const Value.absent(),
    this.notes = const Value.absent(),
    this.audioPath = const Value.absent(),
    this.createdAtUtcMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CancionesCompanion.insert({
    required String id,
    required String title,
    this.artist = const Value.absent(),
    this.youtubeUrl = const Value.absent(),
    this.tabUrl = const Value.absent(),
    this.notes = const Value.absent(),
    this.audioPath = const Value.absent(),
    required int createdAtUtcMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       createdAtUtcMs = Value(createdAtUtcMs);
  static Insertable<CancionRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? artist,
    Expression<String>? youtubeUrl,
    Expression<String>? tabUrl,
    Expression<String>? notes,
    Expression<String>? audioPath,
    Expression<int>? createdAtUtcMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (artist != null) 'artist': artist,
      if (youtubeUrl != null) 'youtube_url': youtubeUrl,
      if (tabUrl != null) 'tab_url': tabUrl,
      if (notes != null) 'notes': notes,
      if (audioPath != null) 'audio_path': audioPath,
      if (createdAtUtcMs != null) 'created_at_utc_ms': createdAtUtcMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CancionesCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? artist,
    Value<String>? youtubeUrl,
    Value<String>? tabUrl,
    Value<String>? notes,
    Value<String?>? audioPath,
    Value<int>? createdAtUtcMs,
    Value<int>? rowid,
  }) {
    return CancionesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      tabUrl: tabUrl ?? this.tabUrl,
      notes: notes ?? this.notes,
      audioPath: audioPath ?? this.audioPath,
      createdAtUtcMs: createdAtUtcMs ?? this.createdAtUtcMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (youtubeUrl.present) {
      map['youtube_url'] = Variable<String>(youtubeUrl.value);
    }
    if (tabUrl.present) {
      map['tab_url'] = Variable<String>(tabUrl.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (audioPath.present) {
      map['audio_path'] = Variable<String>(audioPath.value);
    }
    if (createdAtUtcMs.present) {
      map['created_at_utc_ms'] = Variable<int>(createdAtUtcMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CancionesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('youtubeUrl: $youtubeUrl, ')
          ..write('tabUrl: $tabUrl, ')
          ..write('notes: $notes, ')
          ..write('audioPath: $audioPath, ')
          ..write('createdAtUtcMs: $createdAtUtcMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AfinacionesMiasTable extends AfinacionesMias
    with TableInfo<$AfinacionesMiasTable, AfinacionMiaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AfinacionesMiasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  @override
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cuerdasMeta = const VerificationMeta(
    'cuerdas',
  );
  @override
  late final GeneratedColumn<String> cuerdas = GeneratedColumn<String>(
    'cuerdas',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, nombre, cuerdas];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'afinaciones_mias';
  @override
  VerificationContext validateIntegrity(
    Insertable<AfinacionMiaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('cuerdas')) {
      context.handle(
        _cuerdasMeta,
        cuerdas.isAcceptableOrUnknown(data['cuerdas']!, _cuerdasMeta),
      );
    } else if (isInserting) {
      context.missing(_cuerdasMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AfinacionMiaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AfinacionMiaRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      cuerdas: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cuerdas'],
      )!,
    );
  }

  @override
  $AfinacionesMiasTable createAlias(String alias) {
    return $AfinacionesMiasTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class AfinacionMiaRow extends DataClass implements Insertable<AfinacionMiaRow> {
  final String id;
  final String nombre;
  final String cuerdas;
  const AfinacionMiaRow({
    required this.id,
    required this.nombre,
    required this.cuerdas,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nombre'] = Variable<String>(nombre);
    map['cuerdas'] = Variable<String>(cuerdas);
    return map;
  }

  AfinacionesMiasCompanion toCompanion(bool nullToAbsent) {
    return AfinacionesMiasCompanion(
      id: Value(id),
      nombre: Value(nombre),
      cuerdas: Value(cuerdas),
    );
  }

  factory AfinacionMiaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AfinacionMiaRow(
      id: serializer.fromJson<String>(json['id']),
      nombre: serializer.fromJson<String>(json['nombre']),
      cuerdas: serializer.fromJson<String>(json['cuerdas']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nombre': serializer.toJson<String>(nombre),
      'cuerdas': serializer.toJson<String>(cuerdas),
    };
  }

  AfinacionMiaRow copyWith({String? id, String? nombre, String? cuerdas}) =>
      AfinacionMiaRow(
        id: id ?? this.id,
        nombre: nombre ?? this.nombre,
        cuerdas: cuerdas ?? this.cuerdas,
      );
  AfinacionMiaRow copyWithCompanion(AfinacionesMiasCompanion data) {
    return AfinacionMiaRow(
      id: data.id.present ? data.id.value : this.id,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      cuerdas: data.cuerdas.present ? data.cuerdas.value : this.cuerdas,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AfinacionMiaRow(')
          ..write('id: $id, ')
          ..write('nombre: $nombre, ')
          ..write('cuerdas: $cuerdas')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, nombre, cuerdas);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AfinacionMiaRow &&
          other.id == this.id &&
          other.nombre == this.nombre &&
          other.cuerdas == this.cuerdas);
}

class AfinacionesMiasCompanion extends UpdateCompanion<AfinacionMiaRow> {
  final Value<String> id;
  final Value<String> nombre;
  final Value<String> cuerdas;
  final Value<int> rowid;
  const AfinacionesMiasCompanion({
    this.id = const Value.absent(),
    this.nombre = const Value.absent(),
    this.cuerdas = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AfinacionesMiasCompanion.insert({
    required String id,
    required String nombre,
    required String cuerdas,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nombre = Value(nombre),
       cuerdas = Value(cuerdas);
  static Insertable<AfinacionMiaRow> custom({
    Expression<String>? id,
    Expression<String>? nombre,
    Expression<String>? cuerdas,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nombre != null) 'nombre': nombre,
      if (cuerdas != null) 'cuerdas': cuerdas,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AfinacionesMiasCompanion copyWith({
    Value<String>? id,
    Value<String>? nombre,
    Value<String>? cuerdas,
    Value<int>? rowid,
  }) {
    return AfinacionesMiasCompanion(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      cuerdas: cuerdas ?? this.cuerdas,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (cuerdas.present) {
      map['cuerdas'] = Variable<String>(cuerdas.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AfinacionesMiasCompanion(')
          ..write('id: $id, ')
          ..write('nombre: $nombre, ')
          ..write('cuerdas: $cuerdas, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccesoRapidoTable extends AccesoRapido
    with TableInfo<$AccesoRapidoTable, AccesoRapidoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccesoRapidoTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _claveMeta = const VerificationMeta('clave');
  @override
  late final GeneratedColumn<String> clave = GeneratedColumn<String>(
    'clave',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _posicionMeta = const VerificationMeta(
    'posicion',
  );
  @override
  late final GeneratedColumn<int> posicion = GeneratedColumn<int>(
    'posicion',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, clave, posicion];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'acceso_rapido';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccesoRapidoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('clave')) {
      context.handle(
        _claveMeta,
        clave.isAcceptableOrUnknown(data['clave']!, _claveMeta),
      );
    } else if (isInserting) {
      context.missing(_claveMeta);
    }
    if (data.containsKey('posicion')) {
      context.handle(
        _posicionMeta,
        posicion.isAcceptableOrUnknown(data['posicion']!, _posicionMeta),
      );
    } else if (isInserting) {
      context.missing(_posicionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccesoRapidoRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccesoRapidoRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      clave: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clave'],
      )!,
      posicion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}posicion'],
      )!,
    );
  }

  @override
  $AccesoRapidoTable createAlias(String alias) {
    return $AccesoRapidoTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class AccesoRapidoRow extends DataClass implements Insertable<AccesoRapidoRow> {
  final int id;
  final String clave;
  final int posicion;
  const AccesoRapidoRow({
    required this.id,
    required this.clave,
    required this.posicion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['clave'] = Variable<String>(clave);
    map['posicion'] = Variable<int>(posicion);
    return map;
  }

  AccesoRapidoCompanion toCompanion(bool nullToAbsent) {
    return AccesoRapidoCompanion(
      id: Value(id),
      clave: Value(clave),
      posicion: Value(posicion),
    );
  }

  factory AccesoRapidoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccesoRapidoRow(
      id: serializer.fromJson<int>(json['id']),
      clave: serializer.fromJson<String>(json['clave']),
      posicion: serializer.fromJson<int>(json['posicion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'clave': serializer.toJson<String>(clave),
      'posicion': serializer.toJson<int>(posicion),
    };
  }

  AccesoRapidoRow copyWith({int? id, String? clave, int? posicion}) =>
      AccesoRapidoRow(
        id: id ?? this.id,
        clave: clave ?? this.clave,
        posicion: posicion ?? this.posicion,
      );
  AccesoRapidoRow copyWithCompanion(AccesoRapidoCompanion data) {
    return AccesoRapidoRow(
      id: data.id.present ? data.id.value : this.id,
      clave: data.clave.present ? data.clave.value : this.clave,
      posicion: data.posicion.present ? data.posicion.value : this.posicion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccesoRapidoRow(')
          ..write('id: $id, ')
          ..write('clave: $clave, ')
          ..write('posicion: $posicion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, clave, posicion);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccesoRapidoRow &&
          other.id == this.id &&
          other.clave == this.clave &&
          other.posicion == this.posicion);
}

class AccesoRapidoCompanion extends UpdateCompanion<AccesoRapidoRow> {
  final Value<int> id;
  final Value<String> clave;
  final Value<int> posicion;
  const AccesoRapidoCompanion({
    this.id = const Value.absent(),
    this.clave = const Value.absent(),
    this.posicion = const Value.absent(),
  });
  AccesoRapidoCompanion.insert({
    this.id = const Value.absent(),
    required String clave,
    required int posicion,
  }) : clave = Value(clave),
       posicion = Value(posicion);
  static Insertable<AccesoRapidoRow> custom({
    Expression<int>? id,
    Expression<String>? clave,
    Expression<int>? posicion,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clave != null) 'clave': clave,
      if (posicion != null) 'posicion': posicion,
    });
  }

  AccesoRapidoCompanion copyWith({
    Value<int>? id,
    Value<String>? clave,
    Value<int>? posicion,
  }) {
    return AccesoRapidoCompanion(
      id: id ?? this.id,
      clave: clave ?? this.clave,
      posicion: posicion ?? this.posicion,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (clave.present) {
      map['clave'] = Variable<String>(clave.value);
    }
    if (posicion.present) {
      map['posicion'] = Variable<int>(posicion.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccesoRapidoCompanion(')
          ..write('id: $id, ')
          ..write('clave: $clave, ')
          ..write('posicion: $posicion')
          ..write(')'))
        .toString();
  }
}

class $IntentosTable extends Intentos
    with TableInfo<$IntentosTable, IntentoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IntentosTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _acordeMeta = const VerificationMeta('acorde');
  @override
  late final GeneratedColumn<String> acorde = GeneratedColumn<String>(
    'acorde',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _instrumentoMeta = const VerificationMeta(
    'instrumento',
  );
  @override
  late final GeneratedColumn<String> instrumento = GeneratedColumn<String>(
    'instrumento',
    aliasedName,
    false,
    check: () => instrumento.isIn(const ['guitarra', 'piano']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modoMeta = const VerificationMeta('modo');
  @override
  late final GeneratedColumn<String> modo = GeneratedColumn<String>(
    'modo',
    aliasedName,
    false,
    check: () => modo.isIn(const [
      'descubrimiento',
      'contrarreloj',
      'hastaAcertar',
      'aCiegas',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _acertadoMeta = const VerificationMeta(
    'acertado',
  );
  @override
  late final GeneratedColumn<bool> acertado = GeneratedColumn<bool>(
    'acertado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("acertado" IN (0, 1))',
    ),
  );
  static const VerificationMeta _calidadMeta = const VerificationMeta(
    'calidad',
  );
  @override
  late final GeneratedColumn<double> calidad = GeneratedColumn<double>(
    'calidad',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _duracionMsMeta = const VerificationMeta(
    'duracionMs',
  );
  @override
  late final GeneratedColumn<int> duracionMs = GeneratedColumn<int>(
    'duracion_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enUtcMsMeta = const VerificationMeta(
    'enUtcMs',
  );
  @override
  late final GeneratedColumn<int> enUtcMs = GeneratedColumn<int>(
    'en_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    acorde,
    instrumento,
    modo,
    acertado,
    calidad,
    duracionMs,
    enUtcMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'intentos';
  @override
  VerificationContext validateIntegrity(
    Insertable<IntentoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('acorde')) {
      context.handle(
        _acordeMeta,
        acorde.isAcceptableOrUnknown(data['acorde']!, _acordeMeta),
      );
    } else if (isInserting) {
      context.missing(_acordeMeta);
    }
    if (data.containsKey('instrumento')) {
      context.handle(
        _instrumentoMeta,
        instrumento.isAcceptableOrUnknown(
          data['instrumento']!,
          _instrumentoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_instrumentoMeta);
    }
    if (data.containsKey('modo')) {
      context.handle(
        _modoMeta,
        modo.isAcceptableOrUnknown(data['modo']!, _modoMeta),
      );
    } else if (isInserting) {
      context.missing(_modoMeta);
    }
    if (data.containsKey('acertado')) {
      context.handle(
        _acertadoMeta,
        acertado.isAcceptableOrUnknown(data['acertado']!, _acertadoMeta),
      );
    } else if (isInserting) {
      context.missing(_acertadoMeta);
    }
    if (data.containsKey('calidad')) {
      context.handle(
        _calidadMeta,
        calidad.isAcceptableOrUnknown(data['calidad']!, _calidadMeta),
      );
    } else if (isInserting) {
      context.missing(_calidadMeta);
    }
    if (data.containsKey('duracion_ms')) {
      context.handle(
        _duracionMsMeta,
        duracionMs.isAcceptableOrUnknown(data['duracion_ms']!, _duracionMsMeta),
      );
    } else if (isInserting) {
      context.missing(_duracionMsMeta);
    }
    if (data.containsKey('en_utc_ms')) {
      context.handle(
        _enUtcMsMeta,
        enUtcMs.isAcceptableOrUnknown(data['en_utc_ms']!, _enUtcMsMeta),
      );
    } else if (isInserting) {
      context.missing(_enUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IntentoRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IntentoRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      acorde: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acorde'],
      )!,
      instrumento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instrumento'],
      )!,
      modo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}modo'],
      )!,
      acertado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}acertado'],
      )!,
      calidad: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}calidad'],
      )!,
      duracionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duracion_ms'],
      )!,
      enUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}en_utc_ms'],
      )!,
    );
  }

  @override
  $IntentosTable createAlias(String alias) {
    return $IntentosTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class IntentoRow extends DataClass implements Insertable<IntentoRow> {
  final int id;

  /// Nombre del acorde pedido (`CartaJuego.nombre`), tal cual lo puntúa el
  /// `Juez`. No hay tabla de acordes que referenciar: la base de acordes vive
  /// en los assets de chords-db, no en la BDD.
  final String acorde;
  final String instrumento;
  final String modo;
  final bool acertado;

  /// 0..1: cuánto se tardó, no si acertó o no (eso ya lo dice [acertado]).
  final double calidad;
  final int duracionMs;

  /// Instante real (UTC, milisegundos desde época) en que se resolvió.
  final int enUtcMs;
  const IntentoRow({
    required this.id,
    required this.acorde,
    required this.instrumento,
    required this.modo,
    required this.acertado,
    required this.calidad,
    required this.duracionMs,
    required this.enUtcMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['acorde'] = Variable<String>(acorde);
    map['instrumento'] = Variable<String>(instrumento);
    map['modo'] = Variable<String>(modo);
    map['acertado'] = Variable<bool>(acertado);
    map['calidad'] = Variable<double>(calidad);
    map['duracion_ms'] = Variable<int>(duracionMs);
    map['en_utc_ms'] = Variable<int>(enUtcMs);
    return map;
  }

  IntentosCompanion toCompanion(bool nullToAbsent) {
    return IntentosCompanion(
      id: Value(id),
      acorde: Value(acorde),
      instrumento: Value(instrumento),
      modo: Value(modo),
      acertado: Value(acertado),
      calidad: Value(calidad),
      duracionMs: Value(duracionMs),
      enUtcMs: Value(enUtcMs),
    );
  }

  factory IntentoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IntentoRow(
      id: serializer.fromJson<int>(json['id']),
      acorde: serializer.fromJson<String>(json['acorde']),
      instrumento: serializer.fromJson<String>(json['instrumento']),
      modo: serializer.fromJson<String>(json['modo']),
      acertado: serializer.fromJson<bool>(json['acertado']),
      calidad: serializer.fromJson<double>(json['calidad']),
      duracionMs: serializer.fromJson<int>(json['duracionMs']),
      enUtcMs: serializer.fromJson<int>(json['enUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'acorde': serializer.toJson<String>(acorde),
      'instrumento': serializer.toJson<String>(instrumento),
      'modo': serializer.toJson<String>(modo),
      'acertado': serializer.toJson<bool>(acertado),
      'calidad': serializer.toJson<double>(calidad),
      'duracionMs': serializer.toJson<int>(duracionMs),
      'enUtcMs': serializer.toJson<int>(enUtcMs),
    };
  }

  IntentoRow copyWith({
    int? id,
    String? acorde,
    String? instrumento,
    String? modo,
    bool? acertado,
    double? calidad,
    int? duracionMs,
    int? enUtcMs,
  }) => IntentoRow(
    id: id ?? this.id,
    acorde: acorde ?? this.acorde,
    instrumento: instrumento ?? this.instrumento,
    modo: modo ?? this.modo,
    acertado: acertado ?? this.acertado,
    calidad: calidad ?? this.calidad,
    duracionMs: duracionMs ?? this.duracionMs,
    enUtcMs: enUtcMs ?? this.enUtcMs,
  );
  IntentoRow copyWithCompanion(IntentosCompanion data) {
    return IntentoRow(
      id: data.id.present ? data.id.value : this.id,
      acorde: data.acorde.present ? data.acorde.value : this.acorde,
      instrumento: data.instrumento.present
          ? data.instrumento.value
          : this.instrumento,
      modo: data.modo.present ? data.modo.value : this.modo,
      acertado: data.acertado.present ? data.acertado.value : this.acertado,
      calidad: data.calidad.present ? data.calidad.value : this.calidad,
      duracionMs: data.duracionMs.present
          ? data.duracionMs.value
          : this.duracionMs,
      enUtcMs: data.enUtcMs.present ? data.enUtcMs.value : this.enUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IntentoRow(')
          ..write('id: $id, ')
          ..write('acorde: $acorde, ')
          ..write('instrumento: $instrumento, ')
          ..write('modo: $modo, ')
          ..write('acertado: $acertado, ')
          ..write('calidad: $calidad, ')
          ..write('duracionMs: $duracionMs, ')
          ..write('enUtcMs: $enUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    acorde,
    instrumento,
    modo,
    acertado,
    calidad,
    duracionMs,
    enUtcMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IntentoRow &&
          other.id == this.id &&
          other.acorde == this.acorde &&
          other.instrumento == this.instrumento &&
          other.modo == this.modo &&
          other.acertado == this.acertado &&
          other.calidad == this.calidad &&
          other.duracionMs == this.duracionMs &&
          other.enUtcMs == this.enUtcMs);
}

class IntentosCompanion extends UpdateCompanion<IntentoRow> {
  final Value<int> id;
  final Value<String> acorde;
  final Value<String> instrumento;
  final Value<String> modo;
  final Value<bool> acertado;
  final Value<double> calidad;
  final Value<int> duracionMs;
  final Value<int> enUtcMs;
  const IntentosCompanion({
    this.id = const Value.absent(),
    this.acorde = const Value.absent(),
    this.instrumento = const Value.absent(),
    this.modo = const Value.absent(),
    this.acertado = const Value.absent(),
    this.calidad = const Value.absent(),
    this.duracionMs = const Value.absent(),
    this.enUtcMs = const Value.absent(),
  });
  IntentosCompanion.insert({
    this.id = const Value.absent(),
    required String acorde,
    required String instrumento,
    required String modo,
    required bool acertado,
    required double calidad,
    required int duracionMs,
    required int enUtcMs,
  }) : acorde = Value(acorde),
       instrumento = Value(instrumento),
       modo = Value(modo),
       acertado = Value(acertado),
       calidad = Value(calidad),
       duracionMs = Value(duracionMs),
       enUtcMs = Value(enUtcMs);
  static Insertable<IntentoRow> custom({
    Expression<int>? id,
    Expression<String>? acorde,
    Expression<String>? instrumento,
    Expression<String>? modo,
    Expression<bool>? acertado,
    Expression<double>? calidad,
    Expression<int>? duracionMs,
    Expression<int>? enUtcMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (acorde != null) 'acorde': acorde,
      if (instrumento != null) 'instrumento': instrumento,
      if (modo != null) 'modo': modo,
      if (acertado != null) 'acertado': acertado,
      if (calidad != null) 'calidad': calidad,
      if (duracionMs != null) 'duracion_ms': duracionMs,
      if (enUtcMs != null) 'en_utc_ms': enUtcMs,
    });
  }

  IntentosCompanion copyWith({
    Value<int>? id,
    Value<String>? acorde,
    Value<String>? instrumento,
    Value<String>? modo,
    Value<bool>? acertado,
    Value<double>? calidad,
    Value<int>? duracionMs,
    Value<int>? enUtcMs,
  }) {
    return IntentosCompanion(
      id: id ?? this.id,
      acorde: acorde ?? this.acorde,
      instrumento: instrumento ?? this.instrumento,
      modo: modo ?? this.modo,
      acertado: acertado ?? this.acertado,
      calidad: calidad ?? this.calidad,
      duracionMs: duracionMs ?? this.duracionMs,
      enUtcMs: enUtcMs ?? this.enUtcMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (acorde.present) {
      map['acorde'] = Variable<String>(acorde.value);
    }
    if (instrumento.present) {
      map['instrumento'] = Variable<String>(instrumento.value);
    }
    if (modo.present) {
      map['modo'] = Variable<String>(modo.value);
    }
    if (acertado.present) {
      map['acertado'] = Variable<bool>(acertado.value);
    }
    if (calidad.present) {
      map['calidad'] = Variable<double>(calidad.value);
    }
    if (duracionMs.present) {
      map['duracion_ms'] = Variable<int>(duracionMs.value);
    }
    if (enUtcMs.present) {
      map['en_utc_ms'] = Variable<int>(enUtcMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IntentosCompanion(')
          ..write('id: $id, ')
          ..write('acorde: $acorde, ')
          ..write('instrumento: $instrumento, ')
          ..write('modo: $modo, ')
          ..write('acertado: $acertado, ')
          ..write('calidad: $calidad, ')
          ..write('duracionMs: $duracionMs, ')
          ..write('enUtcMs: $enUtcMs')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CancionesTable canciones = $CancionesTable(this);
  late final $AfinacionesMiasTable afinacionesMias = $AfinacionesMiasTable(
    this,
  );
  late final $AccesoRapidoTable accesoRapido = $AccesoRapidoTable(this);
  late final $IntentosTable intentos = $IntentosTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    canciones,
    afinacionesMias,
    accesoRapido,
    intentos,
  ];
}

typedef $$CancionesTableCreateCompanionBuilder = CancionesCompanion Function({
  required String id,
  required String title,
  Value<String> artist,
  Value<String> youtubeUrl,
  Value<String> tabUrl,
  Value<String> notes,
  Value<String?> audioPath,
  required int createdAtUtcMs,
  Value<int> rowid,
});
typedef $$CancionesTableUpdateCompanionBuilder = CancionesCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<String> artist,
  Value<String> youtubeUrl,
  Value<String> tabUrl,
  Value<String> notes,
  Value<String?> audioPath,
  Value<int> createdAtUtcMs,
  Value<int> rowid,
});

class $$CancionesTableFilterComposer
    extends Composer<_$AppDatabase, $CancionesTable> {
  $$CancionesTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get youtubeUrl => $composableBuilder(
    column: $table.youtubeUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tabUrl => $composableBuilder(
    column: $table.tabUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioPath => $composableBuilder(
    column: $table.audioPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtUtcMs => $composableBuilder(
    column: $table.createdAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CancionesTableOrderingComposer
    extends Composer<_$AppDatabase, $CancionesTable> {
  $$CancionesTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get youtubeUrl => $composableBuilder(
    column: $table.youtubeUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tabUrl => $composableBuilder(
    column: $table.tabUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioPath => $composableBuilder(
    column: $table.audioPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtUtcMs => $composableBuilder(
    column: $table.createdAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CancionesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CancionesTable> {
  $$CancionesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get youtubeUrl => $composableBuilder(
    column: $table.youtubeUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tabUrl =>
      $composableBuilder(column: $table.tabUrl, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get audioPath =>
      $composableBuilder(column: $table.audioPath, builder: (column) => column);

  GeneratedColumn<int> get createdAtUtcMs => $composableBuilder(
    column: $table.createdAtUtcMs,
    builder: (column) => column,
  );
}

class $$CancionesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CancionesTable,
          CancionRow,
          $$CancionesTableFilterComposer,
          $$CancionesTableOrderingComposer,
          $$CancionesTableAnnotationComposer,
          $$CancionesTableCreateCompanionBuilder,
          $$CancionesTableUpdateCompanionBuilder,
          (
            CancionRow,
            BaseReferences<_$AppDatabase, $CancionesTable, CancionRow>,
          ),
          CancionRow,
          PrefetchHooks Function()
        > {
  $$CancionesTableTableManager(_$AppDatabase db, $CancionesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CancionesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CancionesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CancionesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> artist = const Value.absent(),
                Value<String> youtubeUrl = const Value.absent(),
                Value<String> tabUrl = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String?> audioPath = const Value.absent(),
                Value<int> createdAtUtcMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CancionesCompanion(
                id: id,
                title: title,
                artist: artist,
                youtubeUrl: youtubeUrl,
                tabUrl: tabUrl,
                notes: notes,
                audioPath: audioPath,
                createdAtUtcMs: createdAtUtcMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String> artist = const Value.absent(),
                Value<String> youtubeUrl = const Value.absent(),
                Value<String> tabUrl = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String?> audioPath = const Value.absent(),
                required int createdAtUtcMs,
                Value<int> rowid = const Value.absent(),
              }) => CancionesCompanion.insert(
                id: id,
                title: title,
                artist: artist,
                youtubeUrl: youtubeUrl,
                tabUrl: tabUrl,
                notes: notes,
                audioPath: audioPath,
                createdAtUtcMs: createdAtUtcMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CancionesTable, CancionRow>(table),
                  BaseReferences<_$AppDatabase, $CancionesTable, CancionRow>(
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

typedef $$CancionesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CancionesTable,
      CancionRow,
      $$CancionesTableFilterComposer,
      $$CancionesTableOrderingComposer,
      $$CancionesTableAnnotationComposer,
      $$CancionesTableCreateCompanionBuilder,
      $$CancionesTableUpdateCompanionBuilder,
      (CancionRow, BaseReferences<_$AppDatabase, $CancionesTable, CancionRow>),
      CancionRow,
      PrefetchHooks Function()
    >;
typedef $$AfinacionesMiasTableCreateCompanionBuilder =
    AfinacionesMiasCompanion Function({
      required String id,
      required String nombre,
      required String cuerdas,
      Value<int> rowid,
    });
typedef $$AfinacionesMiasTableUpdateCompanionBuilder =
    AfinacionesMiasCompanion Function({
      Value<String> id,
      Value<String> nombre,
      Value<String> cuerdas,
      Value<int> rowid,
    });

class $$AfinacionesMiasTableFilterComposer
    extends Composer<_$AppDatabase, $AfinacionesMiasTable> {
  $$AfinacionesMiasTableFilterComposer({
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

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cuerdas => $composableBuilder(
    column: $table.cuerdas,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AfinacionesMiasTableOrderingComposer
    extends Composer<_$AppDatabase, $AfinacionesMiasTable> {
  $$AfinacionesMiasTableOrderingComposer({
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

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cuerdas => $composableBuilder(
    column: $table.cuerdas,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AfinacionesMiasTableAnnotationComposer
    extends Composer<_$AppDatabase, $AfinacionesMiasTable> {
  $$AfinacionesMiasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get cuerdas =>
      $composableBuilder(column: $table.cuerdas, builder: (column) => column);
}

class $$AfinacionesMiasTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AfinacionesMiasTable,
          AfinacionMiaRow,
          $$AfinacionesMiasTableFilterComposer,
          $$AfinacionesMiasTableOrderingComposer,
          $$AfinacionesMiasTableAnnotationComposer,
          $$AfinacionesMiasTableCreateCompanionBuilder,
          $$AfinacionesMiasTableUpdateCompanionBuilder,
          (
            AfinacionMiaRow,
            BaseReferences<
              _$AppDatabase,
              $AfinacionesMiasTable,
              AfinacionMiaRow
            >,
          ),
          AfinacionMiaRow,
          PrefetchHooks Function()
        > {
  $$AfinacionesMiasTableTableManager(
    _$AppDatabase db,
    $AfinacionesMiasTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AfinacionesMiasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AfinacionesMiasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AfinacionesMiasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<String> cuerdas = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AfinacionesMiasCompanion(
                id: id,
                nombre: nombre,
                cuerdas: cuerdas,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nombre,
                required String cuerdas,
                Value<int> rowid = const Value.absent(),
              }) => AfinacionesMiasCompanion.insert(
                id: id,
                nombre: nombre,
                cuerdas: cuerdas,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AfinacionesMiasTable, AfinacionMiaRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AfinacionesMiasTable,
                    AfinacionMiaRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AfinacionesMiasTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AfinacionesMiasTable,
      AfinacionMiaRow,
      $$AfinacionesMiasTableFilterComposer,
      $$AfinacionesMiasTableOrderingComposer,
      $$AfinacionesMiasTableAnnotationComposer,
      $$AfinacionesMiasTableCreateCompanionBuilder,
      $$AfinacionesMiasTableUpdateCompanionBuilder,
      (
        AfinacionMiaRow,
        BaseReferences<_$AppDatabase, $AfinacionesMiasTable, AfinacionMiaRow>,
      ),
      AfinacionMiaRow,
      PrefetchHooks Function()
    >;
typedef $$AccesoRapidoTableCreateCompanionBuilder =
    AccesoRapidoCompanion Function({
      Value<int> id,
      required String clave,
      required int posicion,
    });
typedef $$AccesoRapidoTableUpdateCompanionBuilder =
    AccesoRapidoCompanion Function({
      Value<int> id,
      Value<String> clave,
      Value<int> posicion,
    });

class $$AccesoRapidoTableFilterComposer
    extends Composer<_$AppDatabase, $AccesoRapidoTable> {
  $$AccesoRapidoTableFilterComposer({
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

  ColumnFilters<String> get clave => $composableBuilder(
    column: $table.clave,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get posicion => $composableBuilder(
    column: $table.posicion,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AccesoRapidoTableOrderingComposer
    extends Composer<_$AppDatabase, $AccesoRapidoTable> {
  $$AccesoRapidoTableOrderingComposer({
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

  ColumnOrderings<String> get clave => $composableBuilder(
    column: $table.clave,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get posicion => $composableBuilder(
    column: $table.posicion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccesoRapidoTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccesoRapidoTable> {
  $$AccesoRapidoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clave =>
      $composableBuilder(column: $table.clave, builder: (column) => column);

  GeneratedColumn<int> get posicion =>
      $composableBuilder(column: $table.posicion, builder: (column) => column);
}

class $$AccesoRapidoTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccesoRapidoTable,
          AccesoRapidoRow,
          $$AccesoRapidoTableFilterComposer,
          $$AccesoRapidoTableOrderingComposer,
          $$AccesoRapidoTableAnnotationComposer,
          $$AccesoRapidoTableCreateCompanionBuilder,
          $$AccesoRapidoTableUpdateCompanionBuilder,
          (
            AccesoRapidoRow,
            BaseReferences<_$AppDatabase, $AccesoRapidoTable, AccesoRapidoRow>,
          ),
          AccesoRapidoRow,
          PrefetchHooks Function()
        > {
  $$AccesoRapidoTableTableManager(_$AppDatabase db, $AccesoRapidoTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccesoRapidoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccesoRapidoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccesoRapidoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> clave = const Value.absent(),
            Value<int> posicion = const Value.absent(),
          }) => AccesoRapidoCompanion(id: id, clave: clave, posicion: posicion),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String clave,
                required int posicion,
              }) => AccesoRapidoCompanion.insert(
                id: id,
                clave: clave,
                posicion: posicion,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccesoRapidoTable, AccesoRapidoRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AccesoRapidoTable,
                    AccesoRapidoRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccesoRapidoTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccesoRapidoTable,
      AccesoRapidoRow,
      $$AccesoRapidoTableFilterComposer,
      $$AccesoRapidoTableOrderingComposer,
      $$AccesoRapidoTableAnnotationComposer,
      $$AccesoRapidoTableCreateCompanionBuilder,
      $$AccesoRapidoTableUpdateCompanionBuilder,
      (
        AccesoRapidoRow,
        BaseReferences<_$AppDatabase, $AccesoRapidoTable, AccesoRapidoRow>,
      ),
      AccesoRapidoRow,
      PrefetchHooks Function()
    >;
typedef $$IntentosTableCreateCompanionBuilder = IntentosCompanion Function({
  Value<int> id,
  required String acorde,
  required String instrumento,
  required String modo,
  required bool acertado,
  required double calidad,
  required int duracionMs,
  required int enUtcMs,
});
typedef $$IntentosTableUpdateCompanionBuilder = IntentosCompanion Function({
  Value<int> id,
  Value<String> acorde,
  Value<String> instrumento,
  Value<String> modo,
  Value<bool> acertado,
  Value<double> calidad,
  Value<int> duracionMs,
  Value<int> enUtcMs,
});

class $$IntentosTableFilterComposer
    extends Composer<_$AppDatabase, $IntentosTable> {
  $$IntentosTableFilterComposer({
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

  ColumnFilters<String> get acorde => $composableBuilder(
    column: $table.acorde,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instrumento => $composableBuilder(
    column: $table.instrumento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modo => $composableBuilder(
    column: $table.modo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get acertado => $composableBuilder(
    column: $table.acertado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get calidad => $composableBuilder(
    column: $table.calidad,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get duracionMs => $composableBuilder(
    column: $table.duracionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get enUtcMs => $composableBuilder(
    column: $table.enUtcMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IntentosTableOrderingComposer
    extends Composer<_$AppDatabase, $IntentosTable> {
  $$IntentosTableOrderingComposer({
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

  ColumnOrderings<String> get acorde => $composableBuilder(
    column: $table.acorde,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instrumento => $composableBuilder(
    column: $table.instrumento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modo => $composableBuilder(
    column: $table.modo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get acertado => $composableBuilder(
    column: $table.acertado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get calidad => $composableBuilder(
    column: $table.calidad,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get duracionMs => $composableBuilder(
    column: $table.duracionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get enUtcMs => $composableBuilder(
    column: $table.enUtcMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IntentosTableAnnotationComposer
    extends Composer<_$AppDatabase, $IntentosTable> {
  $$IntentosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get acorde =>
      $composableBuilder(column: $table.acorde, builder: (column) => column);

  GeneratedColumn<String> get instrumento => $composableBuilder(
    column: $table.instrumento,
    builder: (column) => column,
  );

  GeneratedColumn<String> get modo =>
      $composableBuilder(column: $table.modo, builder: (column) => column);

  GeneratedColumn<bool> get acertado =>
      $composableBuilder(column: $table.acertado, builder: (column) => column);

  GeneratedColumn<double> get calidad =>
      $composableBuilder(column: $table.calidad, builder: (column) => column);

  GeneratedColumn<int> get duracionMs => $composableBuilder(
    column: $table.duracionMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get enUtcMs =>
      $composableBuilder(column: $table.enUtcMs, builder: (column) => column);
}

class $$IntentosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IntentosTable,
          IntentoRow,
          $$IntentosTableFilterComposer,
          $$IntentosTableOrderingComposer,
          $$IntentosTableAnnotationComposer,
          $$IntentosTableCreateCompanionBuilder,
          $$IntentosTableUpdateCompanionBuilder,
          (
            IntentoRow,
            BaseReferences<_$AppDatabase, $IntentosTable, IntentoRow>,
          ),
          IntentoRow,
          PrefetchHooks Function()
        > {
  $$IntentosTableTableManager(_$AppDatabase db, $IntentosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IntentosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IntentosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IntentosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> acorde = const Value.absent(),
                Value<String> instrumento = const Value.absent(),
                Value<String> modo = const Value.absent(),
                Value<bool> acertado = const Value.absent(),
                Value<double> calidad = const Value.absent(),
                Value<int> duracionMs = const Value.absent(),
                Value<int> enUtcMs = const Value.absent(),
              }) => IntentosCompanion(
                id: id,
                acorde: acorde,
                instrumento: instrumento,
                modo: modo,
                acertado: acertado,
                calidad: calidad,
                duracionMs: duracionMs,
                enUtcMs: enUtcMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String acorde,
                required String instrumento,
                required String modo,
                required bool acertado,
                required double calidad,
                required int duracionMs,
                required int enUtcMs,
              }) => IntentosCompanion.insert(
                id: id,
                acorde: acorde,
                instrumento: instrumento,
                modo: modo,
                acertado: acertado,
                calidad: calidad,
                duracionMs: duracionMs,
                enUtcMs: enUtcMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IntentosTable, IntentoRow>(table),
                  BaseReferences<_$AppDatabase, $IntentosTable, IntentoRow>(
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

typedef $$IntentosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IntentosTable,
      IntentoRow,
      $$IntentosTableFilterComposer,
      $$IntentosTableOrderingComposer,
      $$IntentosTableAnnotationComposer,
      $$IntentosTableCreateCompanionBuilder,
      $$IntentosTableUpdateCompanionBuilder,
      (IntentoRow, BaseReferences<_$AppDatabase, $IntentosTable, IntentoRow>),
      IntentoRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CancionesTableTableManager get canciones =>
      $$CancionesTableTableManager(_db, _db.canciones);
  $$AfinacionesMiasTableTableManager get afinacionesMias =>
      $$AfinacionesMiasTableTableManager(_db, _db.afinacionesMias);
  $$AccesoRapidoTableTableManager get accesoRapido =>
      $$AccesoRapidoTableTableManager(_db, _db.accesoRapido);
  $$IntentosTableTableManager get intentos =>
      $$IntentosTableTableManager(_db, _db.intentos);
}
