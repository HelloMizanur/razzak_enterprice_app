import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/app_provider.dart';
import 'theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // ট্রাই-ক্যাচ ব্লক দিয়ে ডুপ্লিকেট অ্যাপ এরর পুরোপুরি বাইপাস করা হলো
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    // যদি অলরেডি ব্যাকএন্ডে ফায়ারবেস চালু থাকে, তবে এরর ইগনোর করে অ্যাপ সামনে বাড়বে
    debugPrint("Firebase logic handled: $e");
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: const RazzaqApp(),
    ),
  );
}

class RazzaqApp extends StatelessWidget {
  const RazzaqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Razzaq Enterprise',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();

    return StreamBuilder(
      stream: prov.authStream,
      builder: (ctx, snap) {
        // Waiting for Firebase to determine auth state
        if (snap.connectionState == ConnectionState.waiting) {
          return const _Splash();
        }

        // Not logged in
        if (!snap.hasData || snap.data == null) {
          return const LoginScreen();
        }

        // Firebase says logged in — load Firestore user profile
        return FutureBuilder(
          future: prov.loadUser(),
          builder: (ctx2, fs) {
            if (fs.connectionState == ConnectionState.waiting) return const _Splash();
            if (prov.user == null) {
              // Firebase Auth exists but no Firestore user doc
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        const Text('Account not found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        const Text('Contact the owner to setup your account.',
                            textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () => prov.signOut(),
                          child: const Text('Sign Out'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return const AppShell();
          },
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primary,
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.storefront_rounded, size: 72, color: Colors.white),
            SizedBox(height: 20),
            CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}