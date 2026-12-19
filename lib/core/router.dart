import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/account/account_screen.dart';
import '../features/assessment/assessment_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/capture/capture_screen.dart';
import '../features/classes/classes_screen.dart';
import '../features/gradebook/gradebook_screen.dart';
import '../features/home/home_screen.dart';
import '../features/review/review_screen.dart';
import '../features/rubric/rubric_screen.dart';
import '../widgets/shell.dart';
import 'session.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final root = GlobalKey<NavigatorState>();
  final signedIn = ValueNotifier(ref.read(sessionProvider) != null);
  ref.listen(sessionProvider, (_, s) => signedIn.value = s != null);

  String id(GoRouterState state) => state.pathParameters['id']!;
  // Over the tabs: these screens need the whole height.
  GoRoute page(String path, Widget Function(String id) build) => GoRoute(
    path: path,
    parentNavigatorKey: root,
    // A new key per copy, so that the next copy starts afresh.
    builder: (_, state) =>
        KeyedSubtree(key: ValueKey(state.uri), child: build(id(state))),
  );

  final router = GoRouter(
    navigatorKey: root,
    refreshListenable: signedIn,
    redirect: (_, state) {
      final atLogin = state.matchedLocation == '/login';
      if (!signedIn.value) return atLogin ? null : '/login';
      return atLogin ? '/' : null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => Shell(shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/classes',
                builder: (_, _) => const ClassesScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => ClassroomScreen(id: id(state)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/account',
                builder: (_, _) => const AccountScreen(),
              ),
            ],
          ),
        ],
      ),
      page('/assessments/:id', (id) => AssessmentScreen(id: id)),
      page('/assessments/:id/rubric', (id) => RubricScreen(assessmentId: id)),
      page('/assessments/:id/capture', (id) => CaptureScreen(assessmentId: id)),
      page(
        '/assessments/:id/gradebook',
        (id) => GradebookScreen(assessmentId: id),
      ),
      page('/submissions/:id', (id) => ReviewScreen(id: id)),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    signedIn.dispose();
  });
  return router;
});
