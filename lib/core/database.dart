import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

enum CaptureState {
  /// Waiting for the network.
  waiting,

  /// Refused by the server: the teacher must decide.
  refused,
}

/// Copies photographed on this phone and not yet received by the server.
@DataClassName('PendingCapture')
class Captures extends Table {
  /// Sent with the photos: resending never creates a second copy.
  TextColumn get id => text()();
  TextColumn get assessmentId => text()();
  TextColumn get assessmentTitle => text()();
  TextColumn get studentId => text().nullable()();

  /// Files of the pages, in order.
  TextColumn get pages => text().map(const StringListConverter())();
  TextColumn get state =>
      textEnum<CaptureState>().withDefault(const Constant('waiting'))();
  TextColumn get error => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Last answer of the server for each address, to read without network.
@DataClassName('CachedResponse')
class Responses extends Table {
  TextColumn get url => text()();
  TextColumn get body => text()();

  @override
  Set<Column> get primaryKey => {url};
}

class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List<dynamic>).cast<String>();

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

@DriftDatabase(tables: [Captures, Responses])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'corrigeia'));

  @override
  int get schemaVersion => 1;

  Stream<List<PendingCapture>> watchCaptures() =>
      (select(captures)..orderBy([(c) => .asc(c.createdAt)])).watch();

  Future<PendingCapture?> nextCapture() =>
      (select(captures)
            ..where((c) => c.state.equalsValue(.waiting))
            ..orderBy([(c) => .asc(c.createdAt)])
            ..limit(1))
          .getSingleOrNull();

  Future<void> refuse(String id, String error) =>
      (update(captures)..where((c) => c.id.equals(id))).write(
        CapturesCompanion(state: const Value(.refused), error: Value(error)),
      );

  Future<void> retry(String id) =>
      (update(captures)..where((c) => c.id.equals(id))).write(
        const CapturesCompanion(state: Value(.waiting), error: Value(null)),
      );

  Future<void> removeCapture(String id) =>
      (delete(captures)..where((c) => c.id.equals(id))).go();

  Future<Object?> cached(String url) async {
    final row = await (select(
      responses,
    )..where((r) => r.url.equals(url))).getSingleOrNull();
    return row == null ? null : jsonDecode(row.body);
  }

  Future<void> cache(String url, Object? body) =>
      into(responses).insertOnConflictUpdate(
        ResponsesCompanion.insert(url: url, body: jsonEncode(body)),
      );

  Future<void> clear() => transaction(() async {
    await delete(captures).go();
    await delete(responses).go();
  });
}
