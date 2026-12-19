import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/database.dart';
import 'providers.dart';

/// Copies still on the phone, oldest first.
final pendingCapturesProvider = StreamProvider<List<PendingCapture>>(
  (ref) => ref.watch(databaseProvider).watchCaptures(),
);

/// Makes a photo light enough for a mobile network, still easy to read.
typedef PhotoShrinker = Future<void> Function(String source, String target);

final photoShrinkerProvider = Provider<PhotoShrinker>((_) => shrinkPhoto);

Future<void> shrinkPhoto(String source, String target) async {
  final result = await FlutterImageCompress.compressAndGetFile(
    source,
    target,
    // Smallest side: an A4 page comes out at about 1200 × 1700.
    minWidth: 1200,
    minHeight: 1200,
    quality: 80,
  );
  if (result == null) await File(source).copy(target);
}

final captureFolderProvider = FutureProvider<Directory>((_) async {
  final support = await getApplicationSupportDirectory();
  return Directory(p.join(support.path, 'captures')).create(recursive: true);
});

/// Tells when the network comes back.
final networkProvider = Provider<Stream<bool>>(
  (_) => Connectivity().onConnectivityChanged.map(
    (results) => !results.contains(ConnectivityResult.none),
  ),
);

/// True while photos are being sent.
final outboxProvider = NotifierProvider<Outbox, bool>(Outbox.new);

/// Keeps the photographed copies safe on the phone and sends them, one by one,
/// as soon as the network allows it.
class Outbox extends Notifier<bool> {
  static const _retryEvery = Duration(seconds: 30);
  Timer? _retry;

  @override
  bool build() {
    final network = ref.read(networkProvider).listen((online) {
      if (online) unawaited(send());
    }, onError: (_) {});
    ref.onDispose(() {
      _retry?.cancel();
      unawaited(network.cancel());
    });
    scheduleMicrotask(send);
    return false;
  }

  LocalDatabase get _db => ref.read(databaseProvider);

  Future<Directory> _folderOf(String id) async => Directory(
    p.join((await ref.read(captureFolderProvider.future)).path, id),
  );

  /// Saves the photos first, then tries to send them.
  Future<void> add({
    required String assessmentId,
    required String assessmentTitle,
    required List<String> photos,
    String? studentId,
  }) async {
    final id = const Uuid().v4();
    final folder = await (await _folderOf(id)).create(recursive: true);
    final shrink = ref.read(photoShrinkerProvider);
    // Names only: on iOS the folder of the app moves at each update.
    final names = [for (final (i, _) in photos.indexed) '$i.jpg'];
    for (final (i, photo) in photos.indexed) {
      await shrink(photo, p.join(folder.path, names[i]));
    }
    await _db
        .into(_db.captures)
        .insert(
          CapturesCompanion.insert(
            id: id,
            assessmentId: assessmentId,
            assessmentTitle: assessmentTitle,
            studentId: Value(studentId),
            pages: names,
          ),
        );
    unawaited(send());
  }

  Future<void> send() async {
    if (!ref.mounted || state) return;
    if (ref.read(apiProvider).tokens() == null) return;
    state = true;
    _retry?.cancel();
    try {
      while (ref.mounted) {
        final capture = await _db.nextCapture();
        if (capture == null || !await _sendOne(capture)) break;
      }
    } finally {
      if (ref.mounted) state = false;
    }
  }

  /// False when there is no point in trying the next one now.
  Future<bool> _sendOne(PendingCapture capture) async {
    final folder = await _folderOf(capture.id);
    try {
      await ref
          .read(apiProvider)
          .upload(
            'POST',
            '/assessments/${capture.assessmentId}/captures',
            [for (final name in capture.pages) p.join(folder.path, name)],
            {'captureId': capture.id, 'studentId': ?capture.studentId},
          );
      await discard(capture);
      if (!ref.mounted) return false;
      ref.invalidate(copiesProvider(capture.assessmentId));
      ref.invalidate(overviewProvider);
      return true;
    } on ApiException catch (e) {
      final status = e.status;
      // Network down, server in trouble, too many requests or signed out: the
      // copy is fine, only the moment is wrong.
      if (status == null || status >= 500 || status == 429 || status == 401) {
        if (ref.mounted) _retry = Timer(_retryEvery, send);
        return false;
      }
      await _db.refuse(capture.id, e.message);
      return true;
    } on FileSystemException {
      await _db.refuse(capture.id, 'Photo introuvable sur le téléphone.');
      return true;
    }
  }

  Future<void> retry(PendingCapture capture) async {
    await _db.retry(capture.id);
    unawaited(send());
  }

  Future<void> discard(PendingCapture capture) async {
    final folder = await _folderOf(capture.id);
    await _db.removeCapture(capture.id);
    await _delete(folder);
  }

  /// When signing out: nothing of this teacher stays on the phone.
  Future<void> clear() async {
    await _db.clear();
    await _delete(await ref.read(captureFolderProvider.future));
  }

  Future<void> _delete(Directory folder) async {
    try {
      await folder.delete(recursive: true);
    } on FileSystemException {
      // Already gone.
    }
  }
}
