import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

typedef Tokens = ({String access, String refresh});

/// The account behind an access token (a JWT).
String teacherIdOf(Tokens tokens) {
  final payload = base64Url.normalize(tokens.access.split('.')[1]);
  final claims = jsonDecode(utf8.decode(base64Url.decode(payload)));
  return claims['sub'] as String;
}

/// Tokens in the phone's secure storage (Keystore / Keychain).
class TokenStore {
  const TokenStore([this._storage = const FlutterSecureStorage()]);
  final FlutterSecureStorage _storage;

  Future<Tokens?> read() async {
    try {
      final access = await _storage.read(key: 'access');
      final refresh = await _storage.read(key: 'refresh');
      if (access == null || refresh == null) return null;
      return (access: access, refresh: refresh);
    } catch (_) {
      // Unreadable after a system restore: the teacher signs in again.
      return null;
    }
  }

  Future<void> write(Tokens? tokens) async {
    if (tokens == null) return _storage.deleteAll();
    await _storage.write(key: 'access', value: tokens.access);
    await _storage.write(key: 'refresh', value: tokens.refresh);
  }
}

final tokenStoreProvider = Provider((_) => const TokenStore());

/// Read from the phone before the first frame; overridden in `main`.
final initialTokensProvider = Provider<Tokens?>((_) => null);

/// Null when signed out.
final sessionProvider = NotifierProvider<Session, Tokens?>(Session.new);

class Session extends Notifier<Tokens?> {
  @override
  Tokens? build() => ref.read(initialTokensProvider);

  Future<void> save(Tokens? tokens) async {
    // Stored first: a refresh token works only once, it must not be lost.
    await ref.read(tokenStoreProvider).write(tokens);
    state = tokens;
  }
}
