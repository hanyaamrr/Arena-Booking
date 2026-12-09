
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:firebase_core/firebase_core.dart';

// import 'firebase_options.dart';

// import 'cubits/booking/booking_cubit.dart';
// import 'models/show.dart';
// import 'models/time_slot.dart';
// import 'screens/confirmation_screen.dart';

// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();

//   await Firebase.initializeApp(
//     options: DefaultFirebaseOptions.currentPlatform,
//   );

//   runApp(const MyApp());
// }

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});
//   @override
//   Widget build(BuildContext context) {
//     return BlocProvider(
//       create: (_) => BookingCubit(),
//       child: MaterialApp(
//         debugShowCheckedModeBanner: false,
//         theme: ThemeData(
//           brightness: Brightness.dark,
//           scaffoldBackgroundColor: const Color(0xFF263037),
//           colorScheme: ColorScheme.fromSeed(
//             seedColor: const Color(0xFFFF4B33),
//             brightness: Brightness.dark,
//           ),
//         ),
//         home: BookingConfirmationScreen(
//           show: ShowModel(
//             id: 'testShow',
//             title: 'Test Show',
//             description: 'Test show description',
//             imageBase64: '',
//             showDate: DateTime(2026, 12, 20),
//           ),
//           timeSlot: TimeSlotModel(
//             id: 'testSlot',
//             time: '7:00 PM',
//             totalSeats: 47,
//             bookedSeats: {},
//           ),
//           seatNumbers: const [4, 5, 6],
//           userId: 'testUser',
//         ),
//       ),
//     );
//   }
// }


import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'screens/details_screen.dart';
import 'cubits/booking/booking_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  if (FirebaseAuth.instance.currentUser == null) {
    await FirebaseAuth.instance.signInAnonymously();
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BookingCubit(),
      child: const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ShowDetailsScreen(
          showId: 'VJTdKYYBW6UtPU3Zs07W',
        ),
      ),
    );
  }
}
