import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api.dart';
import 'models.dart';

/// How often the screens look at the progress of the AI.
const _pollEvery = Duration(seconds: 4);

/// Reads a resource, again and again while the AI works on it.
Stream<T> _read<T>(
  Ref ref,
  String path,
  T Function(dynamic body) convert, {
  bool Function(T data)? running,
}) async* {
  var again = false;
  await for (final body in ref.watch(apiProvider).watch(path)) {
    final data = convert(body);
    again = running?.call(data) ?? false;
    yield data;
  }
  if (again) {
    final timer = Timer(_pollEvery, ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
}

T Function(dynamic) _one<T>(T Function(Json) convert) =>
    (body) => convert(body as Json);

List<T> Function(dynamic) _many<T>(T Function(Json) convert) =>
    (body) => [for (final item in body as List<dynamic>) convert(item as Json)];

final overviewProvider = StreamProvider.autoDispose<List<AssessmentSummary>>(
  (ref) => _read(ref, '/assessments', _many(AssessmentSummary.fromJson)),
);

final classroomsProvider = StreamProvider.autoDispose<List<Classroom>>(
  (ref) => _read(ref, '/classrooms', _many(Classroom.fromJson)),
);

final classroomProvider = StreamProvider.autoDispose.family<Classroom, String>(
  (ref, id) => _read(ref, '/classrooms/$id', _one(Classroom.fromJson)),
);

final studentsProvider = StreamProvider.autoDispose
    .family<List<Student>, String>(
      (ref, classroomId) => _read(
        ref,
        '/classrooms/$classroomId/students',
        _many(Student.fromJson),
      ),
    );

final assessmentProvider = StreamProvider.autoDispose
    .family<Assessment, String>(
      (ref, id) => _read(
        ref,
        '/assessments/$id',
        _one(Assessment.fromJson),
        running: (a) => a.extraction.isRunning,
      ),
    );

final rubricProvider = StreamProvider.autoDispose.family<Rubric, String>(
  (ref, assessmentId) =>
      _read(ref, '/assessments/$assessmentId/rubric', _one(Rubric.fromJson)),
);

final copiesProvider = StreamProvider.autoDispose
    .family<List<CopySummary>, String>(
      (ref, assessmentId) => _read(
        ref,
        '/assessments/$assessmentId/submissions',
        _many(CopySummary.fromJson),
        running: (copies) => copies.any((c) => c.ai.isRunning),
      ),
    );

final copyProvider = StreamProvider.autoDispose.family<Copy, String>(
  (ref, id) => _read(
    ref,
    '/submissions/$id',
    _one(Copy.fromJson),
    running: (copy) => copy.ai.isRunning,
  ),
);

final copyPagesProvider = StreamProvider.autoDispose
    .family<List<PagePhoto>, String>(
      (ref, id) =>
          _read(ref, '/submissions/$id/pages', _many(PagePhoto.fromJson)),
    );

final gradebookProvider = StreamProvider.autoDispose.family<Gradebook, String>(
  (ref, assessmentId) => _read(
    ref,
    '/assessments/$assessmentId/gradebook',
    _one(Gradebook.fromJson),
  ),
);

final profileProvider = StreamProvider.autoDispose<Profile>(
  (ref) => _read(ref, '/me', _one(Profile.fromJson)),
);

final usageProvider = StreamProvider.autoDispose<Usage>(
  (ref) => _read(
    ref,
    '/me/usage',
    (body) => (used: body['used'] as int, limit: body['limit'] as int),
  ),
);

/// After a change to the copies of an assessment.
void refreshAssessment(WidgetRef ref, String assessmentId) {
  ref.invalidate(copiesProvider(assessmentId));
  ref.invalidate(gradebookProvider(assessmentId));
  ref.invalidate(assessmentProvider(assessmentId));
  ref.invalidate(overviewProvider);
}
