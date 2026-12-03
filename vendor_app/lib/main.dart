import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubits/shows/shows_cubit.dart';
import 'screens/vendor_home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }
  runApp(VendorApp(firebaseReady: firebaseReady));
}

class VendorApp extends StatelessWidget {
  final bool firebaseReady;

  const VendorApp({super.key, this.firebaseReady = true});

  @override
  Widget build(BuildContext context) {
    final materialApp = MaterialApp(
      title: 'Arena Vendor App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: firebaseReady
          ? const VendorHomeScreen()
          : const _FirebaseNotConfiguredScreen(),
    );

    if (!firebaseReady) {
      return materialApp;
    }

    return BlocProvider(
      create: (_) => ShowsCubit(),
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
