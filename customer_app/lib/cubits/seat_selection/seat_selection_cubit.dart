import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../config/seat_config.dart';
import '../../models/held_seats.dart';
import '../../models/show.dart';
import '../../models/time_slot.dart';
import './seat_selection_state.dart';

class SeatUnavailableException implements Exception {
  final String message;
  SeatUnavailableException(this.message);
}

class SeatSelectionCubit extends Cubit<SeatSelectionState> {
  final String showId;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _slotsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _holdsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
    _bookingsSubscription;
  Timer? _expiryTimer;

  SeatSelectionCubit({
    required this.showId,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        super(SeatSelectionState(
        isLoading: true,
        userId: (auth ?? FirebaseAuth.instance).currentUser?.uid,
      )) {
    loadShow();
    _listenToTimeSlots();
    _listenToBookings();
    _startExpiryTimer();
  }

  DocumentReference<Map<String, dynamic>> _slotRef(String slotId) => _firestore
      .collection('shows')
      .doc(showId)
      .collection('timeSlots')
      .doc(slotId);
  
  CollectionReference<Map<String, dynamic>> _heldSeatsRef(String slotId) {
    return _slotRef(slotId).collection('heldSeats');
  }

  // ---------- SeatHold <-> Firestore helpers ----------

  // List<SeatHold> _readHolds(Map<String, dynamic>? data) =>
  //     (data?['heldSeats'] as List? ?? [])
  //         .map((e) => SeatHold.fromMap(Map<String, dynamic>.from(e)))
  //         .toList();

  // List<Map<String, dynamic>> _writeHolds(List<SeatHold> holds) =>
  //     holds.map((h) => h.toMap()).toList();

  Future<void> loadShow() async {
    emit(state.copyWith(isLoading: true, clearMessages: true));
    try {
      final doc = await _firestore.collection('shows').doc(showId).get();
      if (!doc.exists) {
        emit(state.copyWith(isLoading: false, errorMessage: 'Show not found.'));
        return;
      }
      final show = ShowModel.fromDoc(doc);
      emit(state.copyWith(
        isLoading: false,
        show: show,
        imageBytes:
        show.imageBase64.isEmpty ? null : base64Decode(show.imageBase64),
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  void _listenToTimeSlots() {
    _slotsSubscription?.cancel();
    _slotsSubscription = _firestore
        .collection('shows')
        .doc(showId)
        .collection('timeSlots')
        .snapshots()
        .listen(
          (snapshot) {
        final slots = snapshot.docs.map(TimeSlotModel.fromDoc).toList()
          ..sort((a, b) => a.id.compareTo(b.id));
        emit(state.copyWith(slots: slots, slotsLoaded: true));
      },
      onError: (error) {
        emit(state.copyWith(slotsLoaded: true, errorMessage: error.toString()));
      },
    );
  }

  void _listenToBookings() {
    _bookingsSubscription?.cancel();
    _bookingsSubscription = _firestore
        .collection('bookings')
        .where('showId', isEqualTo: showId)
        .snapshots()
        .listen(
          (snapshot) {
        final bySlot = <String, Set<int>>{};
        for (final doc in snapshot.docs) {
          final data = doc.data();
          final slotId = data['slotId'] as String?;
          if (slotId == null) continue;
          final seats = List<int>.from(data['seatNumbers'] ?? []);
          bySlot.putIfAbsent(slotId, () => <int>{}).addAll(seats);
        }
        emit(state.copyWith(bookedBySlot: bySlot));
      },
      onError: (error) {
        emit(state.copyWith(errorMessage: error.toString()));
      },
    );
  }

  void _listenToHolds(String slotId) {
    _holdsSubscription?.cancel();

    _holdsSubscription = _heldSeatsRef(slotId).snapshots().listen(
      (snapshot) {
        final holds = snapshot.docs.map((doc) {
          final data = doc.data();

          return SeatHold(
            int.parse(doc.id),
            data['heldBy'],
            (data['holdExpiresAt'] as Timestamp).toDate(),
          );
        }).toList();

        emit(state.copyWith(heldSeats: holds));
      },
      onError: (error) {
        emit(state.copyWith(errorMessage: error.toString()));
      },
    );
  }

  Future<void> _deleteExpiredHolds(String slotId) async { 
    try {
      final holdsSnapshot = await _heldSeatsRef(slotId).get();
      final now = DateTime.now();

      for (final holdDoc in holdsSnapshot.docs) {
        final data = holdDoc.data();
        final expiry = (data['holdExpiresAt'] as Timestamp).toDate();

        if (!expiry.isAfter(now)) {
          await holdDoc.reference.delete();
        }
      }
    } catch (e) {}
  }

  void _startExpiryTimer() {
    _expiryTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!isClosed) {
        emit(state.copyWith(tick: state.tick + 1));

        final slotId = state.selectedSlotId;
        if (slotId != null) {
          _deleteExpiredHolds(slotId);
        }
      }
    });
  }


  Future<void> selectSlot(String slotId) async {
    final previous = state.selectedSlotId;
    if (previous == slotId) return;
    if (previous != null) await _releaseMyHolds(previous);
    emit(state.copyWith(selectedSlotId: slotId, heldSeats: const [], clearMessages: true));
    _listenToHolds(slotId);
  }

  Future<void> toggleSeat(int seat) async {
    final slotId = state.selectedSlotId;
    final uid = _auth.currentUser?.uid;
    if (slotId == null || uid == null) return;

    emit(state.copyWith(clearMessages: true));

    try {
      await _firestore.runTransaction((tx) async {
        final ref = _slotRef(slotId);
        final snap = await tx.get(ref);
        final data = snap.data();
        final now = DateTime.now();
        final booked = List<int>.from(data?['bookedSeats'] ?? []);

        final holdRef = _heldSeatsRef(slotId).doc(seat.toString());
        final holdSnap = await tx.get(holdRef);

        if (booked.contains(seat)) {
          throw SeatUnavailableException('Seat $seat is already booked.');
        }
        if (holdSnap.exists) {
          final holdData = holdSnap.data()!;
          final expiry = (holdData['holdExpiresAt'] as Timestamp).toDate();

          if (expiry.isAfter(now)) {
            if (holdData['heldBy'] != uid) {
              throw SeatUnavailableException(
                'Seat $seat is being held by another customer.',
              );
            }

            tx.delete(holdRef);
            return;
          }
        }

        tx.set(holdRef, {
          'heldBy': uid,
          'holdExpiresAt': Timestamp.fromDate(
            now.add(SeatConfig.holdDuration),
          ),
        });
      });
    } on SeatUnavailableException catch (e) {
      emit(state.copyWith(errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  // Future<void> confirmBooking() async {
  //   final slotId = state.selectedSlotId;
  //   final uid = state.userId;
  //   final seats = state.mySeats.toList()..sort();
  //   if (slotId == null || uid == null || seats.isEmpty) return;

  //   emit(state.copyWith(isSubmitting: true, clearMessages: true));
  //   try {
  //     await _firestore.runTransaction((tx) async {
  //       final ref = _slotRef(slotId);
  //       final snap = await tx.get(ref);
  //       final data = snap.data();
  //       final now = DateTime.now();
  //       final booked = List<int>.from(data?['bookedSeats'] ?? []);
  //       final holds = _readHolds(data);

  //       final myActive = holds
  //           .where((h) => h.heldBy == uid && h.isActive(now))
  //           .map((h) => h.seatNumber)
  //           .toSet();

  //       for (final s in seats) {
  //         if (!myActive.contains(s) || booked.contains(s)) {
  //           throw SeatUnavailableException(
  //               'Your hold on seat $s expired. Please select again.');
  //         }
  //       }
  //       tx.update(ref, {
  //         'bookedSeats': [...booked, ...seats],
  //         'heldSeats': _writeHolds(
  //             holds.where((h) => !seats.contains(h.seatNumber)).toList()),
  //       });
  //       tx.set(_firestore.collection('bookings').doc(), {
  //         'userId': uid,
  //         'showId': showId,
  //         'slotId': slotId,
  //         'seatNumbers': seats,
  //         'bookingDate': FieldValue.serverTimestamp(),
  //       });
  //     });
  //     emit(state.copyWith(
  //         isSubmitting: false, successMessage: 'Booking confirmed!'));
  //   } on SeatUnavailableException catch (e) {
  //     emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
  //   } catch (e) {
  //     emit(state.copyWith(isSubmitting: false, errorMessage: e.toString()));
  //   }
  // }

  Future<void> _releaseMyHolds(String slotId) async {
    final uid = state.userId;
    if (uid == null) return;
    try {
      final holdsSnapshot = await _heldSeatsRef(slotId).get();

      for (final holdDoc in holdsSnapshot.docs) {
        if (holdDoc.data()['heldBy'] == uid) {
          await holdDoc.reference.delete();
        }
      }
    } catch (_) {
    }
  }

  @override
  Future<void> close() {
    final slotId = state.selectedSlotId;
    if (slotId != null) _releaseMyHolds(slotId);
    _slotsSubscription?.cancel();
    _expiryTimer?.cancel();
    _holdsSubscription?.cancel();
    return super.close();
  }
}
