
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
  })async {
    emit(state.copyWith(resetErrorMessage: true,));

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
    emit(state.copyWith(resetErrorMessage: true,));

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
    emit(state.copyWith(resetErrorMessage: true,));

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
      resetErrorMessage: true,
    ));

    final showRef = _firestore.collection('shows').doc(showId);
    final slotRef = showRef.collection('timeSlots').doc(slotId);

    final heldSeatsRef = slotRef.collection('heldSeats');
    final bookingRef = _firestore.collection('bookings').doc();
    final notificationRef = 
      _firestore.collection('notifications').doc();

    try {
      final slotSnapshot = await slotRef.get();

      if (!slotSnapshot.exists) {
        throw Exception('Time slot not found.');
      }

      final data = slotSnapshot.data()!;

      final bookedSeats = List<int>.from(
        data['bookedSeats'] ?? [],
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
        final holdSnapshot = await holdRef.get();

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

      final showSnapshot = await showRef.get();

      if (!showSnapshot.exists) {
        throw Exception('Show not found,');
      }

      final showTitle = 
        showSnapshot.data()?['title'] as String? ?? 'Unknown Show';
      
      final allSlotsSnapshot = 
        await showRef.collection('timeSlots').get();

      int totalBookedSeats = 0;

      for (final slot in allSlotsSnapshot.docs) {
        final seats = List<int>.from(
          slot.data()['bookedSeats'] ?? [],
        );

        totalBookedSeats += seats.length;
      }

      totalBookedSeats += seatNumbers.length;

      bookedSeats.addAll(seatNumbers);

      final booking = Booking(
        id: bookingRef.id,
        userId: userId,
        showId: showId,
        slotId: slotId,
        seatNumbers: seatNumbers,
        bookingDate: now,
      );

      final batch = _firestore.batch();

      batch.set(bookingRef, {
        'userId': booking.userId,
        'showId': booking.showId,
        'slotId': booking.slotId,
        'seatNumbers': booking.seatNumbers,
        'bookingDate': Timestamp.fromDate(booking.bookingDate),
      });

      batch.update(slotRef, {
        'bookedSeats': bookedSeats,
      });

      for (final seat in seatNumbers) {
        batch.delete(heldSeatsRef.doc(seat.toString()));
      }

      batch.set(notificationRef, {
        'showId': showId,
        'showTitle': showTitle,
        'totalBookedSeats': totalBookedSeats,
        'message':
          '$totalBookedSeats seats booked for $showTitle',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        'bookingId': bookingRef.id,
      });

      await batch.commit();

      emit(state.copyWith(
        isSubmitting: false,
        isBookingSuccessful: true,
        resetErrorMessage: true,
      ));

    } catch (error) {
      emit(state.copyWith(
        isSubmitting: false,
        isBookingSuccessful: false,
        errorMessage: error.toString(),
      ));
    }
  }

  void resetBooking() {
    emit(BookingState.initial());
  }
  
}
