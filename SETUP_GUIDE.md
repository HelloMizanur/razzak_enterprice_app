# 📱 Razzaq Enterprise App — সম্পূর্ণ Setup Guide
### Flutter + Firebase | June 2026 Latest Versions

---

## ✅ App এ যা আছে
- Email/Password Login
- Owner 👑 ও Manager 🧑‍💼 role-based access
- Dashboard — profit/loss chart, filter by today/month
- Sales — add, delete, collect due
- Purchase — add, delete
- Stock — real-time inventory, low-stock alert
- Products — add/delete dropdown items
- Activity Log — সব কাজের history
- Users — manager add/remove (owner only)
- Manager changes → yellow "Pending" → owner approve করবেন

---

## 🛠️ STEP 1 — Tools Install করুন

### Flutter SDK
1. https://docs.flutter.dev/get-started/install/windows এ যান
2. Flutter SDK download করুন → `C:\flutter` এ extract করুন
3. Windows PATH এ `C:\flutter\bin` add করুন
4. Terminal এ run করুন:
   ```
   flutter doctor
   ```
   সব ✓ হওয়া পর্যন্ত fix করুন

### Android Studio
1. https://developer.android.com/studio download করুন
2. Install করুন → SDK Manager খুলুন → install করুন:
   - Android SDK Platform **35**
   - Android SDK Build-Tools **35.0.0**
   - NDK **27.0.12077973**
3. Run করুন:
   ```
   flutter doctor --android-licenses
   ```
   সব `y` press করুন

### Java (JDK 17)
- Android Studio সাথে আসে। না আসলে:
- https://adoptium.net থেকে JDK 17 download করুন

---

## 🔥 STEP 2 — Firebase Project তৈরি করুন

1. https://console.firebase.google.com যান
2. **"Add project"** click করুন
3. Project name: `razzaq-enterprise`
4. Google Analytics: disable করুন (optional)
5. **"Create project"** click করুন

---

## 📱 STEP 3 — Android App Add করুন

1. Firebase Console এ **Android icon** click করুন
2. **Android package name**: `com.razzaq.enterprise`
3. **App nickname**: Razzaq Enterprise
4. **"Register app"** click করুন
5. **`google-services.json`** download করুন
6. এই file টি রাখুন: `android/app/google-services.json`

---

## ⚙️ STEP 4 — Firebase Services Enable করুন

### Authentication
1. Firebase Console → **Authentication** → **Get started**
2. **Email/Password** click করুন → **Enable** → **Save**

### Firestore Database
1. Firebase Console → **Firestore Database** → **Create database**
2. **"Start in test mode"** select করুন
3. Region: **`asia-south1`** (Bangladesh এর কাছে)
4. **Done** click করুন

### Security Rules Apply করুন
1. Firebase Console → Firestore → **Rules** tab
2. `firestore.rules` file এর সব content copy করুন
3. Paste করুন → **Publish** করুন

---

## 👤 STEP 5 — Owner Account তৈরি করুন

### Firebase Authentication এ user create করুন:
1. Firebase Console → **Authentication** → **Users** tab
2. **"Add user"** click করুন
3. Email ও Password দিন → **Add user**
4. তৈরি হওয়া **UID** copy করুন (e.g., `abc123xyz`)

### Firestore এ owner document তৈরি করুন:
1. Firebase Console → **Firestore Database**
2. **"+ Start collection"** click করুন
3. Collection ID: `users` → **Next**
4. Document ID: (আপনার UID paste করুন)
5. নিচের fields add করুন:

| Field | Type | Value |
|-------|------|-------|
| email | String | আপনার email |
| name | String | আপনার নাম |
| role | String | **owner** |
| createdAt | Timestamp | (এখনকার তারিখ) |

6. **Save** করুন

---

## 💻 STEP 6 — Project Setup করুন

### 6a. Project folder এ যান
Terminal/Command Prompt খুলুন, project folder এ যান:
```bash
cd C:\Projects\razzaq_v2
```

### 6b. FlutterFire CLI install করুন
```bash
dart pub global activate flutterfire_cli
```

### 6c. Firebase configure করুন (সবচেয়ে সহজ উপায়)
```bash
flutterfire configure
```
- Google account দিয়ে login করুন
- `razzaq-enterprise` project select করুন
- **Android** platform select করুন
- এটি automatically `lib/firebase_options.dart` তৈরি করবে ✅

> **যদি flutterfire কাজ না করে:**
> Firebase Console → Project Settings → Your Apps → Android app
> থেকে values copy করুন এবং `lib/firebase_options.dart` এ paste করুন

### 6d. Packages install করুন
```bash
flutter pub get
```

---

## ▶️ STEP 7 — App Run করুন

### Android Emulator এ:
1. Android Studio → Device Manager → Create Virtual Device
2. Pixel 7, API 35 select করুন → Finish
3. Emulator start করুন, তারপর:
```bash
flutter run
```

### Real Android Phone এ:
1. Phone এ: Settings → Developer Options → USB Debugging ON করুন
2. USB দিয়ে computer এ connect করুন
3. Run করুন:
```bash
flutter devices   # phone দেখাবে
flutter run       # app চালু হবে
```

### APK Build করুন (install করার জন্য):
```bash
flutter build apk --release
```
APK পাওয়া যাবে: `build/app/outputs/flutter-apk/app-release.apk`

---

## 📂 Project Structure

```
razzaq_v2/
├── lib/
│   ├── main.dart                    ← Entry point + auth routing
│   ├── firebase_options.dart        ← Firebase config (auto-generated)
│   ├── theme/app_theme.dart         ← Colors, fonts, styles
│   ├── models/models.dart           ← Data models
│   ├── services/
│   │   ├── auth_service.dart        ← Login, logout, create manager
│   │   └── db_service.dart          ← All Firestore operations
│   ├── providers/app_provider.dart  ← State management
│   ├── widgets/widgets.dart         ← Reusable UI components
│   └── screens/
│       ├── auth/login_screen.dart
│       ├── shell.dart               ← Navigation drawer
│       ├── dashboard/               ← Owner only
│       ├── sell/
│       ├── purchase/
│       ├── stock/
│       ├── products/
│       ├── logs/                    ← Owner only
│       └── users/                   ← Owner only
├── android/
│   ├── app/
│   │   ├── build.gradle             ← compileSdk 35, minSdk 23
│   │   └── src/main/
│   │       ├── AndroidManifest.xml
│   │       └── kotlin/com/razzaq/enterprise/MainActivity.kt
│   ├── build.gradle                 ← Kotlin 2.0.21, AGP 8.7.3
│   ├── settings.gradle
│   └── gradle/wrapper/gradle-wrapper.properties  ← Gradle 8.10.2
├── firestore.rules
└── pubspec.yaml                     ← June 2026 latest packages
```

---

## 👥 Role Permissions

| Feature | Owner 👑 | Manager 🧑‍💼 |
|---------|:--------:|:-----------:|
| Dashboard (P&L) | ✅ | ❌ |
| Add Sale | ✅ | ✅ |
| Add Purchase | ✅ | ✅ |
| View Stock | ✅ | ✅ |
| Collect Due | ✅ Direct | ✅ → Owner approval |
| Delete/Edit records | ✅ Direct | ✅ → Yellow "Pending" |
| Approve changes | ✅ | ❌ |
| Activity Logs | ✅ | ❌ |
| Manage Managers | ✅ | ❌ |
| Add Products | ✅ | ✅ |
| Delete Products | ✅ | ❌ |

---

## ❌ Common Problems & Solutions

### "google-services.json not found"
→ File টি `android/app/` folder এ রাখুন

### "firebase_options.dart error" / placeholder values
→ `flutterfire configure` run করুন অথবা manually values দিন

### "Kotlin version error"
→ `android/settings.gradle` এ `kotlin-android` version check করুন (2.0.21)

### "compileSdk error"
→ Android Studio → SDK Manager → API 35 install করুন

### "Permission denied" Firestore এ
→ `firestore.rules` Firebase Console এ publish করুন

### App crash on start
```bash
flutter clean
flutter pub get
flutter run
```

### "NDK not found"
→ Android Studio → SDK Manager → SDK Tools → NDK (Side by side) → 27.0.12077973 install করুন

### Manager login হচ্ছে না
→ Firebase Auth এ user আছে কিনা check করুন
→ Firestore `users` collection এ `role: manager` document আছে কিনা check করুন

---

## 📦 Package Versions (June 2026)

```yaml
firebase_core:    ^4.9.0
firebase_auth:    ^6.5.3
cloud_firestore:  ^6.6.0
provider:         ^6.1.2
google_fonts:     ^6.2.1
fl_chart:         ^0.69.0
flutter_animate:  ^4.5.0
intl:             ^0.19.0
```

**Android:**
- compileSdk: 35
- minSdk: 23
- targetSdk: 35
- Kotlin: 2.0.21
- AGP (Android Gradle Plugin): 8.7.3
- Gradle: 8.10.2
- Firebase BOM: 34.0.0
- Google Services Plugin: 4.4.2

---

*© 2026 Messars Razzaq Enterprise & Poultry Feed*
