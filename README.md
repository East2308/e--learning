# ELearn - Full-Featured E-Learning Platform

A comprehensive cross-platform e-learning application built with Flutter and Firebase, offering video course modules, quizzes, progress tracking, bookmarking, and offline access.

## 🚀 Features

### Core Features
- **User Authentication**: Email/Password and Google Sign-In with role-based access (Student/Instructor)
- **Video Course Modules**: Stream and download video lessons organized into modules
- **Interactive Quizzes**: Post-lesson quizzes with instant scoring and progress tracking
- **Progress Tracking**: Visual progress indicators and completion tracking
- **Bookmarking & Resume**: Bookmark favorite lessons and resume from last watched position
- **Offline Access**: Download videos and cache content for offline learning
- **Modern UI/UX**: Clean, responsive Material Design interface

### Technical Features
- **State Management**: Provider pattern for reactive state management
- **Local Storage**: Hive database for offline data caching
- **Video Player**: Customizable video player with playback controls
- **Real-time Sync**: Automatic sync when back online
- **Progress Analytics**: Detailed learning analytics and statistics
- **Download Management**: Smart downloading with progress tracking

## 🛠️ Tech Stack

- **Frontend**: Flutter (Dart) with null safety
- **Backend**: Firebase (Auth, Firestore, Storage, Functions)
- **State Management**: Provider
- **Local Storage**: Hive + SQLite
- **Video Player**: Chewie + video_player
- **UI Framework**: Material Design 3
- **Authentication**: Firebase Auth + Google Sign-In

## 📱 Screenshots

*Add screenshots here after implementation*

## 🔧 Installation & Setup

### Prerequisites
- Flutter SDK (>=3.0.0)
- Firebase Project
- Android Studio / VS Code
- Git

### 1. Clone the Repository
```bash
git clone https://github.com/your-username/elearning-platform.git
cd elearning-platform
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Firebase Setup

#### 3.1 Create Firebase Project
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Create a new project
3. Enable Authentication, Firestore, and Storage

#### 3.2 Configure Authentication
1. In Firebase Console, go to Authentication > Sign-in method
2. Enable Email/Password authentication
3. Enable Google authentication (configure OAuth consent screen)

#### 3.3 Set up Firestore Database
1. Create Firestore database in production mode
2. Update security rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Anyone can read published courses
    match /courses/{courseId} {
      allow read: if resource.data.isPublished == true;
      allow write: if request.auth != null && 
        (request.auth.token.role == 'instructor' || request.auth.token.role == 'admin');
    }
    
    // Users can read/write their own progress
    match /user_progress/{progressId} {
      allow read, write: if request.auth != null && 
        request.auth.uid == resource.data.userId;
    }
    
    // Quiz attempts
    match /quiz_attempts/{attemptId} {
      allow read, write: if request.auth != null && 
        request.auth.uid == resource.data.userId;
    }
  }
}
```

#### 3.4 Configure Storage
1. Set up Firebase Storage rules:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // Videos and thumbnails
    match /videos/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
        request.auth.token.role in ['instructor', 'admin'];
    }
    
    match /thumbnails/{allPaths=**} {
      allow read: if true;
      allow write: if request.auth != null && 
        request.auth.token.role in ['instructor', 'admin'];
    }
    
    // User uploads
    match /user_uploads/{userId}/{allPaths=**} {
      allow read, write: if request.auth != null && 
        request.auth.uid == userId;
    }
  }
}
```

#### 3.5 Add Configuration Files
1. Download `google-services.json` from Firebase Console
2. Place it in `android/app/`
3. For iOS, download `GoogleService-Info.plist` and place in `ios/Runner/`

### 4. Run Code Generation
```bash
flutter packages pub run build_runner build
```

### 5. Run the Application
```bash
flutter run
```

## 📂 Project Structure

```
lib/
├── main.dart                 # App entry point
├── models/                   # Data models
│   ├── user_model.dart
│   ├── course_model.dart
│   ├── quiz_model.dart
│   └── progress_model.dart
├── services/                 # Business logic services
│   ├── auth_service.dart
│   ├── firestore_service.dart
│   ├── storage_service.dart
│   └── local_storage_service.dart
├── providers/                # State management
│   ├── auth_provider.dart
│   ├── course_provider.dart
│   ├── progress_provider.dart
│   └── download_provider.dart
├── screens/                  # UI screens
│   ├── splash_screen.dart
│   ├── auth/
│   ├── home/
│   ├── courses/
│   ├── video/
│   └── quiz/
├── widgets/                  # Reusable widgets
├── utils/                    # Utilities and themes
│   └── app_theme.dart
└── assets/                   # Static assets
```

## 🔑 Key Components

### Authentication Flow
- Splash screen with app initialization
- Login/Register screens with form validation
- Google Sign-In integration
- Role-based access control
- Forgot password functionality

### Course Management
- Course listing with search and filters
- Course detail pages with modules/lessons
- Enrollment system
- Progress tracking per course
- Instructor dashboard (for instructor role)

### Video Player
- Custom video player with controls
- Resume from last position
- Playback speed control
- Bookmarking system
- Download for offline viewing

### Quiz System
- Multiple choice questions
- Instant feedback and scoring
- Progress tracking
- Retry functionality
- Results analytics

### Offline Features
- Video downloads with progress tracking
- Local data caching with Hive
- Offline quiz taking
- Automatic sync when online
- Storage management

## 🚧 Development Guidelines

### Code Style
- Follow Flutter/Dart style guidelines
- Use meaningful variable and function names
- Add comments for complex logic
- Implement proper error handling

### State Management
- Use Provider for app-wide state
- Keep providers focused and single-responsibility
- Implement loading states and error handling
- Use Consumer widgets for UI updates

### Data Management
- Implement offline-first approach
- Cache data locally with Hive
- Sync with Firebase when online
- Handle network connectivity changes

### UI/UX Best Practices
- Follow Material Design guidelines
- Implement responsive layouts
- Add loading indicators and error states
- Ensure accessibility compliance

## 🧪 Testing

### Run Tests
```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/widget_test.dart

# Run with coverage
flutter test --coverage
```

### Test Structure
- Unit tests for services and models
- Widget tests for UI components
- Integration tests for user flows

## 📦 Building for Production

### Android
```bash
flutter build apk --release
# or
flutter build appbundle --release
```

### iOS
```bash
flutter build ios --release
```

## 🚀 Deployment

### Android Play Store
1. Create signed bundle: `flutter build appbundle --release`
2. Upload to Google Play Console
3. Configure store listing and screenshots

### iOS App Store
1. Build for iOS: `flutter build ios --release`
2. Archive in Xcode
3. Upload to App Store Connect

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-feature`
3. Commit changes: `git commit -am 'Add new feature'`
4. Push to branch: `git push origin feature/new-feature`
5. Submit a Pull Request

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🆘 Support

For support and questions:
- Create an issue on GitHub
- Email: support@elearningapp.com
- Documentation: [Wiki](https://github.com/your-username/elearning-platform/wiki)

## 🛣️ Roadmap

### Phase 1 (Current)
- ✅ Basic authentication
- ✅ Course structure
- ✅ Video player
- ✅ Offline capabilities

### Phase 2 (Upcoming)
- [ ] Live streaming courses
- [ ] Discussion forums
- [ ] Advanced analytics
- [ ] Multi-language support

### Phase 3 (Future)
- [ ] AR/VR integration
- [ ] AI-powered recommendations
- [ ] Social learning features
- [ ] Advanced assessment tools

## 📊 Performance Optimization

- Implement lazy loading for course lists
- Optimize video streaming with adaptive bitrate
- Use pagination for large datasets
- Implement image caching and optimization
- Monitor app performance with Firebase Performance

## 🔐 Security Considerations

- Implement proper Firebase security rules
- Validate user inputs on both client and server
- Use HTTPS for all network communications
- Implement proper error handling without exposing sensitive data
- Regular security audits and dependency updates

---

Made with ❤️ using Flutter and Firebase