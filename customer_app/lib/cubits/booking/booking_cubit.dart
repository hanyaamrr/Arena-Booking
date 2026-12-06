
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/booking.dart';
import 'booking_state.dart';

class BookingCubit extends Cubit<BookingState> {
  BookingCubit() : super(BookingState.initial());

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;


  Future<bool> holdSeat({
    required String userId,
    required String showId,
    required String slotId,
    required int seatNumber,
  }) async {
    final slotRef = _firestore
        .collection('shows')
        .doc(showId)
        .collection('timeSlots')
        .doc(slotId);

    final heldSeatRef = slotRef.collection('heldSeats')
        .doc(seatNumber.toString());

    try {
      return await _firestore.runTransaction((transaction) async {
        final slotSnapshot = await transaction.get(slotRef);

        if (!slotSnapshot.exists) {
          throw Exception('Time slot not found.');
        }

        final data = slotSnapshot.data()!;

        final bookedSeats = List<int>.from(
          data['bookedSeats'],
        );

        if (bookedSeats.contains(seatNumber)) {
          throw Exception('Seat is already booked.');
        }

        final holdSnapshot = await transaction.get(heldSeatRef);
        final now = DateTime.now();

        if (holdSnapshot.exists) {
          final holdData = holdSnapshot.data()!;

          final heldBy = holdData['heldBy'];
          final expiry = (holdData['holdExpiresAt'] as Timestamp).toDate();

          if (expiry.isAfter(now)) {
            if (heldBy != userId) {
              throw Exception('Seat is currently held.');
            }

            return true;
          }
        }

        final expiry = now.add(const Duration(minutes: 5));

        transaction.set(heldSeatRef, {
          'heldBy': userId,
          'holdExpiresAt': Timestamp.fromDate(expiry),
        });

        return true;
      });

    } catch (error) {
      emit(state.copyWith(
        errorMessage: error.toString()
      ));
      return false;
    }
  }


  Future<bool> unholdSeat({
    required String userId,
    required String showId,
    required String slotId,
    required int seatNumber,
  }) async {
    final holdRef = _firestore
        .collection('shows')
        .doc(showId)
        .collection('timeSlots')
        .doc(slotId)
        .collection('heldSeats')
        .doc(seatNumber.toString());

    try {
      final holdSnapshot = await holdRef.get();

      if (!holdSnapshot.exists) {
        return true;
      }

      final holdData = holdSnapshot.data()!;

      if (holdData['heldBy'] != userId) {
        throw Exception('you do not hold this seat.');
      }

      await holdRef.delete();

      return true;

    } catch (error) {
      emit(state.copyWith(
        errorMessage: error.toString(),
      ));
      return false;
    }
  }


  Future<void> unholdAll({
    required String userId,
    required String showId,
    required String slotId,
  }) async {
    final heldSeatsRef = _firestore
        .collection('shows')
        .doc(showId)
        .collection('timeSlots')
        .doc(slotId)
        .collection('heldSeats');

    try {
      final holdsSnapshot = await heldSeatsRef.get();

      for (final holdDoc in holdsSnapshot.docs) {
        if (holdDoc.data()['heldBy'] == userId) {
          await holdDoc.reference.delete();
        }
      }

    } catch (error) {
      emit(state.copyWith(
        errorMessage: error.toString(),
      ));
    }
  }


  Future<void> confirmBooking({
    required String userId,
    required String showId,
    required String slotId,
    required List<int> seatNumbers,
  }) async {
    emit(state.copyWith(
      isSubmitting: true,
      isBookingSuccessful: false,
    ));

    final slotRef = _firestore
        .collection('shows')
        .doc(showId)
        .collection('timeSlots')
        .doc(slotId);

    final heldSeatsRef = slotRef.collection('heldSeats');
    final bookingRef = _firestore.collection('bookings').doc();

    try {
      await _firestore.runTransaction((transaction) async {
        final slotSnapshot = await transaction.get(slotRef);

        if (!slotSnapshot.exists) {
          throw Exception('Time slot not found.');
        }

        final data = slotSnapshot.data()!;

        final bookedSeats = List<int>.from(
          data['bookedSeats'],
        );

        final alreadyBooked = seatNumbers.any(
          (seat) => bookedSeats.contains(seat),
        );

        if (alreadyBooked) {
          throw Exception('One or more selected seats are already booked.');
        }

        final now = DateTime.now();

        for (final seat in seatNumbers) {
          final holdRef = heldSeatsRef.doc(seat.toString());
          final holdSnapshot = await transaction.get(holdRef);

          if (!holdSnapshot.exists) {
            throw Exception('Your hold for seat $seat no longer exists.');
          }

          final holdData = holdSnapshot.data()!;

          if (holdData['heldBy'] != userId) {
            throw Exception('You do not hold seat $seat.');
          }

          final holdExpiry =
              (holdData['holdExpiresAt'] as Timestamp).toDate();

          if (!holdExpiry.isAfter(now)) {
            throw Exception('Your hold for seat $seat has expired.');
          }
        }

        final booking = Booking(
          id: bookingRef.id,
          userId: userId,
          showId: showId,
          slotId: slotId,
          seatNumbers: seatNumbers,
          bookingDate: DateTime.now(),
        );

        bookedSeats.addAll(seatNumbers);

        transaction.set(bookingRef, {
          'userId': booking.userId,
          'showId': booking.showId,
          'slotId': booking.slotId,
          'seatNumbers': booking.seatNumbers,
          'bookingDate': Timestamp.fromDate(booking.bookingDate),
        });

        transaction.update(slotRef, {
          'bookedSeats': bookedSeats,
        });

        for (final seat in seatNumbers) {
          transaction.delete(
            heldSeatsRef.doc(seat.toString()),
          );
        }
      });

      emit(state.copyWith(
        isSubmitting: false,
        isBookingSuccessful: true,
      ));

    } catch (error) {
      emit(state.copyWith(
        isSubmitting: false,
        isBookingSuccessful: false,
        errorMessage: error.toString(),
      ));
    }
  }
}
