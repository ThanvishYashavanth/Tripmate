import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:tripmate/features/admin/admin_dashboard_screen.dart';
import 'package:tripmate/services/auth_service.dart';
import 'package:tripmate/services/notification_service.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_screen.dart';
import 'features/vendor/vendor_dashboard_screen.dart';
import 'firebase_options.dart';
import 'models/user_model.dart';

class TripMateApp extends StatelessWidget {
  const TripMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TripMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      onGenerateRoute: AppRouter.generateRoute,
      home: const AppStartupScreen(),
    );
  }
}

class AppStartupScreen extends StatefulWidget {
  const AppStartupScreen({super.key});

  @override
  State<AppStartupScreen> createState() => _AppStartupScreenState();
}

class _AppStartupScreenState extends State<AppStartupScreen> {
  late Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = _initializeApp();
  }

  Future<void> _initializeApp() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }

    // Notification failures must never prevent the main app from opening.
    unawaited(
      NotificationService.instance.initialize().catchError((Object error) {
        debugPrint('Notification initialization failed: $error');
      }),
    );
  }

  void _retryInitialization() {
    setState(() {
      _initialization = _initializeApp();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const TripMateSplashScreen();
        }

        if (snapshot.hasError) {
          return StartupErrorScreen(onRetry: _retryInitialization);
        }

        return const AuthGate();
      },
    );
  }
}

// Chooses the appropriate screen based on authentication.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const TripMateSplashScreen();
        }

        if (snapshot.hasError) {
          return const AuthenticationErrorScreen();
        }

        final user = snapshot.data;

        if (user == null) {
          return const LoginScreen();
        }

        return UserProfileLoader(
          key: ValueKey<String>(user.uid),
          authService: authService,
        );
      },
    );
  }
}

// Loads the user profile and checks for a vendor application.
class UserProfileLoader extends StatefulWidget {
  const UserProfileLoader({required this.authService, super.key});

  final AuthService authService;

  @override
  State<UserProfileLoader> createState() => _UserProfileLoaderState();
}

class _UserProfileLoaderState extends State<UserProfileLoader> {
  late Future<UserModel?> _profileFuture;
  late Future<bool> _vendorApplicationFuture;

  bool _deviceRegistrationStarted = false;

  @override
  void initState() {
    super.initState();

    _profileFuture = widget.authService.getCurrentUserProfile();
    _vendorApplicationFuture = _checkVendorApplication();

    // Register the authenticated user's device without blocking navigation.
    _registerDevice();
  }

  void _registerDevice() {
    if (_deviceRegistrationStarted) return;

    final user = widget.authService.currentUser;

    if (user == null) return;

    _deviceRegistrationStarted = true;

    unawaited(
      NotificationService.instance
          .registerDeviceForUser(userId: user.uid)
          .then((registered) {
            if (registered) {
              debugPrint(
                'TripMate device registered successfully for ${user.uid}.',
              );
            } else {
              debugPrint('TripMate device registration was not completed.');
            }
          })
          .catchError((Object error) {
            debugPrint('TripMate device registration error: $error');
          }),
    );
  }

  Future<bool> _checkVendorApplication() async {
    final user = widget.authService.currentUser;

    if (user == null) {
      return false;
    }

    final application = await FirebaseFirestore.instance
        .collection('vendorApplications')
        .doc(user.uid)
        .get();

    return application.exists;
  }

  void _retryProfileLoad() {
    setState(() {
      _profileFuture = widget.authService.getCurrentUserProfile();
      _vendorApplicationFuture = _checkVendorApplication();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const TripMateSplashScreen();
        }

        if (snapshot.hasError) {
          return ProfileLoadErrorScreen(
            message:
                'Could not load your TripMate profile. '
                'Check your internet connection and try again.',
            onRetry: _retryProfileLoad,
          );
        }

        final profile = snapshot.data;

        if (profile == null) {
          return ProfileLoadErrorScreen(
            message:
                'Your account profile was not found. '
                'Please sign out and try again, or contact support.',
            onRetry: _retryProfileLoad,
          );
        }

        // Only a user whose loaded Firestore profile has the admin role
        // is routed to the admin dashboard.
        if (profile.role == UserRole.admin) {
          return const AdminDashboardScreen();
        }

        // The vendor role must be assigned by a trusted approval process.
        if (profile.role == UserRole.vendor) {
          return const VendorDashboardScreen();
        }

        // Customers with submitted applications see the pending notice.
        return FutureBuilder<bool>(
          future: _vendorApplicationFuture,
          builder: (context, applicationSnapshot) {
            if (applicationSnapshot.connectionState != ConnectionState.done) {
              return const TripMateSplashScreen();
            }

            if (applicationSnapshot.hasError) {
              return ProfileLoadErrorScreen(
                message:
                    'Could not check your vendor application. '
                    'Check your connection and try again.',
                onRetry: _retryProfileLoad,
              );
            }

            if (applicationSnapshot.data == true) {
              return const VendorDashboardScreen(isPendingReview: true);
            }

            return const HomeScreen();
          },
        );
      },
    );
  }
}

// Displays authentication-related errors.
class AuthenticationErrorScreen extends StatelessWidget {
  const AuthenticationErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StartupErrorScreen(
      onRetry: () {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const AppStartupScreen()),
        );
      },
    );
  }
}

// Displays profile or vendor-application loading errors.
class ProfileLoadErrorScreen extends StatelessWidget {
  const ProfileLoadErrorScreen({
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.account_circle_outlined,
                size: 58,
                color: AppColors.error,
              ),
              const SizedBox(height: 20),
              const Text(
                'Unable to load your profile',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onRetry,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// TripMate startup screen.
class TripMateSplashScreen extends StatelessWidget {
  const TripMateSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Icon(
                    Icons.travel_explore_rounded,
                    color: AppColors.primary,
                    size: 62,
                  ),
                ),
                const SizedBox(height: 26),
                const Text(
                  'TripMate',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Your journey, beautifully planned',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Colors.white70),
                ),
                const SizedBox(height: 42),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Preparing your next adventure...',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Displays Firebase initialization errors.
class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 58,
                color: AppColors.error,
              ),
              const SizedBox(height: 20),
              const Text(
                'Unable to initialize TripMate',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Check your Firebase configuration and try again.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onRetry,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
