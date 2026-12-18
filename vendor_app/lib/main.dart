import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubits/shows/shows_cubit.dart';
import 'firebase_options.dart';
import 'screens/vendor_home_screen.dart';
import 'screens/vendor_bookings_screen.dart';

import 'cubits/bookings/bookings_cubit.dart';
import 'services/booking_service.dart';

import 'cubits/notifications/notifications_cubit.dart';
import 'services/notification_service.dart';
import 'services/push_notification_service.dart';

import 'app_navigation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }
  if (firebaseReady) {
    await PushNotificationService().initialize();
  }

  runApp(VendorApp(firebaseReady: firebaseReady));
}

class VendorApp extends StatelessWidget {
  final bool firebaseReady;

  const VendorApp({super.key, this.firebaseReady = true});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF4B33);
    const backgroundColor = Color(0xFF263037);
    const surfaceColor = Color(0xFF2E3A42);

    final materialApp = MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Arena Vendor App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: const ColorScheme.dark(
          primary: primaryColor,
          onPrimary: Colors.white,
          secondary: primaryColor,
          onSecondary: Colors.white,
          surface: surfaceColor,
          onSurface: Color(0xFFF3F5F7),
          surfaceContainerHighest: Color(0xFF384650),
          onSurfaceVariant: Color(0xFFB5C0C8),
          outline: Color(0xFF4A5A66),
          error: Color(0xFFFF6B6B),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1F282E),
          foregroundColor: Color(0xFFF3F5F7),
          elevation: 0,
        ),
        cardTheme: const CardThemeData(
          color: surfaceColor,
        ),
      ),
      home: firebaseReady
          ? const _VendorStartupScreen()
          : const _FirebaseNotConfiguredScreen(),
    );

    if (!firebaseReady) {
      return materialApp;
    }

    return MultiBlocProvider(
      providers: [
        BlocProvider<ShowsCubit>(
          create: (_) => ShowsCubit(),
        ),
        BlocProvider<BookingsCubit>(
          create: (_) => BookingsCubit(BookingService()),
        ),
        BlocProvider<NotificationsCubit>(
          create: (_) => NotificationsCubit(NotificationService())
            ..listenToNotifications(),
        ),
      ],
      child: materialApp,
    );
  }
}

class _FirebaseNotConfiguredScreen extends StatelessWidget {
  const _FirebaseNotConfiguredScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vendor Shows')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 48),
              SizedBox(height: 16),
              Text(
                'Firebase is not configured yet.',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                'Run `flutterfire configure` (or add google-services.json / GoogleService-Info.plist) and restart the app.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VendorStartupScreen extends StatefulWidget {
  const _VendorStartupScreen({super.key});

  @override
  State<_VendorStartupScreen> createState() =>
    _VendorStartupScreenState();
}

class _VendorStartupScreenState extends State<_VendorStartupScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final showId = Uri.base.queryParameters['showId'];

      if (!mounted || showId == null || showId.isEmpty) {
        return;
      }

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => VendorBookingsScreen(
            initialShowId: showId,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const VendorHomeScreen();
  }
}