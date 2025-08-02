import 'package:json_annotation/json_annotation.dart';
import 'package:hive/hive.dart';

part 'progress_model.g.dart';

@JsonSerializable()
@HiveType(typeId: 0)
class UserProgressModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String userId;
  @HiveField(2)
  final String courseId;
  @HiveField(3)
  final List<LessonProgressModel> lessonProgress;
  @HiveField(4)
  final List<String> completedLessons;
  @HiveField(5)
  final List<String> bookmarkedLessons;
  @HiveField(6)
  final double overallProgress; // 0.0 to 1.0
  @HiveField(7)
  final DateTime lastAccessedAt;
  @HiveField(8)
  final String? lastWatchedLessonId;
  @HiveField(9)
  final int totalTimeSpent; // in seconds
  @HiveField(10)
  final List<QuizResultModel> quizResults;

  UserProgressModel({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.lessonProgress,
    required this.completedLessons,
    required this.bookmarkedLessons,
    required this.overallProgress,
    required this.lastAccessedAt,
    this.lastWatchedLessonId,
    required this.totalTimeSpent,
    required this.quizResults,
  });

  factory UserProgressModel.fromJson(Map<String, dynamic> json) => _$UserProgressModelFromJson(json);
  Map<String, dynamic> toJson() => _$UserProgressModelToJson(this);

  UserProgressModel copyWith({
    String? id,
    String? userId,
    String? courseId,
    List<LessonProgressModel>? lessonProgress,
    List<String>? completedLessons,
    List<String>? bookmarkedLessons,
    double? overallProgress,
    DateTime? lastAccessedAt,
    String? lastWatchedLessonId,
    int? totalTimeSpent,
    List<QuizResultModel>? quizResults,
  }) {
    return UserProgressModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      courseId: courseId ?? this.courseId,
      lessonProgress: lessonProgress ?? this.lessonProgress,
      completedLessons: completedLessons ?? this.completedLessons,
      bookmarkedLessons: bookmarkedLessons ?? this.bookmarkedLessons,
      overallProgress: overallProgress ?? this.overallProgress,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      lastWatchedLessonId: lastWatchedLessonId ?? this.lastWatchedLessonId,
      totalTimeSpent: totalTimeSpent ?? this.totalTimeSpent,
      quizResults: quizResults ?? this.quizResults,
    );
  }

  bool isLessonCompleted(String lessonId) => completedLessons.contains(lessonId);
  bool isLessonBookmarked(String lessonId) => bookmarkedLessons.contains(lessonId);
  
  LessonProgressModel? getLessonProgress(String lessonId) {
    try {
      return lessonProgress.firstWhere((lp) => lp.lessonId == lessonId);
    } catch (e) {
      return null;
    }
  }
}

@JsonSerializable()
@HiveType(typeId: 1)
class LessonProgressModel extends HiveObject {
  @HiveField(0)
  final String lessonId;
  @HiveField(1)
  final int watchedSeconds;
  @HiveField(2)
  final int totalSeconds;
  @HiveField(3)
  final double progressPercentage; // 0.0 to 1.0
  @HiveField(4)
  final bool isCompleted;
  @HiveField(5)
  final DateTime lastWatchedAt;
  @HiveField(6)
  final int resumePosition; // in seconds

  const LessonProgressModel({
    required this.lessonId,
    required this.watchedSeconds,
    required this.totalSeconds,
    required this.progressPercentage,
    required this.isCompleted,
    required this.lastWatchedAt,
    required this.resumePosition,
  });

  factory LessonProgressModel.fromJson(Map<String, dynamic> json) => _$LessonProgressModelFromJson(json);
  Map<String, dynamic> toJson() => _$LessonProgressModelToJson(this);

  LessonProgressModel copyWith({
    String? lessonId,
    int? watchedSeconds,
    int? totalSeconds,
    double? progressPercentage,
    bool? isCompleted,
    DateTime? lastWatchedAt,
    int? resumePosition,
  }) {
    return LessonProgressModel(
      lessonId: lessonId ?? this.lessonId,
      watchedSeconds: watchedSeconds ?? this.watchedSeconds,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      isCompleted: isCompleted ?? this.isCompleted,
      lastWatchedAt: lastWatchedAt ?? this.lastWatchedAt,
      resumePosition: resumePosition ?? this.resumePosition,
    );
  }
}

@JsonSerializable()
@HiveType(typeId: 2)
class QuizResultModel extends HiveObject {
  @HiveField(0)
  final String quizId;
  @HiveField(1)
  final String lessonId;
  @HiveField(2)
  final int score;
  @HiveField(3)
  final int totalPoints;
  @HiveField(4)
  final double percentage;
  @HiveField(5)
  final bool passed;
  @HiveField(6)
  final DateTime completedAt;
  @HiveField(7)
  final int attemptNumber;
  @HiveField(8)
  final Duration timeSpent;

  const QuizResultModel({
    required this.quizId,
    required this.lessonId,
    required this.score,
    required this.totalPoints,
    required this.percentage,
    required this.passed,
    required this.completedAt,
    required this.attemptNumber,
    required this.timeSpent,
  });

  factory QuizResultModel.fromJson(Map<String, dynamic> json) => _$QuizResultModelFromJson(json);
  Map<String, dynamic> toJson() => _$QuizResultModelToJson(this);
}