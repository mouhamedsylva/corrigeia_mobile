import 'dart:convert';

import 'package:corrigeia/app.dart';
import 'package:corrigeia/core/router.dart';
import 'package:corrigeia/widgets/score_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'support/school.dart';
import 'support/server.dart';

/// Pictures of every screen, to look at the design:
/// flutter test test/screens_test.dart --update-goldens --dart-define=PICTURES=true
const _pictures = bool.fromEnvironment('PICTURES');

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    // The real fonts: line breaks and overflows are those of the phone.
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json'))
            as List<dynamic>;
    for (final family in manifest) {
      final loader = FontLoader(family['family'] as String);
      for (final font in family['fonts'] as List<dynamic>) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }
  });

  ProviderContainer? running;

  /// Closes the app at the end: no timer may outlive it.
  void testScreen(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        await body(tester);
        await tester.pumpWidget(const SizedBox());
        running?.dispose();
        await tester.pump(const Duration(seconds: 1));
      });

  Future<(FakeServer, ProviderContainer)> open(
    WidgetTester tester,
    String path, {
    School? school,
    bool signedIn = true,
    Size size = const Size(390, 844),
    Brightness brightness = .light,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    tester.platformDispatcher
      ..platformBrightnessTestValue = brightness
      ..textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final server = FakeServer((school ?? School()).answer);
    final container = ProviderContainer(
      overrides: overridesFor(
        server,
        tokens: signedIn ? (access: 'a', refresh: 'r') : null,
      ),
      retry: (_, _) => null,
    );
    running = container;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const CorrigeApp(),
      ),
    );
    await settle(tester);
    if (path != '/') {
      container.read(routerProvider).go(path);
      await settle(tester);
    }
    return (server, container);
  }

  Future<void> picture(String name) async {
    if (!_pictures) return;
    await expectLater(
      find.byType(CorrigeApp),
      matchesGoldenFile('pictures/$name.png'),
    );
  }

  const screens = {
    'home': '/',
    'classes': '/classes',
    'classroom': '/classes/k1',
    'account': '/account',
    'assessment': '/assessments/a1',
    'draft': '/assessments/a2',
    'rubric': '/assessments/a2/rubric',
    'gradebook': '/assessments/a1/gradebook',
    'review': '/submissions/c1',
  };

  // An overflow makes the test fail by itself.
  for (final MapEntry(key: name, value: path) in screens.entries) {
    testScreen('$name fits phones, tablets and large text', (tester) async {
      await open(tester, path);
      expect(find.text('Réessayer'), findsNothing);
      await picture(name);
    });
    testScreen('$name in the dark', (tester) async {
      await open(tester, path, brightness: .dark);
      await picture('$name-dark');
    });
    testScreen('$name on a small phone with large text', (tester) async {
      await open(tester, path, size: const Size(320, 568), textScale: 1.5);
      await picture('$name-small');
    });
    testScreen('$name on a tablet', (tester) async {
      await open(tester, path, size: const Size(1100, 800));
      await picture('$name-tablet');
    });
  }

  testScreen('a new teacher sees what to do first', (tester) async {
    await open(tester, '/', school: School(empty: true));
    expect(find.text('Créer ma classe'), findsOneWidget);
    await picture('first-steps');
  });

  testScreen('signs in with a code', (tester) async {
    final (server, _) = await open(tester, '/', signedIn: false);
    await picture('login');
    await tester.enterText(find.byType(TextFormField), '77 123 45');
    await tester.tap(find.text('Recevoir mon code'));
    await settle(tester);
    expect(find.textContaining('Numéro incomplet'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '77 123 45 67');
    await tester.tap(find.text('Recevoir mon code'));
    await settle(tester);
    expect(server.requests.last.data, {
      'channel': 'whatsapp',
      'destination': '+221771234567',
    });
    expect(find.text('Code à 6 chiffres'), findsOneWidget);
    await picture('login-code');
  });

  testScreen('the teacher corrects a mark, then validates', (tester) async {
    final (server, _) = await open(tester, '/submissions/c1');
    ScoreMark mark() => tester.widget(find.byType(ScoreMark));
    expect((mark().score, mark().validated), (14.5, false));

    await tester.scrollUntilVisible(
      find.text('L’IA hésite : à vérifier'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    final plus = find.descendant(
      of: find.byKey(const ValueKey('q2')),
      matching: find.byIcon(Icons.add),
    );
    await tester.ensureVisible(plus);
    await tester.pump();
    await tester.tap(plus);
    await tester.pump();
    await tester.tap(plus);
    await tester.pump();
    // Validating does not wait for the delayed save: it sends it first.
    await tester.tap(find.text('Valider la note'));
    await settle(tester);

    expect(
      server.log.where((l) => !l.startsWith('GET')),
      ['PUT /submissions/c1/scores/q2', 'POST /submissions/c1/validate'],
      reason: 'two taps make one request',
    );
    expect(server.requests.firstWhere((r) => r.method == 'PUT').data, {
      'points': 3.0,
    });
    expect((mark().score, mark().validated), (15.0, true));
    expect(find.text('Copie suivante'), findsOneWidget);
    await picture('review-validated');
  });

  testScreen('a change is not lost when leaving at once', (tester) async {
    final (server, container) = await open(tester, '/submissions/c1');
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('q2')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    final plus = find.descendant(
      of: find.byKey(const ValueKey('q2')),
      matching: find.byIcon(Icons.add),
    );
    await tester.ensureVisible(plus);
    await tester.pump();
    await tester.tap(plus);
    container.read(routerProvider).go('/');
    await settle(tester);
    expect(server.log, contains('PUT /submissions/c1/scores/q2'));
  });

  testScreen('the rubric locks only with the right total', (tester) async {
    await open(tester, '/assessments/a2/rubric');
    expect(find.text('Il manque 1,5 point'), findsOneWidget);
    final lock = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Verrouiller'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(lock.onPressed, isNull);

    await tester.tap(find.text('1.a'));
    await settle(tester);
    expect(find.text('Réponse attendue'), findsOneWidget);
    await picture('question-form');
  });
}

/// Like pumpAndSettle, which would never end with a progress indicator.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
