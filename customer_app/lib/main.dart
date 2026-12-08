import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'cubits/booking/booking_cubit.dart';
import 'models/show.dart';
import 'models/time_slot.dart';
import 'screens/confirmation_screen.dart';
import 'screens/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BookingCubit(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF263037),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFFF4B33),
            brightness: Brightness.dark,
          ),
        ),
        home: const AuthGate(),
      ),
    );
  }
}
