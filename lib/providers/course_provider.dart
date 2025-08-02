import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/course_model.dart';
import '../models/quiz_model.dart';
import '../services/firestore_service.dart';
import '../services/local_storage_service.dart';

class CourseProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  
  List<CourseModel> _courses = [];
  List<CourseModel> _enrolledCourses = [];
  List<CourseModel> _featuredCourses = [];
  CourseModel? _selectedCourse;
  
  bool _isLoading = false;
  bool _isLoadingCourse = false;
  String? _error;
  String _searchQuery = '';
  String _selectedCategory = 'All';

  // Getters
  List<CourseModel> get courses => _courses;
  List<CourseModel> get enrolledCourses => _enrolledCourses;
  List<CourseModel> get featuredCourses => _featuredCourses;
  CourseModel? get selectedCourse => _selectedCourse;
  bool get isLoading => _isLoading;
  bool get isLoadingCourse => _isLoadingCourse;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  // Get filtered courses based on search and category
  List<CourseModel> get filteredCourses {
    List<CourseModel> filtered = _courses;

    // Filter by category
    if (_selectedCategory != 'All') {
      filtered = filtered.where((course) => 
        course.tags.contains(_selectedCategory)).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((course) =>
        course.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        course.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        course.instructorName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        course.tags.any((tag) => tag.toLowerCase().contains(_searchQuery.toLowerCase()))
      ).toList();
    }

    return filtered;
  }

  // Get unique categories from all courses
  List<String> get categories {
    Set<String> categorySet = {'All'};
    for (CourseModel course in _courses) {
      categorySet.addAll(course.tags);
    }
    return categorySet.toList()..sort();
  }

  // Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Set course loading state
  void _setCourseLoading(bool loading) {
    _isLoadingCourse = loading;
    notifyListeners();
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Load all courses
  Future<void> loadCourses({bool forceRefresh = false}) async {
    try {
      _setLoading(true);
      clearError();

      // Check connectivity
      ConnectivityResult connectivity = await Connectivity().checkConnectivity();
      bool isOnline = connectivity != ConnectivityResult.none;

      if (isOnline || forceRefresh) {
        // Load from Firestore
        _courses = await _firestoreService.getAllCourses();
        
        // Cache courses locally
        await LocalStorageService.cacheMultipleCourses(_courses);
      } else {
        // Load from cache
        _courses = LocalStorageService.getAllCachedCourses();
      }

      // Set featured courses (first 5 courses with highest ratings)
      _featuredCourses = List.from(_courses)
        ..sort((a, b) => b.rating.compareTo(a.rating))
        ..take(5).toList();

      notifyListeners();
    } catch (e) {
      _error = 'Failed to load courses: $e';
      
      // Try to load from cache on error
      _courses = LocalStorageService.getAllCachedCourses();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Load enrolled courses for user
  Future<void> loadEnrolledCourses(List<String> enrolledCourseIds) async {
    try {
      _enrolledCourses.clear();
      
      for (String courseId in enrolledCourseIds) {
        CourseModel? course = await getCourseById(courseId);
        if (course != null) {
          _enrolledCourses.add(course);
        }
      }
      
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load enrolled courses: $e';
      notifyListeners();
    }
  }

  // Get course by ID
  Future<CourseModel?> getCourseById(String courseId) async {
    try {
      // First check if course is already in memory
      CourseModel? course = _courses.firstWhere(
        (c) => c.id == courseId,
        orElse: () => throw StateError('Course not found'),
      );
      
      if (course != null) return course;
    } catch (e) {
      // Course not in memory, try to fetch it
    }

    try {
      // Check cache first
      CourseModel? cachedCourse = LocalStorageService.getCachedCourse(courseId);
      if (cachedCourse != null) return cachedCourse;

      // Fetch from Firestore
      CourseModel? course = await _firestoreService.getCourseById(courseId);
      
      if (course != null) {
        // Cache the course
        await LocalStorageService.cacheCourse(course);
      }
      
      return course;
    } catch (e) {
      throw Exception('Failed to get course: $e');
    }
  }

  // Select a course for detailed view
  Future<void> selectCourse(String courseId) async {
    try {
      _setCourseLoading(true);
      clearError();

      _selectedCourse = await getCourseById(courseId);
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load course details: $e';
      notifyListeners();
    } finally {
      _setCourseLoading(false);
    }
  }

  // Clear selected course
  void clearSelectedCourse() {
    _selectedCourse = null;
    notifyListeners();
  }

  // Search courses
  Future<void> searchCourses(String query) async {
    try {
      _setLoading(true);
      clearError();

      if (query.isEmpty) {
        await loadCourses();
        return;
      }

      // Check connectivity
      ConnectivityResult connectivity = await Connectivity().checkConnectivity();
      bool isOnline = connectivity != ConnectivityResult.none;

      if (isOnline) {
        _courses = await _firestoreService.searchCourses(query);
      } else {
        // Search in cached courses
        List<CourseModel> cachedCourses = LocalStorageService.getAllCachedCourses();
        _courses = cachedCourses.where((course) =>
          course.title.toLowerCase().contains(query.toLowerCase()) ||
          course.description.toLowerCase().contains(query.toLowerCase()) ||
          course.instructorName.toLowerCase().contains(query.toLowerCase()) ||
          course.tags.any((tag) => tag.toLowerCase().contains(query.toLowerCase()))
        ).toList();
      }

      notifyListeners();
    } catch (e) {
      _error = 'Failed to search courses: $e';
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Set search query
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // Set selected category
  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  // Get courses by category
  Future<void> loadCoursesByCategory(String category) async {
    try {
      _setLoading(true);
      clearError();

      if (category == 'All') {
        await loadCourses();
        return;
      }

      // Check connectivity
      ConnectivityResult connectivity = await Connectivity().checkConnectivity();
      bool isOnline = connectivity != ConnectivityResult.none;

      if (isOnline) {
        _courses = await _firestoreService.getCoursesByTag(category);
      } else {
        // Filter cached courses by category
        List<CourseModel> cachedCourses = LocalStorageService.getAllCachedCourses();
        _courses = cachedCourses.where((course) => 
          course.tags.contains(category)).toList();
      }

      notifyListeners();
    } catch (e) {
      _error = 'Failed to load courses by category: $e';
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Get courses by instructor
  Future<List<CourseModel>> getCoursesByInstructor(String instructorId) async {
    try {
      return await _firestoreService.getCoursesByInstructor(instructorId);
    } catch (e) {
      throw Exception('Failed to get instructor courses: $e');
    }
  }

  // Get quiz for lesson
  Future<QuizModel?> getQuizForLesson(String lessonId) async {
    try {
      // Check cache first
      List<QuizModel> cachedQuizzes = LocalStorageService.getCachedQuizzesByLesson(lessonId);
      if (cachedQuizzes.isNotEmpty) {
        return cachedQuizzes.first;
      }

      // Fetch from Firestore
      QuizModel? quiz = await _firestoreService.getQuizByLessonId(lessonId);
      
      if (quiz != null) {
        // Cache the quiz
        await LocalStorageService.cacheQuiz(quiz);
      }
      
      return quiz;
    } catch (e) {
      throw Exception('Failed to get quiz: $e');
    }
  }

  // Refresh courses
  Future<void> refreshCourses() async {
    await loadCourses(forceRefresh: true);
  }

  // Get lesson by ID from selected course
  LessonModel? getLessonById(String lessonId) {
    if (_selectedCourse == null) return null;

    for (ModuleModel module in _selectedCourse!.modules) {
      for (LessonModel lesson in module.lessons) {
        if (lesson.id == lessonId) return lesson;
      }
    }
    return null;
  }

  // Get module by ID from selected course
  ModuleModel? getModuleById(String moduleId) {
    if (_selectedCourse == null) return null;

    for (ModuleModel module in _selectedCourse!.modules) {
      if (module.id == moduleId) return module;
    }
    return null;
  }

  // Get next lesson in course
  LessonModel? getNextLesson(String currentLessonId) {
    if (_selectedCourse == null) return null;

    bool foundCurrent = false;
    
    for (ModuleModel module in _selectedCourse!.modules) {
      for (LessonModel lesson in module.lessons) {
        if (foundCurrent) return lesson;
        if (lesson.id == currentLessonId) foundCurrent = true;
      }
    }
    return null;
  }

  // Get previous lesson in course
  LessonModel? getPreviousLesson(String currentLessonId) {
    if (_selectedCourse == null) return null;

    LessonModel? previousLesson;
    
    for (ModuleModel module in _selectedCourse!.modules) {
      for (LessonModel lesson in module.lessons) {
        if (lesson.id == currentLessonId) return previousLesson;
        previousLesson = lesson;
      }
    }
    return null;
  }

  // Check if user can access lesson (based on course progression)
  bool canAccessLesson(String lessonId, List<String> completedLessons) {
    if (_selectedCourse == null) return false;

    // Find the lesson and check if all previous lessons are completed
    for (ModuleModel module in _selectedCourse!.modules) {
      for (int i = 0; i < module.lessons.length; i++) {
        LessonModel lesson = module.lessons[i];
        if (lesson.id == lessonId) {
          // Check if all previous lessons in this module are completed
          for (int j = 0; j < i; j++) {
            if (!completedLessons.contains(module.lessons[j].id)) {
              return false;
            }
          }
          return true;
        }
      }
    }
    return false;
  }
}