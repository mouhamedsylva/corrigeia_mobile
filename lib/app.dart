import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/api.dart';
import 'core/router.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'data/outbox.dart';

/// Unexpected errors have a vague message on screen: keep the real one in the
/// development logs.
final class ErrorLog extends ProviderObserver {
  const ErrorLog();

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    if (kDebugMode && error is! ApiException) {
      debugPrint('${context.provider}: $error\n$stackTrace');
    }
  }
}

class CorrigeApp extends ConsumerWidget {
  const CorrigeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Started with the app: copies left from last time are sent right away.
    ref.listen(outboxProvider, (_, _) {});
    ref.listen(sessionProvider, (before, now) {
      if (before == null && now != null) {
        unawaited(ref.read(outboxProvider.notifier).send());
      }
    });
    return MaterialApp.router(
      title: 'CorrigeIA',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(.light),
      darkTheme: buildTheme(.dark),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => AnnotatedRegion(
        value: systemBars(Theme.of(context).brightness),
        child: child!,
      ),
    );
  }
}
