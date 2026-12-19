import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:corrigeia/core/api.dart';
import 'package:corrigeia/core/database.dart';
import 'package:corrigeia/core/session.dart';
import 'package:corrigeia/data/outbox.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart';

typedef Reply = ({int status, Object? body});
Reply ok(Object? body) => (status: 200, body: body);
Reply problem(int status, String code) =>
    (status: status, body: {'code': code, 'detail': 'Refusé : $code'});

/// Answers in place of the API. A null reply means that the network is down.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.answer);
  FutureOr<Reply?> Function(RequestOptions request) answer;
  final requests = <RequestOptions>[];

  Iterable<String> get log => requests.map((r) => '${r.method} ${r.path}');

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await requestStream?.drain<void>();
    final reply = await answer(options);
    if (reply == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'no network',
      );
    }
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class MemoryTokens implements TokenStore {
  Tokens? tokens;

  @override
  Future<Tokens?> read() async => tokens;

  @override
  Future<void> write(Tokens? value) async => tokens = value;
}

/// Everything that touches the phone or the network, replaced.
List<Override> overridesFor(
  FakeServer server, {
  Tokens? tokens = (access: 'access-1', refresh: 'refresh-1'),
  Stream<bool> network = const Stream.empty(),
}) => [
  initialTokensProvider.overrideWithValue(tokens),
  tokenStoreProvider.overrideWithValue(MemoryTokens()),
  databaseProvider.overrideWith((ref) {
    final db = LocalDatabase(NativeDatabase.memory());
    ref.onDispose(db.close);
    return db;
  }),
  networkProvider.overrideWithValue(network),
  apiProvider.overrideWith(
    (ref) => Api(
      ref.watch(databaseProvider),
      tokens: () => ref.read(sessionProvider),
      onTokens: (t) => ref.read(sessionProvider.notifier).save(t),
      onReach: (ok) => ref.read(onlineProvider.notifier).report(ok),
      dio: Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server,
    ),
  ),
];
