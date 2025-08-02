import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/progress_model.dart';
import '../models/quiz_model.dart';
import '../services/firestore_service.dart';
import '../services/local_storage_service.dart';

class ProgressProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  
  Map<String, UserProgressModel> _userProgress = {};
  bool _isLoading = false;
  String? _error;
  
  // Current video playback state
  String? _currentLessonId;
  String? _currentCourseId;
  int _currentPosition = 0;
  bool _isPlaying = false;
  double _playbackSpeed = 1.0;

  // Getters
  Map<String, UserProgressModel> get userProgress => _userProgress;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get currentLessonId => _currentLessonId;
  String? get currentCourseId => _currentCourseId;
  int get currentPosition => _currentPosition;
  bool get isPlaying => _isPlaying;
  double get playbackSpeed => _playbackSpeed;

  // Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Load user progress for a specific course
  Future<void> loadCourseProgress(String userId, String courseId) async {
    try {
      _setLoading(true);
      clearError();

      String progressKey = '${userId}_$courseId';

      // Check connectivity
      ConnectivityResult connectivity = await Connectivity().checkConnectivity();
      bool isOnline = connectivity != ConnectivityResult.none;

      if (isOnline) {
        // Load from Firestore
        UserProgressModel? progress = await _firestoreService.getUserProgress(userId, courseId);
        
        if (progress != null) {
          _userProgress[progressKey] = progress;
          // Save to local storage
          await LocalStorageService.saveUserProgress(progress);
        }
      } else {
        // Load from local storage
        UserProgressModel? cachedProgress = LocalStorageService.getUserProgress(userId, courseId);
        if (cachedProgress != null) {
          _userProgress[progressKey] = cachedProgress;
        }
      }

      notifyListeners();
    } catch (e) {
      _error = 'Failed to load progress: $e';
      
      // Try to load from cache on error
      UserProgressModel? cachedProgress = LocalStorageService.getUserProgress(userId, courseId);
      if (cachedProgress != null) {
        String progressKey = '${userId}_$courseId';
        _userProgress[progressKey] = cachedProgress;
      }
      
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Load all user progress
  Future<void> loadAllUserProgress(String userId) async {
    try {
      _setLoading(true);
      clearError();

      // Check connectivity
      ConnectivityResult connectivity = await Connectivity().checkConnectivity();
      bool isOnline = connectivity != ConnectivityResult.none;

      if (isOnline) {
        // Load from Firestore
        List<UserProgressModel> progressList = await _firestoreService.getAllUserProgress(userId);
        
        _userProgress.clear();
        for (UserProgressModel progress in progressList) {
          String progressKey = '${progress.userId}_${progress.courseId}';
          _userProgress[progressKey] = progress;
          // Save to local storage
          await LocalStorageService.saveUserProgress(progress);
        }
      } else {
        // Load from local storage
        List<UserProgressModel> cachedProgressList = LocalStorageService.getAllUserProgress(userId);
        _userProgress.clear();
        for (UserProgressModel progress in cachedProgressList) {
          String progressKey = '${progress.userId}_${progress.courseId}';
          _userProgress[progressKey] = progress;
        }
      }

      notifyListeners();
    } catch (e) {
      _error = 'Failed to load all progress: $e';
      
      // Try to load from cache on error
      List<UserProgressModel> cachedProgressList = LocalStorageService.getAllUserProgress(userId);
      _userProgress.clear();
      for (UserProgressModel progress in cachedProgressList) {
        String progressKey = '${progress.userId}_${progress.courseId}';
        _userProgress[progressKey] = progress;
      }
      
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Get progress for a specific course
  UserProgressModel? getCourseProgress(String userId, String courseId) {
    String progressKey = '${userId}_$courseId';
    return _userProgress[progressKey];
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
      // Update in Firestore
      ConnectivityResult connectivity = await Connectivity().checkConnectivity();
      bool isOnline = connectivity != ConnectivityResult.none;

      if (isOnline) {
        await _firestoreService.updateLessonProgress(
          userId: userId,
          courseId: courseId,
          lessonId: lessonId,
          watchedSeconds: watchedSeconds,
          totalSeconds: totalSeconds,
          resumePosition: resumePosition,
        );

        // Reload progress from Firestore
        await loadCourseProgress(userId, courseId);
      } else {
        // Store offline - update local storage and add to sync queue
        await _updateProgressOffline(
          userId: userId,
          courseId: courseId,
          lessonId: lessonId,
          watchedSeconds: watchedSeconds,
          totalSeconds: totalSeconds,
          resumePosition: resumePosition,
        );

        // Add to sync queue
        await LocalStorageService.addPendingSyncOperation({
          'id': '${DateTime.now().millisecondsSinceEpoch}',
          'type': 'lesson_progress',
          'userId': userId,
          'courseId': courseId,
          'lessonId': lessonId,
          'watchedSeconds': watchedSeconds,
          'totalSeconds': totalSeconds,
          'resumePosition': resumePosition,
          'timestamp': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      // Fall back to offline storage
      await _updateProgressOffline(
        userId: userId,
        courseId: courseId,
        lessonId: lessonId,
        watchedSeconds: watchedSeconds,
        totalSeconds: totalSeconds,
        resumePosition: resumePosition,
      );
      
      throw Exception('Failed to update lesson progress: $e');
    }
  }

  // Update progress offline
  Future<void> _updateProgressOffline({
    required String userId,
    required String courseId,
    required String lessonId,
    required int watchedSeconds,
    required int totalSeconds,
    required int resumePosition,
  }) async {
    String progressKey = '${userId}_$courseId';
    UserProgressModel? existingProgress = _userProgress[progressKey];

    if (existingProgress == null) {
      // Create new progress
      existingProgress = UserProgressModel(
        id: 'offline_${DateTime.now().millisecondsSinceEpoch}',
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
    List<LessonProgressModel> updatedLessonProgress = List.from(existingProgress.lessonProgress);
    int existingIndex = updatedLessonProgress.indexWhere((lp) => lp.lessonId == lessonId);

    bool isCompleted = (watchedSeconds / totalSeconds) >= 0.9;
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

    // Update completed lessons
    List<String> completedLessons = List.from(existingProgress.completedLessons);
    if (isCompleted && !completedLessons.contains(lessonId)) {
      completedLessons.add(lessonId);
    } else if (!isCompleted && completedLessons.contains(lessonId)) {
      completedLessons.remove(lessonId);
    }

    // Calculate overall progress
    double overallProgress = updatedLessonProgress.isEmpty ? 0.0 : 
      completedLessons.length / updatedLessonProgress.length;

    // Update progress model
    UserProgressModel updatedProgress = existingProgress.copyWith(
      lessonProgress: updatedLessonProgress,
      completedLessons: completedLessons,
      overallProgress: overallProgress,
      lastAccessedAt: DateTime.now(),
      lastWatchedLessonId: lessonId,
      totalTimeSpent: existingProgress.totalTimeSpent + 
        (watchedSeconds - (existingProgress.getLessonProgress(lessonId)?.watchedSeconds ?? 0)),
    );

    // Update in memory and local storage
    _userProgress[progressKey] = updatedProgress;
    await LocalStorageService.saveUserProgress(updatedProgress);
    notifyListeners();
  }

  // Toggle bookmark for lesson
  Future<void> toggleBookmark({
    required String userId,
    required String courseId,
    required String lessonId,
  }) async {
    try {
      ConnectivityResult connectivity = await Connectivity().checkConnectivity();
      bool isOnline = connectivity != ConnectivityResult.none;

      if (isOnline) {
        await _firestoreService.toggleBookmark(
          userId: userId,
          courseId: courseId,
          lessonId: lessonId,
        );

        // Reload progress
        await loadCourseProgress(userId, courseId);
      } else {
        // Update offline
        String progressKey = '${userId}_$courseId';
        UserProgressModel? progress = _userProgress[progressKey];

        if (progress != null) {
          List<String> bookmarks = List.from(progress.bookmarkedLessons);
          if (bookmarks.contains(lessonId)) {
            bookmarks.remove(lessonId);
          } else {
            bookmarks.add(lessonId);
          }

          UserProgressModel updatedProgress = progress.copyWith(
            bookmarkedLessons: bookmarks,
            lastAccessedAt: DateTime.now(),
          );

          _userProgress[progressKey] = updatedProgress;
          await LocalStorageService.saveUserProgress(updatedProgress);
          notifyListeners();

          // Add to sync queue
          await LocalStorageService.addPendingSyncOperation({
            'id': '${DateTime.now().millisecondsSinceEpoch}',
            'type': 'toggle_bookmark',
            'userId': userId,
            'courseId': courseId,
            'lessonId': lessonId,
            'timestamp': DateTime.now().toIso8601String(),
          });
        }
      }
    } catch (e) {
      throw Exception('Failed to toggle bookmark: $e');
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
      ConnectivityResult connectivity = await Connectivity().checkConnectivity();
      bool isOnline = connectivity != ConnectivityResult.none;

      if (isOnline) {
        return await _firestoreService.submitQuizAttempt(
          userId: userId,
          quizId: quizId,
          answers: answers,
          startedAt: startedAt,
        );
      } else {
        // Store offline quiz attempt
        QuizAttemptModel attempt = QuizAttemptModel(
          id: 'offline_${DateTime.now().millisecondsSinceEpoch}',
          userId: userId,
          quizId: quizId,
          answers: answers,
          score: 0, // Will be calculated when synced
          totalPoints: 0,
          percentage: 0.0,
          passed: false,
          startedAt: startedAt,
          completedAt: DateTime.now(),
          timeSpent: DateTime.now().difference(startedAt),
        );

        // Add to sync queue
        await LocalStorageService.addPendingSyncOperation({
          'id': '${DateTime.now().millisecondsSinceEpoch}',
          'type': 'quiz_attempt',
          'userId': userId,
          'quizId': quizId,
          'answers': answers.map((a) => a.toJson()).toList(),
          'startedAt': startedAt.toIso8601String(),
          'timestamp': DateTime.now().toIso8601String(),
        });

        return attempt;
      }
    } catch (e) {
      throw Exception('Failed to submit quiz attempt: $e');
    }
  }

  // Set current video playback state
  void setCurrentVideoState({
    required String lessonId,
    required String courseId,
    required int position,
    required bool isPlaying,
  }) {
    _currentLessonId = lessonId;
    _currentCourseId = courseId;
    _currentPosition = position;
    _isPlaying = isPlaying;
    notifyListeners();
  }

  // Set playback speed
  void setPlaybackSpeed(double speed) {
    _playbackSpeed = speed;
    // Save to local storage
    LocalStorageService.setPlaybackSpeed(speed);
    notifyListeners();
  }

  // Load playback speed from storage
  void loadPlaybackSpeed() {
    _playbackSpeed = LocalStorageService.getPlaybackSpeed();
    notifyListeners();
  }

  // Check if lesson is completed
  bool isLessonCompleted(String userId, String courseId, String lessonId) {
    UserProgressModel? progress = getCourseProgress(userId, courseId);
    return progress?.isLessonCompleted(lessonId) ?? false;
  }

  // Check if lesson is bookmarked
  bool isLessonBookmarked(String userId, String courseId, String lessonId) {
    UserProgressModel? progress = getCourseProgress(userId, courseId);
    return progress?.isLessonBookmarked(lessonId) ?? false;
  }

  // Get lesson progress
  LessonProgressModel? getLessonProgress(String userId, String courseId, String lessonId) {
    UserProgressModel? progress = getCourseProgress(userId, courseId);
    return progress?.getLessonProgress(lessonId);
  }

  // Get overall course progress percentage
  double getCourseProgressPercentage(String userId, String courseId) {
    UserProgressModel? progress = getCourseProgress(userId, courseId);
    return progress?.overallProgress ?? 0.0;
  }

  // Get total time spent on course
  Duration getTotalTimeSpent(String userId, String courseId) {
    UserProgressModel? progress = getCourseProgress(userId, courseId);
    return Duration(seconds: progress?.totalTimeSpent ?? 0);
  }

  // Get completed lessons count
  int getCompletedLessonsCount(String userId, String courseId) {
    UserProgressModel? progress = getCourseProgress(userId, courseId);
    return progress?.completedLessons.length ?? 0;
  }

  // Get bookmarked lessons
  List<String> getBookmarkedLessons(String userId, String courseId) {
    UserProgressModel? progress = getCourseProgress(userId, courseId);
    return progress?.bookmarkedLessons ?? [];
  }

  // Sync offline progress when back online
  Future<void> syncOfflineProgress() async {
    try {
      ConnectivityResult connectivity = await Connectivity().checkConnectivity();
      bool isOnline = connectivity != ConnectivityResult.none;

      if (!isOnline) return;

      List<Map<String, dynamic>> pendingOps = LocalStorageService.getPendingSyncOperations();

      for (Map<String, dynamic> operation in pendingOps) {
        try {
          switch (operation['type']) {
            case 'lesson_progress':
              await _firestoreService.updateLessonProgress(
                userId: operation['userId'],
                courseId: operation['courseId'],
                lessonId: operation['lessonId'],
                watchedSeconds: operation['watchedSeconds'],
                totalSeconds: operation['totalSeconds'],
                resumePosition: operation['resumePosition'],
              );
              break;
            case 'toggle_bookmark':
              await _firestoreService.toggleBookmark(
                userId: operation['userId'],
                courseId: operation['courseId'],
                lessonId: operation['lessonId'],
              );
              break;
            case 'quiz_attempt':
              List<UserAnswerModel> answers = (operation['answers'] as List)
                  .map((a) => UserAnswerModel.fromJson(a))
                  .toList();
              await _firestoreService.submitQuizAttempt(
                userId: operation['userId'],
                quizId: operation['quizId'],
                answers: answers,
                startedAt: DateTime.parse(operation['startedAt']),
              );
              break;
          }

          // Remove successful operation from queue
          await LocalStorageService.removeSyncOperation(operation['id']);
        } catch (e) {
          // Log error but continue with other operations
          print('Failed to sync operation ${operation['id']}: $e');
        }
      }
    } catch (e) {
      print('Failed to sync offline progress: $e');
    }
  }

  // Clear all progress data
  void clearProgressData() {
    _userProgress.clear();
    _currentLessonId = null;
    _currentCourseId = null;
    _currentPosition = 0;
    _isPlaying = false;
    notifyListeners();
  }
}