import 'package:json_annotation/json_annotation.dart';

part 'course_model.g.dart';

@JsonSerializable()
class CourseModel {
  final String id;
  final String title;
  final String description;
  final String thumbnailUrl;
  final String instructorId;
  final String instructorName;
  final String? instructorBio;
  final String? instructorPhotoUrl;
  final List<ModuleModel> modules;
  final CourseLevel level;
  final CourseDuration duration;
  final double rating;
  final int studentsCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPublished;
  final double price;
  final List<String> tags;
  final String? previewVideoUrl;
  final Map<String, dynamic>? metadata;

  const CourseModel({
    required this.id,
    required this.title,
    required this.description,
    required this.thumbnailUrl,
    required this.instructorId,
    required this.instructorName,
    this.instructorBio,
    this.instructorPhotoUrl,
    required this.modules,
    required this.level,
    required this.duration,
    required this.rating,
    required this.studentsCount,
    required this.createdAt,
    required this.updatedAt,
    required this.isPublished,
    required this.price,
    required this.tags,
    this.previewVideoUrl,
    this.metadata,
  });

  factory CourseModel.fromJson(Map<String, dynamic> json) => _$CourseModelFromJson(json);
  Map<String, dynamic> toJson() => _$CourseModelToJson(this);

  CourseModel copyWith({
    String? id,
    String? title,
    String? description,
    String? thumbnailUrl,
    String? instructorId,
    String? instructorName,
    String? instructorBio,
    String? instructorPhotoUrl,
    List<ModuleModel>? modules,
    CourseLevel? level,
    CourseDuration? duration,
    double? rating,
    int? studentsCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPublished,
    double? price,
    List<String>? tags,
    String? previewVideoUrl,
    Map<String, dynamic>? metadata,
  }) {
    return CourseModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      instructorId: instructorId ?? this.instructorId,
      instructorName: instructorName ?? this.instructorName,
      instructorBio: instructorBio ?? this.instructorBio,
      instructorPhotoUrl: instructorPhotoUrl ?? this.instructorPhotoUrl,
      modules: modules ?? this.modules,
      level: level ?? this.level,
      duration: duration ?? this.duration,
      rating: rating ?? this.rating,
      studentsCount: studentsCount ?? this.studentsCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPublished: isPublished ?? this.isPublished,
      price: price ?? this.price,
      tags: tags ?? this.tags,
      previewVideoUrl: previewVideoUrl ?? this.previewVideoUrl,
      metadata: metadata ?? this.metadata,
    );
  }

  int get totalLessons => modules.fold(0, (sum, module) => sum + module.lessons.length);
  Duration get totalDuration => Duration(
    seconds: modules.fold(0, (sum, module) => 
      sum + module.lessons.fold(0, (lessonSum, lesson) => lessonSum + lesson.duration.inSeconds)
    )
  );
}

@JsonSerializable()
class ModuleModel {
  final String id;
  final String title;
  final String description;
  final int order;
  final List<LessonModel> lessons;
  final bool isUnlocked;

  const ModuleModel({
    required this.id,
    required this.title,
    required this.description,
    required this.order,
    required this.lessons,
    required this.isUnlocked,
  });

  factory ModuleModel.fromJson(Map<String, dynamic> json) => _$ModuleModelFromJson(json);
  Map<String, dynamic> toJson() => _$ModuleModelToJson(this);
}

@JsonSerializable()
class LessonModel {
  final String id;
  final String title;
  final String description;
  final String videoUrl;
  final String? thumbnailUrl;
  final Duration duration;
  final int order;
  final LessonType type;
  final bool hasQuiz;
  final String? quizId;
  final List<String>? resources;
  final Map<String, dynamic>? metadata;

  const LessonModel({
    required this.id,
    required this.title,
    required this.description,
    required this.videoUrl,
    this.thumbnailUrl,
    required this.duration,
    required this.order,
    required this.type,
    required this.hasQuiz,
    this.quizId,
    this.resources,
    this.metadata,
  });

  factory LessonModel.fromJson(Map<String, dynamic> json) => _$LessonModelFromJson(json);
  Map<String, dynamic> toJson() => _$LessonModelToJson(this);
}

enum CourseLevel {
  @JsonValue('beginner')
  beginner,
  @JsonValue('intermediate')
  intermediate,
  @JsonValue('advanced')
  advanced,
}

enum LessonType {
  @JsonValue('video')
  video,
  @JsonValue('text')
  text,
  @JsonValue('interactive')
  interactive,
}

@JsonSerializable()
class CourseDuration {
  final int hours;
  final int minutes;

  const CourseDuration({
    required this.hours,
    required this.minutes,
  });

  factory CourseDuration.fromJson(Map<String, dynamic> json) => _$CourseDurationFromJson(json);
  Map<String, dynamic> toJson() => _$CourseDurationToJson(this);

  Duration get duration => Duration(hours: hours, minutes: minutes);
  
  @override
  String toString() => '${hours}h ${minutes}m';
}