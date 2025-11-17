# 🌱 PlantMate - Smart Plant Monitoring System (Frontend)

A Flutter mobile application for monitoring plant health using ESP32-based sensors with BLE connectivity, WiFi provisioning, and AI-powered plant identification using Google's Gemini API.

## 📋 Table of Contents

- [Features](#features)
- [Prerequisites](#prerequisites)
- [Installation (Windows)](#installation-windows)
- [Project Structure](#project-structure)
- [Configuration](#configuration)
- [Running the App](#running-the-app)
- [Troubleshooting](#troubleshooting)

---

## ✨ Features

- **BLE Device Scanning** - Discover and connect to ESP32 plant sensors
- **WiFi Provisioning** - Configure ESP32 devices to connect to your WiFi network
- **Real-time Monitoring** - View moisture, temperature, and device status
- **AI Plant Identification** - Use camera to identify plants with Gemini AI
- **Firebase Integration** - Real-time data synchronization with Firebase Realtime Database
- **Offline Detection** - Automatically detect when devices go offline
- **Plant Care Information** - Store and display watering schedules, light requirements, and optimal moisture thresholds

---

## 📦 Prerequisites

### Required Software

1. **Flutter SDK** (version 3.0.0 or higher)
   - Download: https://docs.flutter.dev/get-started/install/windows
   - Add Flutter to PATH

2. **Android Studio** (for Android development)
   - Download: https://developer.android.com/studio
   - Install Android SDK (API level 21 or higher)
   - Install Android SDK Command-line Tools

3. **Visual Studio 2022** (for Windows desktop development)
   - Download: https://visualstudio.microsoft.com/downloads/
   - Install "Desktop development with C++" workload

4. **Git**
   - Download: https://git-scm.com/download/win

5. **Xcode** (for iOS development - Mac only)
   - Download from Mac App Store
   - Minimum version: 13.0
   - iOS deployment target: 13.0+

### Optional Tools

- **VS Code** with Flutter extension
- **Physical Android/iOS device** or emulator for testing

---

## 🔧 Installation (Windows)

### 1. Install Flutter

```bash
# Download Flutter SDK and extract to C:\src\flutter
# Add to PATH: C:\src\flutter\bin

# Verify installation
flutter doctor
```

### 2. Clone the Repository

```bash
git clone https://github.com/Veenc0/Frontend_PlantMate.git
cd Frontend_PlantMate
```

### 3. Install Dependencies

```bash
# Install all Flutter packages
flutter pub get
```

### 4. Configure Firebase

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Create a new project or use existing one
3. Add an Android app and/or iOS app
4. Download configuration files:
   - **Android**: `google-services.json` → Place in `android/app/`
   - **iOS**: `GoogleService-Info.plist` → Place in `ios/Runner/`

5. Enable **Firebase Realtime Database** in Firebase Console
6. Set your database location (e.g., `europe-west1`)
7. Update `ios/Runner/GoogleService-Info.plist` with your database URL:
   ```xml
   <key>DATABASE_URL</key>
   <string>https://YOUR-PROJECT-ID-default-rtdb.YOUR-REGION.firebasedatabase.app</string>
   ```

**Note for Android:** The Firebase configuration is already set up in the Gradle files:
- ✅ Google Services plugin configured in `settings.gradle.kts`
- ✅ Firebase BoM (Bill of Materials) added in `app/build.gradle.kts`
- ✅ Firebase Realtime Database and Storage dependencies included
- 📝 You only need to add `google-services.json` file (step 4 above)

**Note for iOS:** Firebase configuration requires adding `GoogleService-Info.plist` and updating the DATABASE_URL (step 7 above).

### 5. Set Up Environment Variables

Create a `.env` file in the project root:

```bash
# Create .env file
echo GEMINI_API_KEY=your_gemini_api_key_here > .env
```

**Get Gemini API Key:**
1. Go to [Google AI Studio](https://makersuite.google.com/app/apikey)
2. Create a new API key
3. Copy and paste into `.env` file

### 6. Configure Permissions (iOS only)

The app requires camera and Bluetooth permissions. These are already configured in `ios/Runner/Info.plist`, but verify they exist:

```xml
<key>NSCameraUsageDescription</key>
<string>Camera access is required to take photos of your plants for identification.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Photo library access is required to select plant photos.</string>
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Bluetooth is required to connect to plant sensors.</string>
```

---

## 📁 Project Structure

```
Frontend_PlantMate/
├── lib/
│   ├── main.dart                          # Main app entry, navigation, home screen
│   ├── models/
│   │   └── plant_device.dart              # Data models: PlantInfo, PlantIdentification
│   ├── screens/
│   │   └── plant_identification_screen.dart  # AI plant identification UI
│   └── services/
│       └── gemini_services.dart           # Gemini AI API integration
├── android/                               # Android-specific configuration
├── ios/                                   # iOS-specific configuration
├── assets/
│   └── images/                            # App images/icons
├── .env                                   # Environment variables (API keys)
├── pubspec.yaml                           # Flutter dependencies
└── README.md                              # This file
```

### 📄 Key Files Explained

#### `lib/main.dart` (1383+ lines)
**Main application file containing:**
- `MyApp`: Root widget, Firebase initialization
- `HomeScreen`: Main screen with device list, Firebase StreamBuilder for real-time updates
- `DeviceCard`: Individual plant sensor card widget with:
  - Plant name display (uses common name from plantInfo or deviceName)
  - Moisture status (Wet/Good/Needs Water/Offline)
  - Offline detection (checks status field and timestamp fallback)
  - Navigation to detail screen and plant identification
- `DeviceDetailScreen`: Detailed view showing:
  - Current moisture percentage with progress bar
  - Temperature reading
  - Plant care information (species, watering, light, soil)
  - Optimal moisture thresholds
  - "Mark as Watered" button
- `DeviceScanScreen`: BLE scanning interface
  - Scans for devices with name prefix "PlantSensor_"
  - Lists discovered devices with signal strength
  - Bluetooth permission handling with "Open Settings" dialog
- `ProvisioningScreen`: WiFi setup for ESP32
  - WiFi network selection
  - Password input
  - BLE communication to send credentials
  - Success dialog with navigation to plant identification

**Key Functions:**
- `_checkPermissions()`: Requests Bluetooth permissions, shows dialog if permanently denied
- `_startScan()`: Initiates BLE scan for plant sensors
- `_connectAndProvision()`: Sends WiFi credentials via BLE to ESP32

#### `lib/models/plant_device.dart`
**Data models for plant information:**

```dart
class PlantInfo {
  final bool identified;              // Whether plant has been identified
  final String identificationMethod;  // 'gemini_api' or 'manual'
  final String commonName;            // e.g., "Snake Plant"
  final String species;               // e.g., "Sansevieria trifasciata"
  final String watering;              // Watering instructions
  final String light;                 // Light requirements
  final String soil;                  // Soil type
  final int minMoistureThreshold;     // Minimum moisture % (25-40)
  final int maxMoistureThreshold;     // Maximum moisture % (60-80)
  final int identifiedAt;             // Timestamp of identification
  
  // Conversion methods for Firebase
  Map<String, dynamic> toJson()
  factory PlantInfo.fromJson(Map<String, dynamic> json)
}

class PlantIdentification {
  // Same fields as PlantInfo but used for API responses
  // Includes minWateringValue and maxWateringValue
}
```

**Firebase Data Structure:**
```json
{
  "devices": {
    "PS_XXXX": {
      "deviceName": "Test Plant",
      "moisture": 45,
      "temperature": 23,
      "status": "online",
      "timestamp": 1234567890,
      "plantInfo": {
        "identified": true,
        "identificationMethod": "gemini_api",
        "commonName": "Snake Plant",
        "species": "Sansevieria trifasciata",
        "watering": "Water sparingly...",
        "light": "Tolerates low light...",
        "soil": "Well-draining potting mix",
        "minMoistureThreshold": 25,
        "maxMoistureThreshold": 70,
        "identifiedAt": 1763048524371
      }
    }
  }
}
```

#### `lib/screens/plant_identification_screen.dart`
**AI-powered plant identification screen:**

**Features:**
- Camera integration (take photo)
- Gallery picker (select existing photo)
- Gemini AI identification with retry logic
- Manual plant entry form
- Form validation
- Firebase data saving

**Key Functions:**
- `_takePicture()`: Opens camera, captures photo
- `_selectFromGallery()`: Opens photo picker
- `_identifyPlant()`: 
  - Calls GeminiService to identify plant
  - Displays loading indicator
  - Pre-fills form with AI results
  - Handles errors (rate limits, API failures)
- `_saveToFirebase()`:
  - Validates form input
  - Saves plantInfo to Firebase under `devices/{deviceId}/plantInfo`
  - Navigates back to home screen

**UI Components:**
- Image preview with rounded corners
- "Take Photo" and "Select from Gallery" buttons
- "Identify with AI" button (shows when image selected)
- Manual entry form (optional):
  - Common name, species, watering, light, soil
  - Min/max moisture thresholds (numeric input)
- Save button in AppBar

#### `lib/services/gemini_services.dart`
**Google Gemini AI API integration:**

**GeminiService Class:**
- `fromEnv()`: Factory constructor, loads API key from .env
- `identifyPlant(File imageFile)`:
  1. Decodes and resizes image (max 1024px)
  2. Encodes as JPEG base64
  3. Sends to Gemini API with structured prompt
  4. Parses JSON response
  5. Returns PlantIdentification object
  6. Retry logic for 503 errors (3 retries with exponential backoff)
  7. Rate limit detection for 429 errors

**API Configuration:**
- Endpoint: `https://generativelanguage.googleapis.com/v1/models/gemini-2.0-flash:generateContent`
- Model: `gemini-2.0-flash` (fast, efficient)
- Temperature: 0.4 (focused, consistent responses)
- Max tokens: 1024

**Prompt Engineering:**
- Requests JSON-only response (no markdown)
- Asks for species, common name, confidence estimate
- Includes care tips: watering, light, soil
- Requests moisture thresholds (min: 25-40%, max: 60-80%)

**Error Handling:**
- 503 (Service Overloaded): Auto-retry with delays (2s, 4s, 6s)
- 429 (Rate Limit): User-friendly error message
- Low confidence (<30%): Suggests retaking photo
- Image decode errors: Validation messages

---

## ⚙️ Configuration

### Firebase Setup

1. **Realtime Database Rules** (for development):
```json
{
  "rules": {
    "devices": {
      ".read": true,
      ".write": true
    }
  }
}
```

⚠️ **Production**: Implement proper authentication and security rules

### Environment Variables

`.env` file:
```env
GEMINI_API_KEY=your_actual_api_key_here
```

**Note**: Never commit `.env` to version control. It's already in `.gitignore`.

### API Rate Limits (Free Tier)

**Gemini API:**
- 15 requests per minute (RPM)
- 1,500 requests per day (RPD)
- 4 million tokens per minute

**Tip**: If you hit rate limits, wait 5-10 minutes or use manual plant entry.

---

## 🚀 Running the App

### Check Environment

```bash
# Verify Flutter installation
flutter doctor

# List connected devices
flutter devices
```

### Run on Android

```bash
# Connect Android device or start emulator
# Enable USB debugging on device

# First time setup: Verify Firebase configuration
# Make sure google-services.json is in android/app/

# Run app
flutter run

# Or specify Android device explicitly
flutter run -d <android-device-id>
```

**Android Prerequisites:**
- ✅ `google-services.json` placed in `android/app/`
- ✅ USB debugging enabled on device
- ✅ Device connected or emulator running
- ✅ Minimum Android version: 5.0 (API 21)

**First Run Note:** 
- Android will automatically sync Gradle files
- This may take 2-5 minutes on first build
- Subsequent runs will be much faster

**Permissions on Android:**
When you first run the app, Android will prompt for:
1. Bluetooth permissions
2. Location permissions (required for BLE scanning)
3. Camera permissions
4. Storage permissions

Grant all permissions to use all features.

### Run on iOS (Mac only)

```bash
# Install CocoaPods dependencies
cd ios
pod install
cd ..

# Run on connected iPhone
flutter run -d <device-id>

# Find device ID
flutter devices
```

### Run on Windows Desktop

```bash
flutter run -d windows
```

### Build Release APK (Android)

```bash
# Build APK
flutter build apk --release

# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Build iOS App (Mac only)

```bash
# Build IPA
flutter build ios --release

# Or open in Xcode for signing
open ios/Runner.xcworkspace
```

---

## 🐛 Troubleshooting

### Common Issues

#### 1. "Bluetooth permissions permanently denied"

**Solution:**
- Tap "Open Settings" button in the app dialog
- Or manually: Settings → PlantMate → Enable Bluetooth permissions

#### 2. "Gemini API error: 429 - Rate limit"

**Solution:**
- Wait 5-10 minutes before retrying
- Use manual plant entry instead
- Consider upgrading to paid API tier for higher limits

#### 3. "Firebase Database URL not found" (iOS)

**Solution:**
- Open `ios/Runner/GoogleService-Info.plist`
- Add:
```xml
<key>DATABASE_URL</key>
<string>https://YOUR-PROJECT-default-rtdb.YOUR-REGION.firebasedatabase.app</string>
```

#### 4. "Camera not opening"

**Solution:**
- Check `Info.plist` has camera permissions
- Restart app after permission grant
- Test on physical device (simulator cameras are limited)

#### 5. "Device shows as 'Offline'"

**Possible causes:**
- ESP32 is unplugged or disconnected from WiFi
- Firebase timestamp not updating (ESP32 not sending data)
- Check ESP32 is calling `update_presence_online()` regularly

**Debug:**
- Check Firebase console for recent updates
- Verify ESP32 WiFi connection
- Check ESP32 serial logs

#### 6. "google-services.json not found" (Android)

**Solution:**
- Download `google-services.json` from Firebase Console
- Place it in: `android/app/google-services.json`
- **Important:** Must be in `android/app/` NOT `android/`
- Run `flutter clean` and `flutter pub get`
- Try building again

#### 7. "Gradle sync failed" (Android)

**Solution:**
```bash
# Clean everything
flutter clean
flutter pub get

# Try running again
flutter run
```

**If still failing:**
- Check internet connection (Gradle downloads dependencies)
- Verify `google-services.json` is in correct location
- Make sure Android Studio is not running (can lock files)
- Try deleting `android/.gradle` folder and rebuild

#### 8. Build errors on Windows

```bash
# Clean build
flutter clean
flutter pub get

# Clear cache
flutter pub cache repair

# Rebuild
flutter run
```

#### 9. iOS Code Signing Issues

**Solution (Free Apple Developer Account):**
- Open `ios/Runner.xcworkspace` in Xcode
- Select Runner → Signing & Capabilities
- Choose your Apple ID team
- Change bundle ID to unique identifier
- Note: Free accounts require re-signing every 7 days

---

## 🔄 Development Workflow

### Hot Reload (Fast UI updates)

```bash
# While app is running, press 'r' in terminal
r
```

### Hot Restart (Full state reset)

```bash
# While app is running, press 'R' in terminal
R
```

### Update Dependencies

```bash
# Update packages
flutter pub upgrade

# For iOS, also update pods
cd ios && pod update && cd ..
```

### Debugging

```bash
# Run with verbose logging
flutter run -v

# View logs
flutter logs

# Analyze code
flutter analyze
```

---

## 📱 Testing

### Test BLE Scanning
1. Ensure ESP32 is powered and advertising as "PlantSensor_XXXX"
2. Open app → Tap "+" button
3. Grant Bluetooth permissions
4. Verify device appears in scan list

### Test WiFi Provisioning
1. Scan for device
2. Tap device card
3. Select WiFi network
4. Enter password
5. Tap "Connect"
6. Verify success dialog appears

### Test Plant Identification
1. Add a device (or use existing)
2. Tap "Add Plant Info" button
3. Take photo or select from gallery
4. Tap "Identify with AI"
5. Verify plant info appears
6. Tap "Save" in AppBar
7. Return to home screen - plant name should update

### Test Offline Detection
1. Unplug an ESP32 device
2. Wait 5 minutes
3. Verify card shows "Device Offline" banner with grey background

---

## 📚 Additional Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Firebase Flutter Setup](https://firebase.google.com/docs/flutter/setup)
- [Gemini API Documentation](https://ai.google.dev/docs)
- [flutter_blue_plus Package](https://pub.dev/packages/flutter_blue_plus)

---

## 👥 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit changes (`git commit -m 'Add AmazingFeature'`)
4. Push to branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

---

## 📄 License

This project is part of a university project for plant monitoring systems.

---

## 🙋 Support

For issues and questions:
- Check the [Troubleshooting](#troubleshooting) section
- Review Firebase Console for data issues
- Check ESP32 serial logs for hardware issues
- Verify API keys and configuration files

---

**Last Updated**: November 16, 2025
