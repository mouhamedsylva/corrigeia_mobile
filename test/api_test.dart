import 'package:corrigeia/core/api.dart';
import 'package:corrigeia/core/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/server.dart';

void main() {
  (ProviderContainer, Api) start(FakeServer server) {
    final container = ProviderContainer.test(overrides: overridesFor(server));
    return (container, container.read(apiProvider));
  }

  test('requests sent together share a single token renewal', () async {
    final server = FakeServer((r) {
      if (r.path == '/auth/refresh') {
        return ok({'accessToken': 'access-2', 'refreshToken': 'refresh-2'});
      }
      return r.headers['Authorization'] == 'Bearer access-2'
          ? ok({'path': r.path})
          : problem(401, 'unauthorized');
    });
    final (container, api) = start(server);

    final bodies = await Future.wait([
      api.watch('/a').last,
      api.watch('/b').last,
    ]);

    expect(bodies, [
      {'path': '/a'},
      {'path': '/b'},
    ]);
    expect(server.log.where((l) => l.contains('refresh')), hasLength(1));
    expect(container.read(sessionProvider)?.refresh, 'refresh-2');
  });

  test('a session closed by the server signs the teacher out', () async {
    final (container, api) = start(
      FakeServer((_) => problem(401, 'unauthorized')),
    );
    await expectLater(api.watch('/a').last, throwsA(isA<ApiException>()));
    expect(container.read(sessionProvider), isNull);
  });

  test('a renewal without network keeps the session', () async {
    final (container, api) = start(
      FakeServer(
        (r) => r.path == '/auth/refresh' ? null : problem(401, 'unauthorized'),
      ),
    );
    await expectLater(api.watch('/a').last, throwsA(isA<ApiException>()));
    expect(container.read(sessionProvider), isNotNull);
  });

  test('without network, gives the last known answer', () async {
    final server = FakeServer((_) => ok([1, 2]));
    final (container, api) = start(server);
    await api.watch('/a').last;
    server.answer = (_) => null;

    expect(await api.watch('/a').last, [1, 2]);
    expect(container.read(onlineProvider), isFalse);
    await expectLater(
      api.watch('/never-seen').last,
      throwsA(isA<ApiException>().having((e) => e.isOffline, 'offline', true)),
    );
  });

  test('on a slow network, the last known answer comes first', () async {
    final server = FakeServer((_) => ok('old'));
    final (_, api) = start(server);
    await api.watch('/a').last;
    server.answer = (_) async {
      await Future<void>.delayed(const Duration(milliseconds: 2300));
      return ok('new');
    };
    expect(await api.watch('/a').toList(), ['old', 'new']);
  });

  test('shows the message of the server', () async {
    final (_, api) = start(FakeServer((_) => problem(409, 'rubric_locked')));
    await expectLater(
      api.post('/a'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'rubric_locked')
            .having((e) => e.message, 'message', 'Refusé : rubric_locked'),
      ),
    );
  });
}
