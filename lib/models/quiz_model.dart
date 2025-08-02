import 'package:json_annotation/json_annotation.dart';

part 'quiz_model.g.dart';

@JsonSerializable()
class QuizModel {
  final String id;
  final String title;
  final String description;
  final String lessonId;
  final String courseId;
  final List<QuestionModel> questions;
  final int timeLimit; // in minutes
  final int passingScore; // percentage
  final bool isPublished;
  final DateTime createdAt;
  final DateTime updatedAt;

  const QuizModel({
    required this.id,
    required this.title,
    required this.description,
    required this.lessonId,
    required this.courseId,
    required this.questions,
    required this.timeLimit,
    required this.passingScore,
    required this.isPublished,
    required this.createdAt,
    required this.updatedAt,
  });

  factory QuizModel.fromJson(Map<String, dynamic> json) => _$QuizModelFromJson(json);
  Map<String, dynamic> toJson() => _$QuizModelToJson(this);

  int get totalPoints => questions.fold(0, (sum, question) => sum + question.points);
  int get questionCount => questions.length;
}

@JsonSerializable()
class QuestionModel {
  final String id;
  final String question;
  final QuestionType type;
  final List<AnswerOptionModel> options;
  final String correctAnswerId;
  final int points;
  final String? explanation;
  final String? imageUrl;

  const QuestionModel({
    required this.id,
    required this.question,
    required this.type,
    required this.options,
    required this.correctAnswerId,
    required this.points,
    this.explanation,
    this.imageUrl,
  });

  factory QuestionModel.fromJson(Map<String, dynamic> json) => _$QuestionModelFromJson(json);
  Map<String, dynamic> toJson() => _$QuestionModelToJson(this);
}

@JsonSerializable()
class AnswerOptionModel {
  final String id;
  final String text;
  final bool isCorrect;

  const AnswerOptionModel({
    required this.id,
    required this.text,
    required this.isCorrect,
  });

  factory AnswerOptionModel.fromJson(Map<String, dynamic> json) => _$AnswerOptionModelFromJson(json);
  Map<String, dynamic> toJson() => _$AnswerOptionModelToJson(this);
}

@JsonSerializable()
class QuizAttemptModel {
  final String id;
  final String userId;
  final String quizId;
  final List<UserAnswerModel> answers;
  final int score;
  final int totalPoints;
  final double percentage;
  final bool passed;
  final DateTime startedAt;
  final DateTime? completedAt;
  final Duration timeSpent;

  const QuizAttemptModel({
    required this.id,
    required this.userId,
    required this.quizId,
    required this.answers,
    required this.score,
    required this.totalPoints,
    required this.percentage,
    required this.passed,
    required this.startedAt,
    this.completedAt,
    required this.timeSpent,
  });

  factory QuizAttemptModel.fromJson(Map<String, dynamic> json) => _$QuizAttemptModelFromJson(json);
  Map<String, dynamic> toJson() => _$QuizAttemptModelToJson(this);

  bool get isCompleted => completedAt != null;
}

@JsonSerializable()
class UserAnswerModel {
  final String questionId;
  final String selectedAnswerId;
  final bool isCorrect;
  final int pointsEarned;
  final Duration timeSpent;

  const UserAnswerModel({
    required this.questionId,
    required this.selectedAnswerId,
    required this.isCorrect,
    required this.pointsEarned,
    required this.timeSpent,
  });

  factory UserAnswerModel.fromJson(Map<String, dynamic> json) => _$UserAnswerModelFromJson(json);
  Map<String, dynamic> toJson() => _$UserAnswerModelToJson(this);
}

enum QuestionType {
  @JsonValue('multiple_choice')
  multipleChoice,
  @JsonValue('true_false')
  trueFalse,
  @JsonValue('single_choice')
  singleChoice,
}