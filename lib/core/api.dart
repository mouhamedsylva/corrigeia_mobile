import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config.dart';
import 'database.dart';
import 'session.dart';

/// An error with a message ready to be shown to the teacher.
class ApiException implements Exception {
  const ApiException(this.message, {this.code, this.status});

  final String message;

  /// Stable code of the server, e.g. `rubric_locked`.
  final String? code;

  /// Null when the server could not be reached.
  final int? status;

  bool get isOffline => status == null;

  @override
  String toString() => message;
}

String messageOf(Object error) => error is ApiException
    ? error.message
    : 'Une erreur est survenue. Réessayez.';

final databaseProvider = Provider<LocalDatabase>((ref) {
  final db = LocalDatabase();
  ref.onDispose(db.close);
  return db;
});

final apiProvider = Provider<Api>(
  (ref) => Api(
    ref.watch(databaseProvider),
    tokens: () => ref.read(sessionProvider),
    onTokens: (t) => ref.read(sessionProvider.notifier).save(t),
    onReach: (ok) => ref.read(onlineProvider.notifier).report(ok),
  ),
);

/// Whether the last request reached the server.
final onlineProvider = NotifierProvider<Online, bool>(Online.new);

class Online extends Notifier<bool> {
  @override
  bool build() => true;

  void report(bool reached) => state = reached;
}

typedef Json = Map<String, dynamic>;

class Api {
  Api(
    this._db, {
    required this.tokens,
    required this.onTokens,
    required this.onReach,
    Dio? dio,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: '$apiUrl/api/v1',
               connectTimeout: const Duration(seconds: 12),
               receiveTimeout: const Duration(seconds: 40),
             ),
           );

  final LocalDatabase _db;
  final Dio _dio;
  final Tokens? Function() tokens;
  final Future<void> Function(Tokens?) onTokens;
  final void Function(bool reached) onReach;
  Future<void>? _refreshing;
  bool _reached = true;

  /// Reads a resource. On a slow network the last known version comes first,
  /// then the answer of the server; without network, only the former.
  Stream<dynamic> watch(String path) async* {
    // When the last request already failed, there is no point in waiting.
    final patience = Duration(milliseconds: _reached ? 2000 : 300);
    final request = _send('GET', path)..ignore();
    var shown = false;
    try {
      await request.timeout(patience);
    } on TimeoutException {
      if (await _db.cached(path) case final saved?) {
        yield saved;
        shown = true;
      }
    } on ApiException {
      // Handled below.
    }
    try {
      final body = await request;
      await _db.cache(path, body);
      yield body;
    } on ApiException catch (e) {
      if (!e.isOffline) rethrow;
      if (shown) return;
      final saved = await _db.cached(path);
      if (saved == null) rethrow;
      yield saved;
    }
  }

  Future<dynamic> post(String path, [Json? body]) =>
      _send('POST', path, data: body);
  Future<dynamic> put(String path, Json body) => _send('PUT', path, data: body);
  Future<dynamic> patch(String path, Json body) =>
      _send('PATCH', path, data: body);
  Future<void> delete(String path) => _send('DELETE', path);

  /// Sends photos, in page order.
  Future<dynamic> upload(
    String method,
    String path,
    List<String> files, [
    Map<String, String> fields = const {},
  ]) => _send(
    method,
    path,
    // Built again for each attempt: a form can only be sent once.
    buildData: () async => FormData.fromMap({
      ...fields,
      'pages': [
        for (final file in files)
          await MultipartFile.fromFile(file, filename: 'page.jpg'),
      ],
    }),
    timeout: const Duration(minutes: 3),
  );

  Future<Uint8List> download(String path) async => Uint8List.fromList(
    await _send('GET', path, responseType: .bytes) as List<int>,
  );

  void _report(bool reached) {
    _reached = reached;
    onReach(reached);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Object? data,
    Future<Object> Function()? buildData,
    ResponseType responseType = .json,
    Duration? timeout,
    bool retried = false,
  }) async {
    final session = tokens();
    final payload = buildData == null ? data : await buildData();
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: payload,
        options: Options(
          method: method,
          responseType: responseType,
          sendTimeout: timeout,
          receiveTimeout: timeout,
          headers: {
            if (session != null) 'Authorization': 'Bearer ${session.access}',
          },
        ),
      );
      _report(true);
      return response.data;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      _report(status != null);
      if (status == 401 && session != null && !retried) {
        await _refresh(session);
        return _send(
          method,
          path,
          data: data,
          buildData: buildData,
          responseType: responseType,
          timeout: timeout,
          retried: true,
        );
      }
      throw _toException(e);
    }
  }

  /// One refresh at a time: replaying a refresh token would close the session.
  Future<void> _refresh(Tokens used) {
    if (tokens() != used) return Future.value(); // Already renewed.
    return _refreshing ??= _renew(used).whenComplete(() => _refreshing = null);
  }

  Future<void> _renew(Tokens used) async {
    try {
      final response = await _dio.post<dynamic>(
        '/auth/refresh',
        data: {'refreshToken': used.refresh},
      );
      await onTokens((
        access: response.data['accessToken'] as String,
        refresh: response.data['refreshToken'] as String,
      ));
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 400) await onTokens(null);
      throw _toException(e);
    }
  }

  ApiException _toException(DioException e) {
    final response = e.response;
    if (response == null) {
      return const ApiException(
        'Pas de connexion. Vérifiez votre réseau puis réessayez.',
      );
    }
    final body = response.data;
    if (body is Map) {
      final errors = body['errors'];
      return ApiException(
        errors is List && errors.isNotEmpty
            ? errors.join('\n')
            : body['detail'] as String? ?? 'Une erreur est survenue.',
        code: body['code'] as String?,
        status: response.statusCode,
      );
    }
    return ApiException(
      'Le serveur a rencontré un problème. Réessayez dans un instant.',
      status: response.statusCode,
    );
  }
}
