import 'dart:async';
import 'dart:io';

import 'package:corrigeia/core/api.dart';
import 'package:corrigeia/core/database.dart';
import 'package:corrigeia/data/outbox.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'support/server.dart';

void main() {
  late Directory folder;
  late File photo;
  late StreamController<bool> network;
  late ProviderContainer container;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('outbox');
    photo = await File(p.join(folder.path, 'scan.jpg')).writeAsBytes([1, 2, 3]);
    network = StreamController();
  });
  tearDown(() async {
    container.dispose();
    await network.close();
    await folder.delete(recursive: true);
  });

  Outbox start(FakeServer server) {
    final captures = Directory(p.join(folder.path, 'captures'));
    container = ProviderContainer(
      overrides: [
        ...overridesFor(server, network: network.stream),
        captureFolderProvider.overrideWith((_) => captures.create()),
        photoShrinkerProvider.overrideWithValue(
          (from, to) => File(from).copy(to),
        ),
      ],
    );
    container.listen(outboxProvider, (_, _) {});
    return container.read(outboxProvider.notifier);
  }

  Future<void> add(Outbox outbox) => outbox.add(
    assessmentId: 'a1',
    assessmentTitle: 'Devoir',
    photos: [photo.path, photo.path],
    studentId: 's1',
  );
  Future<List<PendingCapture>> pending() =>
      container.read(databaseProvider).watchCaptures().first;
  List<String> files() => [
    for (final f in Directory(
      p.join(folder.path, 'captures'),
    ).listSync(recursive: true))
      if (f is File) p.basename(f.path),
  ];
  Future<void> until(FutureOr<bool> Function() done) async {
    for (var i = 0; i < 200; i++) {
      if (await done()) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('timeout');
  }

  Map<String, String> fields(RequestOptions r) =>
      Map.fromEntries((r.data as FormData).fields);

  test('sends the copy, then deletes its photos from the phone', () async {
    final server = FakeServer((_) => ok({'id': 'c1'}));
    await add(start(server));
    await until(() async => (await pending()).isEmpty && files().isEmpty);

    final request = server.requests.single;
    expect(request.path, '/assessments/a1/captures');
    expect((request.data as FormData).files, hasLength(2));
    expect(fields(request)['studentId'], 's1');
  });

  test('keeps the copy without network, and sends it when back', () async {
    final server = FakeServer((_) => null);
    await add(start(server));
    await until(() => server.requests.isNotEmpty);
    await until(() => !container.read(outboxProvider));
    expect(await pending(), hasLength(1));
    expect(files(), hasLength(2));

    server.answer = (_) => ok({'id': 'c1'});
    network.add(true);
    await until(() async => (await pending()).isEmpty);
    // Same identifier: the server recognises a copy that it already has.
    expect(
      server.requests.map((r) => fields(r)['captureId']).toSet(),
      hasLength(1),
    );
  });

  test('a refused copy is kept and does not block the next ones', () async {
    final server = FakeServer((_) => problem(422, 'bad_photo'));
    final outbox = start(server);
    await add(outbox);
    await until(() async => (await pending()).single.state == .refused);
    expect((await pending()).single.error, 'Refusé : bad_photo');
    expect(files(), hasLength(2));

    server.answer = (_) => ok({'id': 'c2'});
    await add(outbox);
    await until(() async => (await pending()).length == 1);

    await outbox.retry((await pending()).single);
    await until(() async => (await pending()).isEmpty);
  });

  test('signing out leaves nothing on the phone', () async {
    final outbox = start(FakeServer((_) => null));
    await add(outbox);
    await until(() => !container.read(outboxProvider));
    await outbox.clear();
    expect(await pending(), isEmpty);
    expect(Directory(p.join(folder.path, 'captures')).existsSync(), isFalse);
  });
}
