import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course_model.dart';
import '../models/quiz_model.dart';
import '../models/progress_model.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collections
  static const String coursesCollection = 'courses';
  static const String quizzesCollection = 'quizzes';
  static const String progressCollection = 'user_progress';
  static const String quizAttemptsCollection = 'quiz_attempts';

  // =============== COURSES ===============

  // Get all published courses
  Future<List<CourseModel>> getAllCourses() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(coursesCollection)
          .where('isPublished', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => CourseModel.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error getting courses: $e');
    }
  }

  // Get courses by instructor
  Future<List<CourseModel>> getCoursesByInstructor(String instructorId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(coursesCollection)
          .where('instructorId', isEqualTo: instructorId)
          .where('isPublished', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => CourseModel.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error getting instructor courses: $e');
    }
  }

  // Get course by ID
  Future<CourseModel?> getCourseById(String courseId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection(coursesCollection)
          .doc(courseId)
          .get();

      if (doc.exists) {
        return CourseModel.fromJson(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Error getting course: $e');
    }
  }

  // Search courses
  Future<List<CourseModel>> searchCourses(String query) async {
    try {
      // Note: For better search functionality, consider using Algolia or ElasticSearch
      QuerySnapshot snapshot = await _firestore
          .collection(coursesCollection)
          .where('isPublished', isEqualTo: true)
          .get();

      List<CourseModel> courses = snapshot.docs
          .map((doc) => CourseModel.fromJson(doc.data() as Map<String, dynamic>))
          .toList();

      // Filter by title, description, or tags
      return courses.where((course) {
        return course.title.toLowerCase().contains(query.toLowerCase()) ||
               course.description.toLowerCase().contains(query.toLowerCase()) ||
               course.tags.any((tag) => tag.toLowerCase().contains(query.toLowerCase()));
      }).toList();
    } catch (e) {
      throw Exception('Error searching courses: $e');
    }
  }

  // Get courses by category/tag
  Future<List<CourseModel>> getCoursesByTag(String tag) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(coursesCollection)
          .where('tags', arrayContains: tag)
          .where('isPublished', isEqualTo: true)
          .get();

      return snapshot.docs
          .map((doc) => CourseModel.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error getting courses by tag: $e');
    }
  }

  // =============== QUIZZES ===============

  // Get quiz by ID
  Future<QuizModel?> getQuizById(String quizId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection(quizzesCollection)
          .doc(quizId)
          .get();

      if (doc.exists) {
        return QuizModel.fromJson(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Error getting quiz: $e');
    }
  }

  // Get quiz by lesson ID
  Future<QuizModel?> getQuizByLessonId(String lessonId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(quizzesCollection)
          .where('lessonId', isEqualTo: lessonId)
          .where('isPublished', isEqualTo: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return QuizModel.fromJson(snapshot.docs.first.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Error getting quiz by lesson: $e');
    }
  }

  // Submit quiz attempt
  Future<QuizAttemptModel> submitQuizAttempt({
    required String userId,
    required String quizId,
    required List<UserAnswerModel> answers,
    required DateTime startedAt,
  }) async {
    try {
      // Get quiz details to calculate score
      QuizModel? quiz = await getQuizById(quizId);
      if (quiz == null) throw Exception('Quiz not found');

      // Calculate score
      int totalScore = 0;
      int totalPoints = quiz.totalPoints;

      for (var answer in answers) {
        var question = quiz.questions.firstWhere(
          (q) => q.id == answer.questionId,
          orElse: () => throw Exception('Question not found'),
        );
        
        if (answer.selectedAnswerId == question.correctAnswerId) {
          totalScore += question.points;
        }
      }

      double percentage = (totalScore / totalPoints) * 100;
      bool passed = percentage >= quiz.passingScore;

      // Create quiz attempt
      QuizAttemptModel attempt = QuizAttemptModel(
        id: _firestore.collection(quizAttemptsCollection).doc().id,
        userId: userId,
        quizId: quizId,
        answers: answers,
        score: totalScore,
        totalPoints: totalPoints,
        percentage: percentage,
        passed: passed,
        startedAt: startedAt,
        completedAt: DateTime.now(),
        timeSpent: DateTime.now().difference(startedAt),
      );

      // Save to Firestore
      await _firestore
          .collection(quizAttemptsCollection)
          .doc(attempt.id)
          .set(attempt.toJson());

      return attempt;
    } catch (e) {
      throw Exception('Error submitting quiz attempt: $e');
    }
  }

  // Get quiz attempts for user
  Future<List<QuizAttemptModel>> getQuizAttempts(String userId, String quizId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(quizAttemptsCollection)
          .where('userId', isEqualTo: userId)
          .where('quizId', isEqualTo: quizId)
          .orderBy('startedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => QuizAttemptModel.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error getting quiz attempts: $e');
    }
  }

  // =============== PROGRESS TRACKING ===============

  // Get user progress for a course
  Future<UserProgressModel?> getUserProgress(String userId, String courseId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(progressCollection)
          .where('userId', isEqualTo: userId)
          .where('courseId', isEqualTo: courseId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return UserProgressModel.fromJson(snapshot.docs.first.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Error getting user progress: $e');
    }
  }

  // Update user progress
  Future<void> updateUserProgress(UserProgressModel progress) async {
    try {
      await _firestore
          .collection(progressCollection)
          .doc(progress.id)
          .set(progress.toJson(), SetOptions(merge: true));
    } catch (e) {
      throw Exception('Error updating progress: $e');
    }
  }

  // Update lesson progress
  Future<void> updateLessonProgress({
    required String userId,
    required String courseId,
    required String lessonId,
    required int watchedSeconds,
    required int totalSeconds,
    required int resumePosition,
  }) async {
    try {
      // Get existing progress or create new
      UserProgressModel? progress = await getUserProgress(userId, courseId);
      
      if (progress == null) {
        // Create new progress
        progress = UserProgressModel(
          id: _firestore.collection(progressCollection).doc().id,
          userId: userId,
          courseId: courseId,
          lessonProgress: [],
          completedLessons: [],
          bookmarkedLessons: [],
          overallProgress: 0.0,
          lastAccessedAt: DateTime.now(),
          lastWatchedLessonId: lessonId,
          totalTimeSpent: watchedSeconds,
          quizResults: [],
        );
      }

      // Update lesson progress
      List<LessonProgressModel> updatedLessonProgress = List.from(progress.lessonProgress);
      
      // Find existing lesson progress or create new
      int existingIndex = updatedLessonProgress.indexWhere((lp) => lp.lessonId == lessonId);
      
      bool isCompleted = (watchedSeconds / totalSeconds) >= 0.9; // 90% completion
      double progressPercentage = watchedSeconds / totalSeconds;

      LessonProgressModel lessonProgress = LessonProgressModel(
        lessonId: lessonId,
        watchedSeconds: watchedSeconds,
        totalSeconds: totalSeconds,
        progressPercentage: progressPercentage,
        isCompleted: isCompleted,
        lastWatchedAt: DateTime.now(),
        resumePosition: resumePosition,
      );

      if (existingIndex >= 0) {
        updatedLessonProgress[existingIndex] = lessonProgress;
      } else {
        updatedLessonProgress.add(lessonProgress);
      }

      // Update completed lessons list
      List<String> completedLessons = List.from(progress.completedLessons);
      if (isCompleted && !completedLessons.contains(lessonId)) {
        completedLessons.add(lessonId);
      } else if (!isCompleted && completedLessons.contains(lessonId)) {
        completedLessons.remove(lessonId);
      }

      // Calculate overall progress (you might want to get total lessons from course)
      // For now, this is a simplified calculation
      double overallProgress = completedLessons.length / updatedLessonProgress.length;

      // Update progress model
      UserProgressModel updatedProgress = progress.copyWith(
        lessonProgress: updatedLessonProgress,
        completedLessons: completedLessons,
        overallProgress: overallProgress,
        lastAccessedAt: DateTime.now(),
        lastWatchedLessonId: lessonId,
        totalTimeSpent: progress.totalTimeSpent + (watchedSeconds - (progress.getLessonProgress(lessonId)?.watchedSeconds ?? 0)),
      );

      await updateUserProgress(updatedProgress);
    } catch (e) {
      throw Exception('Error updating lesson progress: $e');
    }
  }

  // Toggle bookmark for lesson
  Future<void> toggleBookmark({
    required String userId,
    required String courseId,
    required String lessonId,
  }) async {
    try {
      UserProgressModel? progress = await getUserProgress(userId, courseId);
      
      if (progress == null) {
        // Create new progress with bookmark
        progress = UserProgressModel(
          id: _firestore.collection(progressCollection).doc().id,
          userId: userId,
          courseId: courseId,
          lessonProgress: [],
          completedLessons: [],
          bookmarkedLessons: [lessonId],
          overallProgress: 0.0,
          lastAccessedAt: DateTime.now(),
          totalTimeSpent: 0,
          quizResults: [],
        );
      } else {
        // Toggle bookmark
        List<String> bookmarks = List.from(progress.bookmarkedLessons);
        if (bookmarks.contains(lessonId)) {
          bookmarks.remove(lessonId);
        } else {
          bookmarks.add(lessonId);
        }

        progress = progress.copyWith(
          bookmarkedLessons: bookmarks,
          lastAccessedAt: DateTime.now(),
        );
      }

      await updateUserProgress(progress);
    } catch (e) {
      throw Exception('Error toggling bookmark: $e');
    }
  }

  // Add quiz result to progress
  Future<void> addQuizResult({
    required String userId,
    required String courseId,
    required QuizResultModel quizResult,
  }) async {
    try {
      UserProgressModel? progress = await getUserProgress(userId, courseId);
      
      if (progress != null) {
        List<QuizResultModel> quizResults = List.from(progress.quizResults);
        
        // Remove existing result for same quiz (if any) and add new one
        quizResults.removeWhere((qr) => qr.quizId == quizResult.quizId);
        quizResults.add(quizResult);

        UserProgressModel updatedProgress = progress.copyWith(
          quizResults: quizResults,
          lastAccessedAt: DateTime.now(),
        );

        await updateUserProgress(updatedProgress);
      }
    } catch (e) {
      throw Exception('Error adding quiz result: $e');
    }
  }

  // Get all user's course progress
  Future<List<UserProgressModel>> getAllUserProgress(String userId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(progressCollection)
          .where('userId', isEqualTo: userId)
          .get();

      return snapshot.docs
          .map((doc) => UserProgressModel.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error getting all user progress: $e');
    }
  }
}