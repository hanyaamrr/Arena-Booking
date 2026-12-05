// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';

// import '../../models/booking.dart';
// import 'booking_state.dart';

// class BookingCubit extends Cubit<BookingState> {
//   BookingCubit() : super(BookingState.initial());
//   final FirebaseFirestore _firestore=FirebaseFirestore.instance;

//   void startBooking() {
//     emit(state.copyWith(isSubmitting: true));
//   }

//   void bookingSuccessful() {
//     emit(state.copyWith(
//       isSubmitting: false,
//       isBookingSuccessful: true,
//     ));
//   }

//   void bookingFailed(String error) {
//     emit(state.copyWith(
//       isSubmitting: false,
//       errorMessage: error,
//     ));
//   }

//   Future<void> confirmBooking({
//     required String userId,
//     required String showId,
//     required String slotId,
//     required List<int> seatNumbers,
//   }) async {
//     emit(state.copyWith(
//       isSubmitting: true,
//       isBookingSuccessful: false,
//     ));

//     try {
//       if (seatNumbers.isEmpty) {
//         throw Exception('Please select at least one seat.');
//       }

//       final slotRef = _firestore
//           .collection('shows')
//           .doc(showId)
//           .collection('timeSlots')
//           .doc(slotId);

//       final bookingRef = _firestore.collection('bookings').doc();

//       final slotSnapshot = await slotRef.get();

//       // Check whether the time slot exists
//       if (!slotSnapshot.exists) {
//         throw Exception('This time slot does not exist.');
//       }

//       // Get the time slot data
//       final data = slotSnapshot.data();

//       // Get the already booked seats
//       final bookedSeats = List<int>.from(
//         data?['bookedSeats'] ?? [],
//       );

//       // Check whether any selected seat is already booked
//       final alreadyBooked = seatNumbers.any(
//         (seat) => bookedSeats.contains(seat),
//       );

//       if (alreadyBooked) {
//         throw Exception('One or more selected seats are already booked.');
//       }

//       // Update the booked seats
//       final updatedBookedSeats = [
//         ...bookedSeats,
//         ...seatNumbers,
//       ];

//       await slotRef.update({
//         'bookedSeats': updatedBookedSeats,
//       });

//       // Create a new booking document
//       final bookingRef = _firestore.collection('bookings').doc();

//       final booking = Booking(
//         id: bookingRef.id,
//         userId: userId,
//         showId: showId,
//         slotId: slotId,
//         seatNumbers: seatNumbers,
//         bookingDate: DateTime.now(),
//       );

//       // Save the booking
//       await bookingRef.set({
//         'id': booking.id,
//         'userId': booking.userId,
//         'showId': booking.showId,
//         'slotId': booking.slotId,
//         'seatNumbers': booking.seatNumbers,
//         'bookingDate': Timestamp.fromDate(booking.bookingDate),
//       });

//       // Booking successful
//       emit(state.copyWith(
//         isSubmitting: false,
//         isBookingSuccessful: true,
//       ));

//     } catch (error) {
//       // Booking failed
//       emit(state.copyWith(
//         isSubmitting: false,
//         errorMessage: error.toString(),
//       ));
//     }
//   }
// }