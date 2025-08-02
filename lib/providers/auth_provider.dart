import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  
  User? _firebaseUser;
  UserModel? _userModel;
  bool _isLoading = false;
  String? _error;

  // Getters
  User? get firebaseUser => _firebaseUser;
  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _firebaseUser != null;

  AuthProvider() {
    // Listen to auth state changes
    _authService.authStateChanges.listen(_onAuthStateChanged);
  }

  // Handle auth state changes
  Future<void> _onAuthStateChanged(User? user) async {
    _firebaseUser = user;
    
    if (user != null) {
      try {
        _userModel = await _authService.getUserData(user.uid);
      } catch (e) {
        _error = 'Failed to load user data: $e';
      }
    } else {
      _userModel = null;
    }
    
    notifyListeners();
  }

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

  // Register with email and password
  Future<bool> registerWithEmailPassword({
    required String email,
    required String password,
    required String displayName,
    required UserRole role,
  }) async {
    try {
      _setLoading(true);
      clearError();

      await _authService.registerWithEmailPassword(
        email: email,
        password: password,
        displayName: displayName,
        role: role,
      );

      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign in with email and password
  Future<bool> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      _setLoading(true);
      clearError();

      await _authService.signInWithEmailPassword(
        email: email,
        password: password,
      );

      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign in with Google
  Future<bool> signInWithGoogle() async {
    try {
      _setLoading(true);
      clearError();

      final result = await _authService.signInWithGoogle();
      return result != null;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      _setLoading(true);
      clearError();

      await _authService.signOut();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Reset password
  Future<bool> resetPassword(String email) async {
    try {
      _setLoading(true);
      clearError();

      await _authService.resetPassword(email);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Update user profile
  Future<bool> updateProfile({
    String? displayName,
    String? photoUrl,
  }) async {
    try {
      _setLoading(true);
      clearError();

      await _authService.updateUserProfile(
        displayName: displayName,
        photoUrl: photoUrl,
      );

      // Refresh user data
      if (_firebaseUser != null) {
        _userModel = await _authService.getUserData(_firebaseUser!.uid);
        notifyListeners();
      }

      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Check if user is enrolled in course
  Future<bool> isEnrolledInCourse(String courseId) async {
    try {
      return await _authService.isUserEnrolledInCourse(courseId);
    } catch (e) {
      return false;
    }
  }

  // Enroll in course
  Future<bool> enrollInCourse(String courseId) async {
    try {
      _setLoading(true);
      clearError();

      await _authService.enrollInCourse(courseId);

      // Update local user model
      if (_userModel != null) {
        List<String> enrolledCourses = List.from(_userModel!.enrolledCourses);
        if (!enrolledCourses.contains(courseId)) {
          enrolledCourses.add(courseId);
          _userModel = _userModel!.copyWith(enrolledCourses: enrolledCourses);
          notifyListeners();
        }
      }

      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Get user role
  UserRole? get userRole => _userModel?.role;

  // Check if user is instructor
  bool get isInstructor => _userModel?.role == UserRole.instructor;

  // Check if user is student
  bool get isStudent => _userModel?.role == UserRole.student;

  // Check if user is admin
  bool get isAdmin => _userModel?.role == UserRole.admin;

  // Get enrolled courses
  List<String> get enrolledCourses => _userModel?.enrolledCourses ?? [];

  // Refresh user data
  Future<void> refreshUserData() async {
    if (_firebaseUser != null) {
      try {
        _userModel = await _authService.getUserData(_firebaseUser!.uid);
        notifyListeners();
      } catch (e) {
        _error = 'Failed to refresh user data: $e';
        notifyListeners();
      }
    }
  }
}