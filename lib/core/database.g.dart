// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $CapturesTable extends Captures
    with TableInfo<$CapturesTable, PendingCapture> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CapturesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assessmentIdMeta = const VerificationMeta(
    'assessmentId',
  );
  @override
  late final GeneratedColumn<String> assessmentId = GeneratedColumn<String>(
    'assessment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assessmentTitleMeta = const VerificationMeta(
    'assessmentTitle',
  );
  @override
  late final GeneratedColumn<String> assessmentTitle = GeneratedColumn<String>(
    'assessment_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _studentIdMeta = const VerificationMeta(
    'studentId',
  );
  @override
  late final GeneratedColumn<String> studentId = GeneratedColumn<String>(
    'student_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> pages =
      GeneratedColumn<String>(
        'pages',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<List<String>>($CapturesTable.$converterpages);
  @override
  late final GeneratedColumnWithTypeConverter<CaptureState, String> state =
      GeneratedColumn<String>(
        'state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('waiting'),
      ).withConverter<CaptureState>($CapturesTable.$converterstate);
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    assessmentId,
    assessmentTitle,
    studentId,
    pages,
    state,
    error,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'captures';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingCapture> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('assessment_id')) {
      context.handle(
        _assessmentIdMeta,
        assessmentId.isAcceptableOrUnknown(
          data['assessment_id']!,
          _assessmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_assessmentIdMeta);
    }
    if (data.containsKey('assessment_title')) {
      context.handle(
        _assessmentTitleMeta,
        assessmentTitle.isAcceptableOrUnknown(
          data['assessment_title']!,
          _assessmentTitleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_assessmentTitleMeta);
    }
    if (data.containsKey('student_id')) {
      context.handle(
        _studentIdMeta,
        studentId.isAcceptableOrUnknown(data['student_id']!, _studentIdMeta),
      );
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingCapture map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingCapture(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      assessmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assessment_id'],
      )!,
      assessmentTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assessment_title'],
      )!,
      studentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}student_id'],
      ),
      pages: $CapturesTable.$converterpages.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}pages'],
        )!,
      ),
      state: $CapturesTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}state'],
        )!,
      ),
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CapturesTable createAlias(String alias) {
    return $CapturesTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converterpages =
      const StringListConverter();
  static JsonTypeConverter2<CaptureState, String, String> $converterstate =
      const EnumNameConverter<CaptureState>(CaptureState.values);
}

class PendingCapture extends DataClass implements Insertable<PendingCapture> {
  /// Sent with the photos: resending never creates a second copy.
  final String id;
  final String assessmentId;
  final String assessmentTitle;
  final String? studentId;

  /// Files of the pages, in order.
  final List<String> pages;
  final CaptureState state;
  final String? error;
  final DateTime createdAt;
  const PendingCapture({
    required this.id,
    required this.assessmentId,
    required this.assessmentTitle,
    this.studentId,
    required this.pages,
    required this.state,
    this.error,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['assessment_id'] = Variable<String>(assessmentId);
    map['assessment_title'] = Variable<String>(assessmentTitle);
    if (!nullToAbsent || studentId != null) {
      map['student_id'] = Variable<String>(studentId);
    }
    {
      map['pages'] = Variable<String>(
        $CapturesTable.$converterpages.toSql(pages),
      );
    }
    {
      map['state'] = Variable<String>(
        $CapturesTable.$converterstate.toSql(state),
      );
    }
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CapturesCompanion toCompanion(bool nullToAbsent) {
    return CapturesCompanion(
      id: Value(id),
      assessmentId: Value(assessmentId),
      assessmentTitle: Value(assessmentTitle),
      studentId: studentId == null && nullToAbsent
          ? const Value.absent()
          : Value(studentId),
      pages: Value(pages),
      state: Value(state),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
      createdAt: Value(createdAt),
    );
  }

  factory PendingCapture.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingCapture(
      id: serializer.fromJson<String>(json['id']),
      assessmentId: serializer.fromJson<String>(json['assessmentId']),
      assessmentTitle: serializer.fromJson<String>(json['assessmentTitle']),
      studentId: serializer.fromJson<String?>(json['studentId']),
      pages: serializer.fromJson<List<String>>(json['pages']),
      state: $CapturesTable.$converterstate.fromJson(
        serializer.fromJson<String>(json['state']),
      ),
      error: serializer.fromJson<String?>(json['error']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'assessmentId': serializer.toJson<String>(assessmentId),
      'assessmentTitle': serializer.toJson<String>(assessmentTitle),
      'studentId': serializer.toJson<String?>(studentId),
      'pages': serializer.toJson<List<String>>(pages),
      'state': serializer.toJson<String>(
        $CapturesTable.$converterstate.toJson(state),
      ),
      'error': serializer.toJson<String?>(error),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PendingCapture copyWith({
    String? id,
    String? assessmentId,
    String? assessmentTitle,
    Value<String?> studentId = const Value.absent(),
    List<String>? pages,
    CaptureState? state,
    Value<String?> error = const Value.absent(),
    DateTime? createdAt,
  }) => PendingCapture(
    id: id ?? this.id,
    assessmentId: assessmentId ?? this.assessmentId,
    assessmentTitle: assessmentTitle ?? this.assessmentTitle,
    studentId: studentId.present ? studentId.value : this.studentId,
    pages: pages ?? this.pages,
    state: state ?? this.state,
    error: error.present ? error.value : this.error,
    createdAt: createdAt ?? this.createdAt,
  );
  PendingCapture copyWithCompanion(CapturesCompanion data) {
    return PendingCapture(
      id: data.id.present ? data.id.value : this.id,
      assessmentId: data.assessmentId.present
          ? data.assessmentId.value
          : this.assessmentId,
      assessmentTitle: data.assessmentTitle.present
          ? data.assessmentTitle.value
          : this.assessmentTitle,
      studentId: data.studentId.present ? data.studentId.value : this.studentId,
      pages: data.pages.present ? data.pages.value : this.pages,
      state: data.state.present ? data.state.value : this.state,
      error: data.error.present ? data.error.value : this.error,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingCapture(')
          ..write('id: $id, ')
          ..write('assessmentId: $assessmentId, ')
          ..write('assessmentTitle: $assessmentTitle, ')
          ..write('studentId: $studentId, ')
          ..write('pages: $pages, ')
          ..write('state: $state, ')
          ..write('error: $error, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    assessmentId,
    assessmentTitle,
    studentId,
    pages,
    state,
    error,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingCapture &&
          other.id == this.id &&
          other.assessmentId == this.assessmentId &&
          other.assessmentTitle == this.assessmentTitle &&
          other.studentId == this.studentId &&
          other.pages == this.pages &&
          other.state == this.state &&
          other.error == this.error &&
          other.createdAt == this.createdAt);
}

class CapturesCompanion extends UpdateCompanion<PendingCapture> {
  final Value<String> id;
  final Value<String> assessmentId;
  final Value<String> assessmentTitle;
  final Value<String?> studentId;
  final Value<List<String>> pages;
  final Value<CaptureState> state;
  final Value<String?> error;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const CapturesCompanion({
    this.id = const Value.absent(),
    this.assessmentId = const Value.absent(),
    this.assessmentTitle = const Value.absent(),
    this.studentId = const Value.absent(),
    this.pages = const Value.absent(),
    this.state = const Value.absent(),
    this.error = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CapturesCompanion.insert({
    required String id,
    required String assessmentId,
    required String assessmentTitle,
    this.studentId = const Value.absent(),
    required List<String> pages,
    this.state = const Value.absent(),
    this.error = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       assessmentId = Value(assessmentId),
       assessmentTitle = Value(assessmentTitle),
       pages = Value(pages);
  static Insertable<PendingCapture> custom({
    Expression<String>? id,
    Expression<String>? assessmentId,
    Expression<String>? assessmentTitle,
    Expression<String>? studentId,
    Expression<String>? pages,
    Expression<String>? state,
    Expression<String>? error,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (assessmentId != null) 'assessment_id': assessmentId,
      if (assessmentTitle != null) 'assessment_title': assessmentTitle,
      if (studentId != null) 'student_id': studentId,
      if (pages != null) 'pages': pages,
      if (state != null) 'state': state,
      if (error != null) 'error': error,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CapturesCompanion copyWith({
    Value<String>? id,
    Value<String>? assessmentId,
    Value<String>? assessmentTitle,
    Value<String?>? studentId,
    Value<List<String>>? pages,
    Value<CaptureState>? state,
    Value<String?>? error,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return CapturesCompanion(
      id: id ?? this.id,
      assessmentId: assessmentId ?? this.assessmentId,
      assessmentTitle: assessmentTitle ?? this.assessmentTitle,
      studentId: studentId ?? this.studentId,
      pages: pages ?? this.pages,
      state: state ?? this.state,
      error: error ?? this.error,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (assessmentId.present) {
      map['assessment_id'] = Variable<String>(assessmentId.value);
    }
    if (assessmentTitle.present) {
      map['assessment_title'] = Variable<String>(assessmentTitle.value);
    }
    if (studentId.present) {
      map['student_id'] = Variable<String>(studentId.value);
    }
    if (pages.present) {
      map['pages'] = Variable<String>(
        $CapturesTable.$converterpages.toSql(pages.value),
      );
    }
    if (state.present) {
      map['state'] = Variable<String>(
        $CapturesTable.$converterstate.toSql(state.value),
      );
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CapturesCompanion(')
          ..write('id: $id, ')
          ..write('assessmentId: $assessmentId, ')
          ..write('assessmentTitle: $assessmentTitle, ')
          ..write('studentId: $studentId, ')
          ..write('pages: $pages, ')
          ..write('state: $state, ')
          ..write('error: $error, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ResponsesTable extends Responses
    with TableInfo<$ResponsesTable, CachedResponse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ResponsesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  List<GeneratedColumn> get $columns => [url, body];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'responses';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedResponse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {url};
  @override
  CachedResponse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedResponse(
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
    );
  }

  @override
  $ResponsesTable createAlias(String alias) {
    return $ResponsesTable(attachedDatabase, alias);
  }
}

class CachedResponse extends DataClass implements Insertable<CachedResponse> {
  final String url;
  final String body;
  const CachedResponse({required this.url, required this.body});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['url'] = Variable<String>(url);
    map['body'] = Variable<String>(body);
    return map;
  }

  ResponsesCompanion toCompanion(bool nullToAbsent) {
    return ResponsesCompanion(url: Value(url), body: Value(body));
  }

  factory CachedResponse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedResponse(
      url: serializer.fromJson<String>(json['url']),
      body: serializer.fromJson<String>(json['body']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'url': serializer.toJson<String>(url),
      'body': serializer.toJson<String>(body),
    };
  }

  CachedResponse copyWith({String? url, String? body}) =>
      CachedResponse(url: url ?? this.url, body: body ?? this.body);
  CachedResponse copyWithCompanion(ResponsesCompanion data) {
    return CachedResponse(
      url: data.url.present ? data.url.value : this.url,
      body: data.body.present ? data.body.value : this.body,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedResponse(')
          ..write('url: $url, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(url, body);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedResponse &&
          other.url == this.url &&
          other.body == this.body);
}

class ResponsesCompanion extends UpdateCompanion<CachedResponse> {
  final Value<String> url;
  final Value<String> body;
  final Value<int> rowid;
  const ResponsesCompanion({
    this.url = const Value.absent(),
    this.body = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ResponsesCompanion.insert({
    required String url,
    required String body,
    this.rowid = const Value.absent(),
  }) : url = Value(url),
       body = Value(body);
  static Insertable<CachedResponse> custom({
    Expression<String>? url,
    Expression<String>? body,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (url != null) 'url': url,
      if (body != null) 'body': body,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ResponsesCompanion copyWith({
    Value<String>? url,
    Value<String>? body,
    Value<int>? rowid,
  }) {
    return ResponsesCompanion(
      url: url ?? this.url,
      body: body ?? this.body,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ResponsesCompanion(')
          ..write('url: $url, ')
          ..write('body: $body, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalDatabase extends GeneratedDatabase {
  _$LocalDatabase(QueryExecutor e) : super(e);
  $LocalDatabaseManager get managers => $LocalDatabaseManager(this);
  late final $CapturesTable captures = $CapturesTable(this);
  late final $ResponsesTable responses = $ResponsesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [captures, responses];
}

typedef $$CapturesTableCreateCompanionBuilder =
    CapturesCompanion Function({
      required String id,
      required String assessmentId,
      required String assessmentTitle,
      Value<String?> studentId,
      required List<String> pages,
      Value<CaptureState> state,
      Value<String?> error,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$CapturesTableUpdateCompanionBuilder =
    CapturesCompanion Function({
      Value<String> id,
      Value<String> assessmentId,
      Value<String> assessmentTitle,
      Value<String?> studentId,
      Value<List<String>> pages,
      Value<CaptureState> state,
      Value<String?> error,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$CapturesTableFilterComposer
    extends Composer<_$LocalDatabase, $CapturesTable> {
  $$CapturesTableFilterComposer({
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

  ColumnFilters<String> get assessmentId => $composableBuilder(
    column: $table.assessmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assessmentTitle => $composableBuilder(
    column: $table.assessmentTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get pages => $composableBuilder(
    column: $table.pages,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<CaptureState, CaptureState, String>
  get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CapturesTableOrderingComposer
    extends Composer<_$LocalDatabase, $CapturesTable> {
  $$CapturesTableOrderingComposer({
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

  ColumnOrderings<String> get assessmentId => $composableBuilder(
    column: $table.assessmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assessmentTitle => $composableBuilder(
    column: $table.assessmentTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pages => $composableBuilder(
    column: $table.pages,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CapturesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $CapturesTable> {
  $$CapturesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get assessmentId => $composableBuilder(
    column: $table.assessmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get assessmentTitle => $composableBuilder(
    column: $table.assessmentTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get studentId =>
      $composableBuilder(column: $table.studentId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get pages =>
      $composableBuilder(column: $table.pages, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CaptureState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CapturesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $CapturesTable,
          PendingCapture,
          $$CapturesTableFilterComposer,
          $$CapturesTableOrderingComposer,
          $$CapturesTableAnnotationComposer,
          $$CapturesTableCreateCompanionBuilder,
          $$CapturesTableUpdateCompanionBuilder,
          (
            PendingCapture,
            BaseReferences<_$LocalDatabase, $CapturesTable, PendingCapture>,
          ),
          PendingCapture,
          PrefetchHooks Function()
        > {
  $$CapturesTableTableManager(_$LocalDatabase db, $CapturesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CapturesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CapturesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CapturesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> assessmentId = const Value.absent(),
                Value<String> assessmentTitle = const Value.absent(),
                Value<String?> studentId = const Value.absent(),
                Value<List<String>> pages = const Value.absent(),
                Value<CaptureState> state = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CapturesCompanion(
                id: id,
                assessmentId: assessmentId,
                assessmentTitle: assessmentTitle,
                studentId: studentId,
                pages: pages,
                state: state,
                error: error,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String assessmentId,
                required String assessmentTitle,
                Value<String?> studentId = const Value.absent(),
                required List<String> pages,
                Value<CaptureState> state = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CapturesCompanion.insert(
                id: id,
                assessmentId: assessmentId,
                assessmentTitle: assessmentTitle,
                studentId: studentId,
                pages: pages,
                state: state,
                error: error,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CapturesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $CapturesTable,
      PendingCapture,
      $$CapturesTableFilterComposer,
      $$CapturesTableOrderingComposer,
      $$CapturesTableAnnotationComposer,
      $$CapturesTableCreateCompanionBuilder,
      $$CapturesTableUpdateCompanionBuilder,
      (
        PendingCapture,
        BaseReferences<_$LocalDatabase, $CapturesTable, PendingCapture>,
      ),
      PendingCapture,
      PrefetchHooks Function()
    >;
typedef $$ResponsesTableCreateCompanionBuilder =
    ResponsesCompanion Function({
      required String url,
      required String body,
      Value<int> rowid,
    });
typedef $$ResponsesTableUpdateCompanionBuilder =
    ResponsesCompanion Function({
      Value<String> url,
      Value<String> body,
      Value<int> rowid,
    });

class $$ResponsesTableFilterComposer
    extends Composer<_$LocalDatabase, $ResponsesTable> {
  $$ResponsesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ResponsesTableOrderingComposer
    extends Composer<_$LocalDatabase, $ResponsesTable> {
  $$ResponsesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ResponsesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $ResponsesTable> {
  $$ResponsesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);
}

class $$ResponsesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $ResponsesTable,
          CachedResponse,
          $$ResponsesTableFilterComposer,
          $$ResponsesTableOrderingComposer,
          $$ResponsesTableAnnotationComposer,
          $$ResponsesTableCreateCompanionBuilder,
          $$ResponsesTableUpdateCompanionBuilder,
          (
            CachedResponse,
            BaseReferences<_$LocalDatabase, $ResponsesTable, CachedResponse>,
          ),
          CachedResponse,
          PrefetchHooks Function()
        > {
  $$ResponsesTableTableManager(_$LocalDatabase db, $ResponsesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ResponsesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ResponsesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ResponsesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> url = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ResponsesCompanion(url: url, body: body, rowid: rowid),
          createCompanionCallback:
              ({
                required String url,
                required String body,
                Value<int> rowid = const Value.absent(),
              }) =>
                  ResponsesCompanion.insert(url: url, body: body, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ResponsesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $ResponsesTable,
      CachedResponse,
      $$ResponsesTableFilterComposer,
      $$ResponsesTableOrderingComposer,
      $$ResponsesTableAnnotationComposer,
      $$ResponsesTableCreateCompanionBuilder,
      $$ResponsesTableUpdateCompanionBuilder,
      (
        CachedResponse,
        BaseReferences<_$LocalDatabase, $ResponsesTable, CachedResponse>,
      ),
      CachedResponse,
      PrefetchHooks Function()
    >;

class $LocalDatabaseManager {
  final _$LocalDatabase _db;
  $LocalDatabaseManager(this._db);
  $$CapturesTableTableManager get captures =>
      $$CapturesTableTableManager(_db, _db.captures);
  $$ResponsesTableTableManager get responses =>
      $$ResponsesTableTableManager(_db, _db.responses);
}
