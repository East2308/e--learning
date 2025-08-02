import 'package:hive_flutter/hive_flutter.dart';
import '../models/progress_model.dart';
import '../models/course_model.dart';
import '../models/quiz_model.dart';

class LocalStorageService {
  static const String _progressBoxName = 'user_progress';
  static const String _coursesBoxName = 'courses';
  static const String _quizzesBoxName = 'quizzes';
  static const String _settingsBoxName = 'settings';
  static const String _downloadedLessonsBoxName = 'downloaded_lessons';

  static late Box<UserProgressModel> _progressBox;
  static late Box<CourseModel> _coursesBox;
  static late Box<QuizModel> _quizzesBox;
  static late Box _settingsBox;
  static late Box _downloadedLessonsBox;

  static Future<void> init() async {
    // Register adapters
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(UserProgressModelAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(LessonProgressModelAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(QuizResultModelAdapter());
    }

    // Open boxes
    _progressBox = await Hive.openBox<UserProgressModel>(_progressBoxName);
    _coursesBox = await Hive.openBox<CourseModel>(_coursesBoxName);
    _quizzesBox = await Hive.openBox<QuizModel>(_quizzesBoxName);
    _settingsBox = await Hive.openBox(_settingsBoxName);
    _downloadedLessonsBox = await Hive.openBox(_downloadedLessonsBoxName);
  }

  // =============== PROGRESS MANAGEMENT ===============

  // Save user progress locally
  static Future<void> saveUserProgress(UserProgressModel progress) async {
    String key = '${progress.userId}_${progress.courseId}';
    await _progressBox.put(key, progress);
  }

  // Get user progress locally
  static UserProgressModel? getUserProgress(String userId, String courseId) {
    String key = '${userId}_${courseId}';
    return _progressBox.get(key);
  }

  // Get all user progress
  static List<UserProgressModel> getAllUserProgress(String userId) {
    return _progressBox.values
        .where((progress) => progress.userId == userId)
        .toList();
  }

  // Delete user progress
  static Future<void> deleteUserProgress(String userId, String courseId) async {
    String key = '${userId}_${courseId}';
    await _progressBox.delete(key);
  }

  // =============== COURSE CACHING ===============

  // Cache course locally
  static Future<void> cacheCourse(CourseModel course) async {
    await _coursesBox.put(course.id, course);
  }

  // Cache multiple courses
  static Future<void> cacheMultipleCourses(List<CourseModel> courses) async {
    Map<String, CourseModel> courseMap = {};
    for (CourseModel course in courses) {
      courseMap[course.id] = course;
    }
    await _coursesBox.putAll(courseMap);
  }

  // Get cached course
  static CourseModel? getCachedCourse(String courseId) {
    return _coursesBox.get(courseId);
  }

  // Get all cached courses
  static List<CourseModel> getAllCachedCourses() {
    return _coursesBox.values.toList();
  }

  // Delete cached course
  static Future<void> deleteCachedCourse(String courseId) async {
    await _coursesBox.delete(courseId);
  }

  // Check if course is cached
  static bool isCourseeCached(String courseId) {
    return _coursesBox.containsKey(courseId);
  }

  // =============== QUIZ CACHING ===============

  // Cache quiz locally
  static Future<void> cacheQuiz(QuizModel quiz) async {
    await _quizzesBox.put(quiz.id, quiz);
  }

  // Get cached quiz
  static QuizModel? getCachedQuiz(String quizId) {
    return _quizzesBox.get(quizId);
  }

  // Get cached quizzes by lesson
  static List<QuizModel> getCachedQuizzesByLesson(String lessonId) {
    return _quizzesBox.values
        .where((quiz) => quiz.lessonId == lessonId)
        .toList();
  }

  // Delete cached quiz
  static Future<void> deleteCachedQuiz(String quizId) async {
    await _quizzesBox.delete(quizId);
  }

  // =============== DOWNLOADED LESSONS TRACKING ===============

  // Mark lesson as downloaded
  static Future<void> markLessonAsDownloaded(String courseId, String lessonId) async {
    String key = '${courseId}_$lessonId';
    await _downloadedLessonsBox.put(key, {
      'courseId': courseId,
      'lessonId': lessonId,
      'downloadedAt': DateTime.now().toIso8601String(),
    });
  }

  // Check if lesson is downloaded
  static bool isLessonDownloaded(String courseId, String lessonId) {
    String key = '${courseId}_$lessonId';
    return _downloadedLessonsBox.containsKey(key);
  }

  // Get downloaded lessons for course
  static List<String> getDownloadedLessons(String courseId) {
    List<String> downloadedLessons = [];
    
    for (var entry in _downloadedLessonsBox.toMap().entries) {
      Map<String, dynamic> data = Map<String, dynamic>.from(entry.value);
      if (data['courseId'] == courseId) {
        downloadedLessons.add(data['lessonId']);
      }
    }
    
    return downloadedLessons;
  }

  // Remove downloaded lesson tracking
  static Future<void> removeLessonDownload(String courseId, String lessonId) async {
    String key = '${courseId}_$lessonId';
    await _downloadedLessonsBox.delete(key);
  }

  // Remove all downloaded lessons for course
  static Future<void> removeAllCourseDownloads(String courseId) async {
    List<String> keysToDelete = [];
    
    for (var entry in _downloadedLessonsBox.toMap().entries) {
      Map<String, dynamic> data = Map<String, dynamic>.from(entry.value);
      if (data['courseId'] == courseId) {
        keysToDelete.add(entry.key);
      }
    }
    
    await _downloadedLessonsBox.deleteAll(keysToDelete);
  }

  // =============== SETTINGS MANAGEMENT ===============

  // Save setting
  static Future<void> saveSetting(String key, dynamic value) async {
    await _settingsBox.put(key, value);
  }

  // Get setting
  static T? getSetting<T>(String key, {T? defaultValue}) {
    return _settingsBox.get(key, defaultValue: defaultValue) as T?;
  }

  // Delete setting
  static Future<void> deleteSetting(String key) async {
    await _settingsBox.delete(key);
  }

  // =============== APP SETTINGS ===============

  // Theme settings
  static Future<void> setThemeMode(String themeMode) async {
    await saveSetting('theme_mode', themeMode);
  }

  static String getThemeMode() {
    return getSetting('theme_mode', defaultValue: 'system') ?? 'system';
  }

  // Video quality settings
  static Future<void> setVideoQuality(String quality) async {
    await saveSetting('video_quality', quality);
  }

  static String getVideoQuality() {
    return getSetting('video_quality', defaultValue: 'auto') ?? 'auto';
  }

  // Auto-download settings
  static Future<void> setAutoDownload(bool enabled) async {
    await saveSetting('auto_download', enabled);
  }

  static bool getAutoDownload() {
    return getSetting('auto_download', defaultValue: false) ?? false;
  }

  // Download over cellular
  static Future<void> setDownloadOverCellular(bool enabled) async {
    await saveSetting('download_over_cellular', enabled);
  }

  static bool getDownloadOverCellular() {
    return getSetting('download_over_cellular', defaultValue: false) ?? false;
  }

  // Playback speed settings
  static Future<void> setPlaybackSpeed(double speed) async {
    await saveSetting('playback_speed', speed);
  }

  static double getPlaybackSpeed() {
    return getSetting('playback_speed', defaultValue: 1.0) ?? 1.0;
  }

  // Notification settings
  static Future<void> setNotificationsEnabled(bool enabled) async {
    await saveSetting('notifications_enabled', enabled);
  }

  static bool getNotificationsEnabled() {
    return getSetting('notifications_enabled', defaultValue: true) ?? true;
  }

  // =============== OFFLINE SYNC MANAGEMENT ===============

  // Store pending sync operations
  static Future<void> addPendingSyncOperation(Map<String, dynamic> operation) async {
    List<dynamic> pendingOps = getSetting('pending_sync_operations', defaultValue: <dynamic>[]) ?? <dynamic>[];
    pendingOps.add(operation);
    await saveSetting('pending_sync_operations', pendingOps);
  }

  // Get pending sync operations
  static List<Map<String, dynamic>> getPendingSyncOperations() {
    List<dynamic> pendingOps = getSetting('pending_sync_operations', defaultValue: <dynamic>[]) ?? <dynamic>[];
    return pendingOps.map((op) => Map<String, dynamic>.from(op)).toList();
  }

  // Clear pending sync operations
  static Future<void> clearPendingSyncOperations() async {
    await saveSetting('pending_sync_operations', <dynamic>[]);
  }

  // Remove specific sync operation
  static Future<void> removeSyncOperation(String operationId) async {
    List<Map<String, dynamic>> pendingOps = getPendingSyncOperations();
    pendingOps.removeWhere((op) => op['id'] == operationId);
    await saveSetting('pending_sync_operations', pendingOps);
  }

  // =============== CLEANUP METHODS ===============

  // Clear all cache
  static Future<void> clearAllCache() async {
    await Future.wait([
      _progressBox.clear(),
      _coursesBox.clear(),
      _quizzesBox.clear(),
      _downloadedLessonsBox.clear(),
    ]);
  }

  // Clear old cache (older than specified days)
  static Future<void> clearOldCache({int maxAgeInDays = 30}) async {
    DateTime cutoffDate = DateTime.now().subtract(Duration(days: maxAgeInDays));
    
    // This is a simplified implementation
    // In a real app, you'd want to store timestamps with your cached data
    // and clean up based on those timestamps
    
    // For now, just clear all cache if it's been more than the max age
    String lastClearDate = getSetting('last_cache_clear', defaultValue: '') ?? '';
    if (lastClearDate.isEmpty) {
      await saveSetting('last_cache_clear', DateTime.now().toIso8601String());
      return;
    }
    
    DateTime lastClear = DateTime.parse(lastClearDate);
    if (DateTime.now().difference(lastClear).inDays > maxAgeInDays) {
      await clearAllCache();
      await saveSetting('last_cache_clear', DateTime.now().toIso8601String());
    }
  }

  // Get storage usage
  static Map<String, int> getStorageUsage() {
    return {
      'progress': _progressBox.length,
      'courses': _coursesBox.length,
      'quizzes': _quizzesBox.length,
      'downloaded_lessons': _downloadedLessonsBox.length,
      'settings': _settingsBox.length,
    };
  }

  // Close all boxes (call when app is closing)
  static Future<void> closeBoxes() async {
    await Future.wait([
      _progressBox.close(),
      _coursesBox.close(),
      _quizzesBox.close(),
      _settingsBox.close(),
      _downloadedLessonsBox.close(),
    ]);
  }
}