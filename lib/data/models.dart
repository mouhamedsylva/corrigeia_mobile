import '../core/api.dart';

double _double(dynamic v) => (v as num).toDouble();
double? _doubleOrNull(dynamic v) => (v as num?)?.toDouble();
List<T> _list<T>(dynamic v, T Function(Json) convert) => [
  for (final item in v as List<dynamic>? ?? const []) convert(item as Json),
];

const levels = ['6e', '5e', '4e', '3e', '2nde', '1re', 'Tle'];

/// Background work of the AI on an exam or a copy.
enum JobStatus {
  none,
  queued,
  processing,
  done,
  failed;

  bool get isRunning => this == queued || this == processing;
}

class Classroom {
  Classroom.fromJson(Json j)
    : id = j['id'] as String,
      name = j['name'] as String,
      level = j['level'] as String,
      schoolYear = j['schoolYear'] as String,
      studentCount = j['studentCount'] as int? ?? 0;

  final String id, name, level, schoolYear;
  final int studentCount;
}

class Student {
  Student.fromJson(Json j)
    : id = j['id'] as String,
      lastName = j['lastName'] as String,
      firstName = j['firstName'] as String;

  final String id, lastName, firstName;
  String get fullName => '$lastName $firstName';
}

/// An assessment on the home screen, with its progress.
class AssessmentSummary {
  AssessmentSummary.fromJson(Json j)
    : id = j['id'] as String,
      title = j['title'] as String,
      subject = j['subject'] as String,
      isDraft = j['status'] == 'draft',
      classroomId = j['classroomId'] as String,
      classroomName = j['classroomName'] as String,
      students = j['students'] as int,
      copies = j['copies'] as int,
      validated = j['validated'] as int,
      toReview = j['toReview'] as int;

  final String id, title, subject, classroomId, classroomName;
  final bool isDraft;
  final int students, copies, validated, toReview;
}

class Assessment {
  Assessment.fromJson(Json j)
    : id = j['id'] as String,
      classroomId = j['classroomId'] as String,
      title = j['title'] as String,
      subject = j['subject'] as String,
      status = j['status'] as String,
      maxScore = _double(j['maxScore']),
      heldOn = DateTime.tryParse(j['heldOn'] as String? ?? ''),
      extraction = JobStatus.values.byName(
        j['extractionStatus'] as String? ?? 'none',
      ),
      extractionError = j['extractionError'] as String?,
      extractionNotes = [
        ...?(j['extractionNotes'] as List<dynamic>?)?.cast<String>(),
      ];

  final String id, classroomId, title, subject, status;
  final double maxScore;
  final DateTime? heldOn;
  final JobStatus extraction;
  final String? extractionError;
  final List<String> extractionNotes;

  bool get isDraft => status == 'draft';
  bool get isClosed => status == 'closed';
}

class RubricStep {
  const RubricStep({required this.label, required this.points});
  RubricStep.fromJson(Json j)
    : label = j['label'] as String,
      points = _double(j['points']);

  final String label;
  final double points;
  Json toJson() => {'label': label, 'points': points};
}

class RubricQuestion {
  const RubricQuestion({
    required this.label,
    required this.maxPoints,
    this.exercise,
    this.prompt,
    this.expectedAnswer,
    this.steps = const [],
    this.isBonus = false,
    this.allowNegative = false,
  });

  RubricQuestion.fromJson(Json j)
    : label = j['label'] as String,
      maxPoints = _double(j['maxPoints']),
      exercise = j['exercise'] as String?,
      prompt = j['prompt'] as String?,
      expectedAnswer = j['expectedAnswer'] as String?,
      steps = _list(j['steps'], RubricStep.fromJson),
      isBonus = j['isBonus'] as bool,
      allowNegative = j['allowNegative'] as bool;

  final String label;
  final double maxPoints;
  final String? exercise, prompt, expectedAnswer;
  final List<RubricStep> steps;
  final bool isBonus, allowNegative;

  Json toJson() => {
    'label': label,
    'maxPoints': maxPoints,
    'exercise': ?exercise,
    'prompt': ?prompt,
    'expectedAnswer': ?expectedAnswer,
    if (steps.isNotEmpty) 'steps': [for (final s in steps) s.toJson()],
    'isBonus': isBonus,
    'allowNegative': allowNegative,
  };
}

/// The marking scheme: questions, points and expected answers.
class Rubric {
  const Rubric({
    required this.id,
    required this.version,
    required this.isLocked,
    required this.pointStep,
    required this.finalRoundingStep,
    required this.maxScore,
    required this.questions,
  });

  Rubric.fromJson(Json j)
    : id = j['id'] as String,
      version = j['version'] as int,
      isLocked = j['status'] == 'locked',
      pointStep = _double(j['pointStep']),
      finalRoundingStep = _double(j['finalRoundingStep']),
      maxScore = _double(j['maxScore']),
      questions = _list(j['questions'], RubricQuestion.fromJson);

  final String id;
  final int version;
  final bool isLocked;
  final double pointStep, finalRoundingStep, maxScore;
  final List<RubricQuestion> questions;

  /// Bonus points do not count towards the maximum.
  double get total =>
      questions.where((q) => !q.isBonus).fold(0, (sum, q) => sum + q.maxPoints);

  Rubric copyWith({
    double? pointStep,
    double? finalRoundingStep,
    List<RubricQuestion>? questions,
  }) => Rubric(
    id: id,
    version: version,
    isLocked: isLocked,
    maxScore: maxScore,
    pointStep: pointStep ?? this.pointStep,
    finalRoundingStep: finalRoundingStep ?? this.finalRoundingStep,
    questions: questions ?? this.questions,
  );

  Json toJson() => {
    'pointStep': pointStep,
    'finalRoundingStep': finalRoundingStep,
    'questions': [for (final q in questions) q.toJson()],
  };
}

enum CopyStatus { pending, toReview, validated }

CopyStatus _copyStatus(dynamic v) => switch (v) {
  'validated' => .validated,
  'to_review' => .toReview,
  _ => .pending,
};

/// A copy in the list of an assessment.
class CopySummary {
  CopySummary.fromJson(Json j)
    : id = j['id'] as String,
      status = _copyStatus(j['status']),
      totalScore = _doubleOrNull(j['totalScore']),
      ai = JobStatus.values.byName(j['aiStatus'] as String),
      aiError = j['aiError'] as String?,
      rubricVersionId = j['rubricVersionId'] as String,
      detectedName = j['detectedName'] as String?,
      studentName = j['studentId'] == null
          ? null
          : '${j['lastName']} ${j['firstName']}';

  final String id, rubricVersionId;
  final CopyStatus status;
  final double? totalScore;
  final JobStatus ai;
  final String? aiError, detectedName, studentName;
}

enum Confidence { high, medium, low }

class QuestionScore {
  QuestionScore.fromJson(Json j)
    : questionId = j['questionId'] as String,
      label = j['label'] as String,
      exercise = j['exercise'] as String?,
      maxPoints = _double(j['maxPoints']),
      isBonus = j['isBonus'] as bool,
      points = _doubleOrNull(j['points']),
      proposedPoints = _doubleOrNull(j['proposedPoints']),
      transcription = j['transcription'] as String?,
      justification = j['justification'] as String?,
      confidence = j['confidence'] == null
          ? null
          : Confidence.values.byName(j['confidence'] as String),
      flagReason = j['flagReason'] as String?,
      setByTeacher = j['setByTeacher'] as bool;

  final String questionId, label;
  final double maxPoints;
  final double? points, proposedPoints;
  final String? exercise, transcription, justification, flagReason;
  final Confidence? confidence;
  final bool isBonus, setByTeacher;
}

/// A student's copy, question by question.
class Copy {
  Copy.fromJson(Json j)
    : id = j['id'] as String,
      assessmentId = j['assessmentId'] as String,
      status = _copyStatus(j['status']),
      studentId = j['studentId'] as String?,
      detectedName = j['detectedName'] as String?,
      totalScore = _doubleOrNull(j['totalScore']),
      maxScore = _double(j['maxScore']),
      pointStep = _double(j['pointStep']),
      ai = JobStatus.values.byName(j['aiStatus'] as String),
      aiError = j['aiError'] as String?,
      scores = _list(j['scores'], QuestionScore.fromJson);

  final String id, assessmentId;
  final CopyStatus status;
  final String? studentId, detectedName, aiError;
  final double? totalScore;
  final double maxScore, pointStep;
  final JobStatus ai;
  final List<QuestionScore> scores;
}

/// A photo on the server. The link only works for a few minutes.
class PagePhoto {
  PagePhoto.fromJson(Json j) : id = j['id'] as String, url = j['url'] as String;

  final String id, url;
}

typedef GradebookRow = ({
  String name,
  String? submissionId,
  String status,
  double? score,
});
typedef QuestionStat = ({String label, double maxPoints, double? successRate});

class Gradebook {
  Gradebook.fromJson(Json j)
    : maxScore = _double(j['assessment']['maxScore']),
      rows = _list(
        j['rows'],
        (r) => (
          name: '${r['lastName']} ${r['firstName']}',
          submissionId: r['submissionId'] as String?,
          status: r['status'] as String,
          score: _doubleOrNull(r['score']),
        ),
      ),
      questions = _list(
        j['questions'],
        (q) => (
          label: q['label'] as String,
          maxPoints: _double(q['maxPoints']),
          successRate: _doubleOrNull(q['successRate']),
        ),
      ),
      count = j['stats']['count'] as int,
      mean = _doubleOrNull(j['stats']['mean']),
      min = _doubleOrNull(j['stats']['min']),
      max = _doubleOrNull(j['stats']['max']),
      passRate = _doubleOrNull(j['stats']['passRate']);

  final double maxScore;
  final List<GradebookRow> rows;
  final List<QuestionStat> questions;
  final int count;
  final double? mean, min, max, passRate;
}

class Profile {
  Profile.fromJson(Json j)
    : phone = j['phone'] as String?,
      email = j['email'] as String?,
      fullName = j['fullName'] as String?,
      plan = j['plan'] as String;

  final String? phone, email, fullName;
  final String plan;

  String get planName => switch (plan) {
    'pass' => 'Pass',
    'teacher' => 'Enseignant',
    'teacher_plus' => 'Enseignant Plus',
    _ => 'Découverte',
  };
}

typedef Usage = ({int used, int limit});

/// What went wrong with the AI, in the teacher's words.
String aiErrorMessage(String? code) => switch (code) {
  'quota_exceeded' => 'Votre quota de copies du mois est atteint.',
  'ai_unavailable' ||
  'queue_unavailable' => 'La correction automatique n’a pas répondu.',
  'no_question_found' => 'Aucune question trouvée sur ces photos.',
  'rubric_not_empty' =>
    'Vous avez saisi des questions entre-temps : rien n’a été remplacé.',
  _ => 'L’IA n’a pas pu lire ces photos.',
};
