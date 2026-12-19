import 'package:dio/dio.dart';

import 'server.dart';

/// A small school: one class, one assessment, a few copies.
class School {
  School({this.empty = false});

  /// A teacher who just signed up.
  final bool empty;

  Map<String, Object?> copy = _copy();
  String rubricStatus = 'locked';

  Reply answer(RequestOptions r) => switch ((r.method, r.path)) {
    ('POST', '/auth/otp/request') => ok({'challengeId': 'ch'}),
    ('GET', '/assessments') => ok(empty ? <Object>[] : _overview),
    ('GET', '/classrooms') => ok(empty ? <Object>[] : [_classroom]),
    ('GET', '/classrooms/k1') => ok(_classroom),
    ('GET', '/classrooms/k1/students') => ok(_students),
    ('GET', '/assessments/a1') => ok(_assessment('grading')),
    ('GET', '/assessments/a2') => ok(_assessment('draft')),
    ('GET', '/assessments/a1/rubric') => ok(_rubric(rubricStatus)),
    ('GET', '/assessments/a2/rubric') => ok(_rubric('draft')),
    ('GET', '/assessments/a1/submissions') => ok(_submissions),
    ('GET', '/assessments/a1/gradebook') => ok(_gradebook),
    ('GET', '/submissions/c1') => ok(copy),
    ('GET', '/submissions/c1/pages') => ok(<Object>[]),
    ('PUT', '/submissions/c1/scores/q2') => _score(r),
    ('POST', '/submissions/c1/validate') => ok(
      copy = {...copy, 'status': 'validated'},
    ),
    ('GET', '/me') => ok({
      'id': 't1',
      'phone': '+221771234567',
      'email': null,
      'fullName': 'Mariama Sarr',
      'plan': 'teacher',
    }),
    ('GET', '/me/usage') => ok({'used': 212, 'limit': 400}),
    _ => problem(404, 'not_found'),
  };

  Reply _score(RequestOptions r) {
    final points = (r.data as Map)['points'] as num;
    final scores = [
      for (final s in copy['scores']! as List<Map<String, Object?>>)
        if (s['questionId'] == 'q2')
          {...s, 'points': points, 'setByTeacher': true, 'flagReason': null}
        else
          s,
    ];
    final total = scores.fold<num>(0, (sum, s) => sum + (s['points']! as num));
    return ok(copy = {...copy, 'scores': scores, 'totalScore': total});
  }
}

const _classroom = {
  'id': 'k1',
  'name': '4e B',
  'level': '4e',
  'schoolYear': '2026-2027',
  'studentCount': 46,
};

final _students = [
  for (final (i, (last, first)) in const [
    ('BA', 'Cheikh Tidiane'),
    ('DIALLO', 'Aminata'),
    ('DIOP', 'Awa'),
    ('FALL', 'Ousmane'),
    ('NDIAYE', 'Mame Diarra'),
    ('SARR', 'Ibrahima'),
    ('SY', 'Fatou Binetou'),
  ].indexed)
    {'id': 's${i + 1}', 'lastName': last, 'firstName': first},
];

Map<String, Object?> _summary(
  String id,
  String title,
  String status,
  int copies,
  int validated,
  int toReview,
) => {
  'id': id,
  'title': title,
  'subject': 'Mathématiques',
  'status': status,
  'classroomId': 'k1',
  'classroomName': '4e B',
  'students': 46,
  'copies': copies,
  'validated': validated,
  'toReview': toReview,
};

final _overview = [
  _summary('a1', 'Devoir n° 2 : équations', 'grading', 41, 23, 18),
  _summary('a2', 'Composition du premier semestre', 'draft', 0, 0, 0),
  _summary('a3', 'Devoir n° 1 : nombres relatifs', 'closed', 46, 46, 0),
];

Map<String, Object?> _assessment(String status) => {
  'id': status == 'draft' ? 'a2' : 'a1',
  'classroomId': 'k1',
  'title': status == 'draft'
      ? 'Composition du premier semestre'
      : 'Devoir n° 2 : équations',
  'subject': 'Mathématiques',
  'status': status,
  'maxScore': 20,
  'heldOn': '2026-12-08',
  'extractionStatus': status == 'draft' ? 'done' : 'none',
  'extractionNotes': status == 'draft'
      ? ['Les points de la question 2.b sont peu lisibles.']
      : null,
};

Map<String, Object?> _question(
  String label,
  num points, {
  String exercise = 'Exercice 1',
  String? prompt,
  String? expected,
  List<Map<String, Object?>> steps = const [],
}) => {
  'id': 'q$label',
  'label': label,
  'maxPoints': points,
  'exercise': exercise,
  'prompt': prompt,
  'expectedAnswer': expected,
  'steps': steps,
  'isBonus': false,
  'allowNegative': false,
};

Map<String, Object?> _rubric(String status) => {
  'id': 'v1',
  'version': 1,
  'status': status,
  'pointStep': 0.25,
  'finalRoundingStep': 0.5,
  'maxScore': 20,
  'questions': [
    _question(
      '1.a',
      4,
      prompt: 'Résoudre dans ℝ : 3x − 7 = 11',
      expected: 'x = 6',
      steps: [
        {'label': 'Démarche', 'points': 2.5},
        {'label': 'Résultat', 'points': 1.5},
      ],
    ),
    _question('1.b', 4, prompt: 'Résoudre : 2(x + 1) = x − 5', expected: '−7'),
    _question(
      '2.a',
      6,
      exercise: 'Exercice 2',
      prompt: 'Awa achète 3 cahiers et un stylo à 250 F pour 1 600 F.',
      expected: '3x + 250 = 1600',
    ),
    _question(
      '2.b',
      status == 'draft' ? 4.5 : 6,
      exercise: 'Exercice 2',
      prompt: 'Quel est le prix d’un cahier ?',
    ),
  ],
};

Map<String, Object?> _submission(
  String id,
  String status, {
  num? score,
  String ai = 'done',
  String? error,
  (String, String)? student,
  String? detected,
}) => {
  'id': id,
  'status': status,
  'totalScore': score,
  'aiStatus': ai,
  'aiError': error,
  'rubricVersionId': 'v1',
  'detectedName': detected,
  'studentId': student == null ? null : 's-$id',
  'lastName': student?.$1,
  'firstName': student?.$2,
};

final _submissions = [
  _submission('c1', 'to_review', score: 14.5, student: ('DIOP', 'Awa')),
  _submission('c2', 'to_review', score: 9, detected: 'M. Ndiay'),
  _submission('c3', 'pending', ai: 'processing'),
  _submission('c4', 'pending', student: ('FALL', 'Ousmane')),
  _submission('c5', 'validated', score: 17.5, student: ('SY', 'Fatou Binetou')),
];

Map<String, Object?> _score(
  String id,
  String label,
  num max,
  num points, {
  String exercise = 'Exercice 1',
  String? read,
  String? why,
  String confidence = 'high',
  String? flag,
}) => {
  'questionId': id,
  'label': label,
  'exercise': exercise,
  'maxPoints': max,
  'isBonus': false,
  'points': points,
  'proposedPoints': points,
  'transcription': read,
  'justification': why,
  'confidence': confidence,
  'flagReason': flag,
  'setByTeacher': false,
};

Map<String, Object?> _copy() => {
  'id': 'c1',
  'assessmentId': 'a1',
  'status': 'to_review',
  'studentId': 's3',
  'detectedName': 'Awa Diop',
  'totalScore': 14.5,
  'maxScore': 20,
  'pointStep': 0.25,
  'aiStatus': 'done',
  'aiError': null,
  'scores': [
    _score(
      'q1',
      '1.a',
      4,
      4,
      read: '3x = 11 + 7\n3x = 18\nx = 6',
      why: 'Démarche complète et résultat exact.',
    ),
    _score(
      'q2',
      '1.b',
      4,
      2.5,
      read: '2x + 2 = x − 5\nx = −3',
      why: 'Développement correct, erreur de signe à la dernière ligne.',
      confidence: 'low',
      flag: 'low_confidence',
    ),
    _score(
      'q3',
      '2.a',
      6,
      6,
      exercise: 'Exercice 2',
      read: '3x + 250 = 1600',
      why: 'Mise en équation exacte.',
    ),
    _score('q4', '2.b', 6, 2, exercise: 'Exercice 2', read: '3x = 1350'),
  ],
};

final _gradebook = {
  'assessment': {'maxScore': 20},
  'rows': [
    for (final (i, s) in _students.indexed)
      {
        ...s,
        'submissionId': i == 5 ? null : 'c$i',
        'status': const [
          'validated',
          'validated',
          'to_review',
          'validated',
          'pending',
          'absent',
          'validated',
        ][i],
        'score': const [12.5, 8.0, null, 15.0, null, null, 17.5][i],
      },
  ],
  'questions': [
    {'label': '1.a', 'maxPoints': 4, 'successRate': 0.86},
    {'label': '1.b', 'maxPoints': 4, 'successRate': 0.52},
    {'label': '2.a', 'maxPoints': 6, 'successRate': 0.71},
    {'label': '2.b', 'maxPoints': 6, 'successRate': 0.34},
  ],
  'stats': {'count': 4, 'mean': 13.25, 'min': 8, 'max': 17.5, 'passRate': 0.75},
};
