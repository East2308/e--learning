import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import 'package:permission_handler/permission_handler.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Dio _dio = Dio();

  // Get download URL for a video
  Future<String> getVideoDownloadUrl(String videoPath) async {
    try {
      Reference ref = _storage.ref(videoPath);
      return await ref.getDownloadURL();
    } catch (e) {
      throw Exception('Error getting video URL: $e');
    }
  }

  // Get download URL for an image
  Future<String> getImageDownloadUrl(String imagePath) async {
    try {
      Reference ref = _storage.ref(imagePath);
      return await ref.getDownloadURL();
    } catch (e) {
      throw Exception('Error getting image URL: $e');
    }
  }

  // Download video for offline viewing
  Future<String> downloadVideo({
    required String videoUrl,
    required String lessonId,
    required String courseId,
    required Function(double progress) onProgress,
  }) async {
    try {
      // Request storage permission
      bool hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        throw Exception('Storage permission denied');
      }

      // Get app documents directory
      Directory appDocDir = await getApplicationDocumentsDirectory();
      Directory videosDir = Directory('${appDocDir.path}/videos/$courseId');
      
      // Create directory if it doesn't exist
      if (!await videosDir.exists()) {
        await videosDir.create(recursive: true);
      }

      // Download file
      String fileName = '$lessonId.mp4';
      String filePath = '${videosDir.path}/$fileName';

      await _dio.download(
        videoUrl,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            double progress = received / total;
            onProgress(progress);
          }
        },
      );

      return filePath;
    } catch (e) {
      throw Exception('Error downloading video: $e');
    }
  }

  // Download course thumbnail
  Future<String> downloadThumbnail({
    required String thumbnailUrl,
    required String courseId,
  }) async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      Directory thumbnailsDir = Directory('${appDocDir.path}/thumbnails');
      
      if (!await thumbnailsDir.exists()) {
        await thumbnailsDir.create(recursive: true);
      }

      String fileName = '$courseId.jpg';
      String filePath = '${thumbnailsDir.path}/$fileName';

      await _dio.download(thumbnailUrl, filePath);
      return filePath;
    } catch (e) {
      throw Exception('Error downloading thumbnail: $e');
    }
  }

  // Check if video is downloaded locally
  Future<bool> isVideoDownloaded(String lessonId, String courseId) async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      String filePath = '${appDocDir.path}/videos/$courseId/$lessonId.mp4';
      return await File(filePath).exists();
    } catch (e) {
      return false;
    }
  }

  // Get local video path
  Future<String?> getLocalVideoPath(String lessonId, String courseId) async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      String filePath = '${appDocDir.path}/videos/$courseId/$lessonId.mp4';
      
      if (await File(filePath).exists()) {
        return filePath;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Get local thumbnail path
  Future<String?> getLocalThumbnailPath(String courseId) async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      String filePath = '${appDocDir.path}/thumbnails/$courseId.jpg';
      
      if (await File(filePath).exists()) {
        return filePath;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Delete downloaded video
  Future<void> deleteDownloadedVideo(String lessonId, String courseId) async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      String filePath = '${appDocDir.path}/videos/$courseId/$lessonId.mp4';
      
      File file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      throw Exception('Error deleting video: $e');
    }
  }

  // Delete all downloads for a course
  Future<void> deleteAllCourseDownloads(String courseId) async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      Directory courseDir = Directory('${appDocDir.path}/videos/$courseId');
      
      if (await courseDir.exists()) {
        await courseDir.delete(recursive: true);
      }

      // Also delete thumbnail
      String thumbnailPath = '${appDocDir.path}/thumbnails/$courseId.jpg';
      File thumbnailFile = File(thumbnailPath);
      if (await thumbnailFile.exists()) {
        await thumbnailFile.delete();
      }
    } catch (e) {
      throw Exception('Error deleting course downloads: $e');
    }
  }

  // Get total download size for course
  Future<int> getCourseDownloadSize(String courseId) async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      Directory courseDir = Directory('${appDocDir.path}/videos/$courseId');
      
      if (!await courseDir.exists()) {
        return 0;
      }

      int totalSize = 0;
      await for (FileSystemEntity entity in courseDir.list()) {
        if (entity is File) {
          totalSize += await entity.length();
        }
      }

      return totalSize;
    } catch (e) {
      return 0;
    }
  }

  // Get list of downloaded lessons for a course
  Future<List<String>> getDownloadedLessons(String courseId) async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      Directory courseDir = Directory('${appDocDir.path}/videos/$courseId');
      
      if (!await courseDir.exists()) {
        return [];
      }

      List<String> lessonIds = [];
      await for (FileSystemEntity entity in courseDir.list()) {
        if (entity is File && entity.path.endsWith('.mp4')) {
          String fileName = entity.path.split('/').last;
          String lessonId = fileName.split('.').first;
          lessonIds.add(lessonId);
        }
      }

      return lessonIds;
    } catch (e) {
      return [];
    }
  }

  // Upload file (for instructors)
  Future<String> uploadFile({
    required File file,
    required String path,
    required Function(double progress) onProgress,
  }) async {
    try {
      Reference ref = _storage.ref(path);
      
      UploadTask uploadTask = ref.putFile(file);
      
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        double progress = snapshot.bytesTransferred / snapshot.totalBytes;
        onProgress(progress);
      });

      TaskSnapshot snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Error uploading file: $e');
    }
  }

  // Delete file from storage (for instructors)
  Future<void> deleteFile(String path) async {
    try {
      Reference ref = _storage.ref(path);
      await ref.delete();
    } catch (e) {
      throw Exception('Error deleting file: $e');
    }
  }

  // Request storage permission
  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      PermissionStatus status = await Permission.storage.status;
      
      if (status.isDenied) {
        status = await Permission.storage.request();
      }
      
      return status.isGranted;
    } else if (Platform.isIOS) {
      // iOS doesn't require explicit storage permission for app documents directory
      return true;
    }
    
    return false;
  }

  // Get available storage space
  Future<int> getAvailableStorageSpace() async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      // This is an approximation - getting exact available space is platform-specific
      return 1024 * 1024 * 1024; // 1GB as default
    } catch (e) {
      return 0;
    }
  }

  // Clean up old downloads (optional cleanup mechanism)
  Future<void> cleanupOldDownloads({int maxAgeInDays = 30}) async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      Directory videosDir = Directory('${appDocDir.path}/videos');
      
      if (!await videosDir.exists()) return;

      DateTime cutoffDate = DateTime.now().subtract(Duration(days: maxAgeInDays));

      await for (FileSystemEntity entity in videosDir.list(recursive: true)) {
        if (entity is File) {
          FileStat stat = await entity.stat();
          if (stat.modified.isBefore(cutoffDate)) {
            await entity.delete();
          }
        }
      }
    } catch (e) {
      throw Exception('Error cleaning up downloads: $e');
    }
  }
}