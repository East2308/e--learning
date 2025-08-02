import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/course_model.dart';
import '../services/storage_service.dart';
import '../services/local_storage_service.dart';

class DownloadProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  
  Map<String, DownloadItem> _downloads = {};
  bool _isDownloading = false;
  String? _error;
  
  // Download settings
  bool _downloadOverCellular = false;
  bool _autoDownload = false;
  String _videoQuality = 'auto';

  // Getters
  Map<String, DownloadItem> get downloads => _downloads;
  bool get isDownloading => _isDownloading;
  String? get error => _error;
  bool get downloadOverCellular => _downloadOverCellular;
  bool get autoDownload => _autoDownload;
  String get videoQuality => _videoQuality;

  DownloadProvider() {
    _loadSettings();
    _loadDownloadStates();
  }

  // Load settings from storage
  void _loadSettings() {
    _downloadOverCellular = LocalStorageService.getDownloadOverCellular();
    _autoDownload = LocalStorageService.getAutoDownload();
    _videoQuality = LocalStorageService.getVideoQuality();
  }

  // Load download states from storage
  void _loadDownloadStates() {
    // This would load the current download states from local storage
    // For now, we'll populate with empty state
    notifyListeners();
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Check connectivity before download
  Future<bool> _checkConnectivity() async {
    ConnectivityResult connectivity = await Connectivity().checkConnectivity();
    
    if (connectivity == ConnectivityResult.none) {
      _error = 'No internet connection';
      notifyListeners();
      return false;
    }

    if (connectivity == ConnectivityResult.mobile && !_downloadOverCellular) {
      _error = 'Downloads over cellular data are disabled';
      notifyListeners();
      return false;
    }

    return true;
  }

  // Download a single lesson
  Future<void> downloadLesson({
    required String courseId,
    required LessonModel lesson,
    required String videoUrl,
  }) async {
    try {
      if (!await _checkConnectivity()) return;

      String downloadKey = '${courseId}_${lesson.id}';
      
      // Check if already downloaded
      if (await _storageService.isVideoDownloaded(lesson.id, courseId)) {
        _error = 'Lesson already downloaded';
        notifyListeners();
        return;
      }

      // Check if already downloading
      if (_downloads.containsKey(downloadKey) && 
          _downloads[downloadKey]!.status == DownloadStatus.downloading) {
        _error = 'Lesson is already being downloaded';
        notifyListeners();
        return;
      }

      // Create download item
      DownloadItem downloadItem = DownloadItem(
        id: downloadKey,
        courseId: courseId,
        lessonId: lesson.id,
        lessonTitle: lesson.title,
        status: DownloadStatus.downloading,
        progress: 0.0,
        startTime: DateTime.now(),
      );

      _downloads[downloadKey] = downloadItem;
      _isDownloading = true;
      notifyListeners();

      // Start download
      String localPath = await _storageService.downloadVideo(
        videoUrl: videoUrl,
        lessonId: lesson.id,
        courseId: courseId,
        onProgress: (progress) {
          _downloads[downloadKey] = downloadItem.copyWith(progress: progress);
          notifyListeners();
        },
      );

      // Update download item as completed
      _downloads[downloadKey] = downloadItem.copyWith(
        status: DownloadStatus.completed,
        progress: 1.0,
        localPath: localPath,
        endTime: DateTime.now(),
      );

      // Mark as downloaded in local storage
      await LocalStorageService.markLessonAsDownloaded(courseId, lesson.id);

      _error = null;
      _checkIfStillDownloading();
      notifyListeners();
    } catch (e) {
      String downloadKey = '${courseId}_${lesson.id}';
      if (_downloads.containsKey(downloadKey)) {
        _downloads[downloadKey] = _downloads[downloadKey]!.copyWith(
          status: DownloadStatus.failed,
          error: e.toString(),
        );
      }
      _error = 'Failed to download lesson: $e';
      _checkIfStillDownloading();
      notifyListeners();
    }
  }

  // Download entire course
  Future<void> downloadCourse({
    required CourseModel course,
    List<String>? specificLessons,
  }) async {
    try {
      if (!await _checkConnectivity()) return;

      List<LessonModel> lessonsToDownload = [];
      
      // Collect lessons to download
      for (ModuleModel module in course.modules) {
        for (LessonModel lesson in module.lessons) {
          bool shouldDownload = specificLessons?.contains(lesson.id) ?? true;
          bool alreadyDownloaded = await _storageService.isVideoDownloaded(lesson.id, course.id);
          
          if (shouldDownload && !alreadyDownloaded) {
            lessonsToDownload.add(lesson);
          }
        }
      }

      if (lessonsToDownload.isEmpty) {
        _error = 'No lessons to download';
        notifyListeners();
        return;
      }

      // Download course thumbnail first
      try {
        await _storageService.downloadThumbnail(
          thumbnailUrl: course.thumbnailUrl,
          courseId: course.id,
        );
      } catch (e) {
        print('Failed to download thumbnail: $e');
      }

      // Download lessons sequentially to avoid overwhelming the device
      for (LessonModel lesson in lessonsToDownload) {
        if (lesson.type == LessonType.video) {
          await downloadLesson(
            courseId: course.id,
            lesson: lesson,
            videoUrl: lesson.videoUrl,
          );

          // Small delay between downloads
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }
    } catch (e) {
      _error = 'Failed to download course: $e';
      notifyListeners();
    }
  }

  // Pause download
  void pauseDownload(String downloadKey) {
    if (_downloads.containsKey(downloadKey)) {
      _downloads[downloadKey] = _downloads[downloadKey]!.copyWith(
        status: DownloadStatus.paused,
      );
      _checkIfStillDownloading();
      notifyListeners();
    }
  }

  // Resume download
  Future<void> resumeDownload(String downloadKey) async {
    if (_downloads.containsKey(downloadKey)) {
      DownloadItem item = _downloads[downloadKey]!;
      
      // For simplicity, we'll restart the download
      // In a real app, you'd want to implement proper resume functionality
      await deleteDownload(downloadKey);
      
      // You would need to get the lesson and video URL again to restart
      // This is a simplified implementation
    }
  }

  // Cancel download
  Future<void> cancelDownload(String downloadKey) async {
    if (_downloads.containsKey(downloadKey)) {
      DownloadItem item = _downloads[downloadKey]!;
      
      // Delete partial download
      try {
        await _storageService.deleteDownloadedVideo(item.lessonId, item.courseId);
      } catch (e) {
        print('Failed to delete partial download: $e');
      }

      _downloads.remove(downloadKey);
      _checkIfStillDownloading();
      notifyListeners();
    }
  }

  // Delete download
  Future<void> deleteDownload(String downloadKey) async {
    if (_downloads.containsKey(downloadKey)) {
      DownloadItem item = _downloads[downloadKey]!;
      
      try {
        await _storageService.deleteDownloadedVideo(item.lessonId, item.courseId);
        await LocalStorageService.removeLessonDownload(item.courseId, item.lessonId);
        
        _downloads.remove(downloadKey);
        notifyListeners();
      } catch (e) {
        _error = 'Failed to delete download: $e';
        notifyListeners();
      }
    }
  }

  // Delete all downloads for a course
  Future<void> deleteAllCourseDownloads(String courseId) async {
    try {
      await _storageService.deleteAllCourseDownloads(courseId);
      await LocalStorageService.removeAllCourseDownloads(courseId);
      
      // Remove from downloads map
      _downloads.removeWhere((key, value) => value.courseId == courseId);
      notifyListeners();
    } catch (e) {
      _error = 'Failed to delete course downloads: $e';
      notifyListeners();
    }
  }

  // Check if lesson is downloaded
  Future<bool> isLessonDownloaded(String courseId, String lessonId) async {
    return await _storageService.isVideoDownloaded(lessonId, courseId);
  }

  // Get local video path
  Future<String?> getLocalVideoPath(String courseId, String lessonId) async {
    return await _storageService.getLocalVideoPath(lessonId, courseId);
  }

  // Get download progress for lesson
  double? getDownloadProgress(String courseId, String lessonId) {
    String downloadKey = '${courseId}_$lessonId';
    return _downloads[downloadKey]?.progress;
  }

  // Get download status for lesson
  DownloadStatus? getDownloadStatus(String courseId, String lessonId) {
    String downloadKey = '${courseId}_$lessonId';
    return _downloads[downloadKey]?.status;
  }

  // Get downloaded lessons for course
  Future<List<String>> getDownloadedLessons(String courseId) async {
    return await _storageService.getDownloadedLessons(courseId);
  }

  // Get course download size
  Future<String> getCourseDownloadSize(String courseId) async {
    int sizeInBytes = await _storageService.getCourseDownloadSize(courseId);
    return _formatFileSize(sizeInBytes);
  }

  // Get total download size
  Future<String> getTotalDownloadSize() async {
    // This would calculate total size across all courses
    // Simplified implementation
    return '0 MB';
  }

  // Update download settings
  Future<void> updateDownloadOverCellular(bool enabled) async {
    _downloadOverCellular = enabled;
    await LocalStorageService.setDownloadOverCellular(enabled);
    notifyListeners();
  }

  Future<void> updateAutoDownload(bool enabled) async {
    _autoDownload = enabled;
    await LocalStorageService.setAutoDownload(enabled);
    notifyListeners();
  }

  Future<void> updateVideoQuality(String quality) async {
    _videoQuality = quality;
    await LocalStorageService.setVideoQuality(quality);
    notifyListeners();
  }

  // Clean up old downloads
  Future<void> cleanupOldDownloads() async {
    try {
      await _storageService.cleanupOldDownloads();
      notifyListeners();
    } catch (e) {
      _error = 'Failed to cleanup downloads: $e';
      notifyListeners();
    }
  }

  // Get download statistics
  Map<String, dynamic> getDownloadStats() {
    int completedCount = 0;
    int downloadingCount = 0;
    int failedCount = 0;

    for (DownloadItem item in _downloads.values) {
      switch (item.status) {
        case DownloadStatus.completed:
          completedCount++;
          break;
        case DownloadStatus.downloading:
          downloadingCount++;
          break;
        case DownloadStatus.failed:
          failedCount++;
          break;
        default:
          break;
      }
    }

    return {
      'total': _downloads.length,
      'completed': completedCount,
      'downloading': downloadingCount,
      'failed': failedCount,
    };
  }

  // Helper methods
  void _checkIfStillDownloading() {
    _isDownloading = _downloads.values.any(
      (item) => item.status == DownloadStatus.downloading
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  // Clear all download data
  void clearDownloadData() {
    _downloads.clear();
    _isDownloading = false;
    _error = null;
    notifyListeners();
  }
}

// Download item model
class DownloadItem {
  final String id;
  final String courseId;
  final String lessonId;
  final String lessonTitle;
  final DownloadStatus status;
  final double progress;
  final DateTime startTime;
  final DateTime? endTime;
  final String? localPath;
  final String? error;

  const DownloadItem({
    required this.id,
    required this.courseId,
    required this.lessonId,
    required this.lessonTitle,
    required this.status,
    required this.progress,
    required this.startTime,
    this.endTime,
    this.localPath,
    this.error,
  });

  DownloadItem copyWith({
    String? id,
    String? courseId,
    String? lessonId,
    String? lessonTitle,
    DownloadStatus? status,
    double? progress,
    DateTime? startTime,
    DateTime? endTime,
    String? localPath,
    String? error,
  }) {
    return DownloadItem(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      lessonId: lessonId ?? this.lessonId,
      lessonTitle: lessonTitle ?? this.lessonTitle,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      localPath: localPath ?? this.localPath,
      error: error ?? this.error,
    );
  }

  Duration? get downloadTime {
    if (endTime != null) {
      return endTime!.difference(startTime);
    }
    return null;
  }
}

enum DownloadStatus {
  pending,
  downloading,
  paused,
  completed,
  failed,
  cancelled,
}