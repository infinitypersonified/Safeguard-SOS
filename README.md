# 🛡️ Safeguard - Emergency Response Mobile Application

A production-ready emergency response system built with Flutter and Supabase. Safeguard enables students to send real-time SOS alerts with GPS location to administrators, who can then track, acknowledge, and resolve emergency situations efficiently.

## 🎯 Features

### For Students
- **Quick SOS Alerts** - One-tap emergency alerts with automatic location capture
- **Real-time Location Tracking** - Continuous GPS tracking for accurate emergency response
- **Profile Management** - Complete profile with emergency contacts
- **Dark/Light Mode** - Premium glassmorphic UI with theme support

### For Administrators
- **Live Alert Dashboard** - Real-time incoming SOS alerts with notifications
- **Map Integration** - MapTiler showing exact student locations
- **Alert Management** - Acknowledge and resolve alerts with notes
- **Alert History** - Complete history of all emergency alerts
- **Response Metrics** - Track response times and resolution rates

## 🏗️ Tech Stack

### Frontend (Mobile)
- **Flutter 3.x** - Cross-platform mobile framework
- **Dart** - Programming language
- **Riverpod** - State management
- **Supabase Flutter** - Backend as a service
- **flutter_map** - Map integration with MapTiler
- **Geolocator** - Location services

### Backend
- **Supabase** - Database, Authentication, Realtime, Storage
- **PostgreSQL** - Relational database
- **Row Level Security** - Database security

## 📁 Project Structure

```
safeguard/
├── lib/
│   ├── core/
│   │   ├── constants/        # App constants
│   │   ├── theme/           # App theming
│   │   ├── utils/           # Utility functions
│   │   └── widgets/         # Reusable widgets
│   ├── features/
│   │   ├── auth/
│   │   │   ├── data/
│   │   │   │   ├── models/      # User model
│   │   │   │   └── repositories/ # Auth repository
│   │   │   └── presentation/
│   │   │       ├── providers/   # Auth state management
│   │   │       └── screens/     # Login, Signup, Splash
│   │   ├── sos/
│   │   │   ├── data/
│   │   │   │   ├── models/      # SOS Alert model
│   │   │   │   └── services/    # SOS service
│   │   │   └── presentation/
│   │   │       ├── providers/   # SOS state management
│   │   │       └── screens/     # SOS screen
│   │   ├── location/
│   │   │   ├── data/
│   │   │   │   ├── models/      # Location model
│   │   │   │   └── services/    # Location service
│   │   │   └── presentation/
│   │   │       └── providers/   # Location state management
│   │   ├── notification/
│   │   │   ├── data/
│   │   │   │   ├── models/      # Notification model
│   │   │   │   └── services/    # Notification service
│   │   │   └── presentation/
│   │   │       └── providers/   # Notification state management
│   │   ├── student/
│   │   │   └── presentation/
│   │   │       └── screens/     # Student dashboard, Profile
│   │   └── admin/
│   │       └── presentation/
│   │           └── screens/     # Admin dashboard, Alert details
│   └── main.dart
├── backend/
│   └── supabase_schema.sql      # Database schema
└── pubspec.yaml
```

## 🚀 Getting Started

### Prerequisites

1. **Flutter SDK** (3.0+)
   ```bash
   # Check Flutter version
   flutter --version
   ```

2. **Dart SDK**
   ```bash
   # Check Dart version
   dart --version
   ```

3. **Supabase Account**
   - Create account at [supabase.com](https://supabase.com)
   - Create new project
   - Get your Project URL and anon key

4. **MapTiler API Key**
   - Get API key from [maptiler.com](https://maptiler.com)
   - Sign up for free and get your API key

### Setup Steps

#### 1. Clone and Install Dependencies

```bash
# Navigate to project directory
cd safeguard

# Get dependencies
flutter pub get
```

#### 2. Configure Supabase

Update `lib/core/constants/app_constants.dart`:

```dart
class AppConstants {
  static const String supabaseUrl = 'YOUR_SUPABASE_URL';
  static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
  // ...
}
```

#### 3. Setup Supabase Database

1. Open Supabase Dashboard
2. Go to SQL Editor
3. Run the SQL from `backend/supabase_schema.sql`

#### 4. Configure MapTiler

The app uses MapTiler for map tiles. Your API key is configured directly in the app code:

```dart
static const String _mapTilerApiKey = 'YOUR_MAPTILER_API_KEY';
```

**Note:** For production, consider storing the API key in environment variables or a secure configuration.

#### 5. Configure Platform Permissions

**Android** (`android/app/src/main/AndroidManifest.xml`):
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION"/>
<uses-permission android:name="android.permission.VIBRATE"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

**iOS** (`ios/Runner/Info.plist`):
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>We need your location for emergency response</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>We need your location for emergency response</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>We need your location for emergency response</string>
<key>UIBackgroundModes</key>
<array>
    <string>location</string>
    <string>fetch</string>
</array>
```

#### 6. Run the App

```bash
# Run on connected device
flutter run

# Run on specific platform
flutter run -d android
flutter run -d iphone
```

## 📱 App Screens

### Authentication
- **Splash Screen** - Animated logo with auth check
- **Login Screen** - Email/password authentication
- **Signup Screen** - Role selection (Student/Admin)

### Student Features
- **Dashboard** - Quick SOS button, status cards, location display
- **SOS Screen** - Large emergency button with location status
- **Live Location Screen** - Real-time GPS tracking with MapTiler maps
- **Profile Screen** - Editable profile with emergency contacts

### Admin Features
- **Dashboard** - Stats cards, pending/resolved tabs, real-time alerts
- **Alert Details** - Full map view with MapTiler, student info, action buttons

## 🔐 Security Features

- **Row Level Security (RLS)** - Database-level access control
- **Supabase Auth** - Secure authentication with JWT
- **Role-based Access** - Students and Admins with different permissions
- **Secure API Keys** - Environment-based configuration

## 🎨 UI/UX Features

- **Glassmorphism Design** - Modern frosted glass effect
- **Dark/Light Mode** - System theme following
- **Smooth Animations** - Custom animated buttons
- **Responsive Layout** - Adapts to all screen sizes
- **Premium Typography** - Inter font family

## 🔄 Real-time Features

- **Supabase Realtime** - Live SOS alert delivery
- **WebSocket Subscriptions** - Instant notifications
- **Location Updates** - Continuous GPS tracking
- **Status Sync** - Real-time alert status updates

## 📦 Build for Production

### Android
```bash
# Build release APK
flutter build apk --release

# Build app bundle
flutter build appbundle --release
```

### iOS
```bash
# Build for iOS simulator
flutter build ios --simulator --no-codesign

# Build for iOS (requires Apple Developer account)
flutter build ios --release
```

## 🐛 Troubleshooting

### Common Issues

1. **Location Permission Denied**
   - Enable location permissions in device settings
   - Grant "Allow all the time" for background tracking

2. **MapTiler Maps Not Loading**
   - Verify API key is correct
   - Check internet connection
   - Ensure API key has proper permissions

3. **Supabase Connection Failed**
   - Verify project URL and anon key
   - Check internet connection
   - Ensure Supabase project is active

4. **Build Errors**
   - Run `flutter clean`
   - Run `flutter pub get`
   - Update Flutter SDK

## 📄 License

This project is licensed under the MIT License.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## 📞 Support

For support, email support@safeguard.app or create an issue in this repository.

---

**Built with ❤️ by Base44Apps Style Engineering**
