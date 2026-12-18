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

  final Map<String, Map<String, dynamic>> _bookingCache = {};
  final Map<String, TimeSlotModel> _timeSlotsCache = {};
  final Map<String, SeatHold> _holdsCache = {};

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _slotsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _holdsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _bookingsSubscription;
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

  List<TimeSlotModel> get cachedTimeSlots{
    return _timeSlotsCache.values.toList();
  }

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
        for (final change in snapshot.docChanges) {
          final slotId = change.doc.id;

          if (change.type == DocumentChangeType.removed) {
            _timeSlotsCache.remove(slotId);
          } else {
            _timeSlotsCache[slotId] =
                TimeSlotModel.fromDoc(change.doc);
          }
        }
        final slots = _timeSlotsCache.values.toList()..sort((a, b) => a.id.compareTo(b.id));
        emit(state.copyWith(slots: slots, slotsLoaded: true));
      },
      onError: (error) {
        emit(state.copyWith(slotsLoaded: true,errorMessage: error.toString()));
      },
    );
  }

  void _listenToBookings() {
    _bookingsSubscription = _firestore
        .collection('bookings')
        .where('showId', isEqualTo: showId)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        final bookingId = change.doc.id;

        if (change.type == DocumentChangeType.removed) {
          _bookingCache.remove(bookingId);
        } else {
          _bookingCache[bookingId] = change.doc.data()!;
        }
      }

      final bySlot = <String, Set<int>>{};

      for (final data in _bookingCache.values) {
        final slotId = data['slotId'] as String?;

        if (slotId == null) continue;

        final seats = List<int>.from(data['seatNumbers'] ?? []);

        bySlot.putIfAbsent(slotId, () => <int>{}).addAll(seats);
      }

      emit(state.copyWith(bookedBySlot: bySlot));
    });
  }

  void _listenToHolds(String slotId) {
    _holdsSubscription?.cancel();
    _holdsCache.clear();

    _holdsSubscription = _heldSeatsRef(slotId).snapshots().listen(
      (snapshot) {
        for (final change in snapshot.docChanges) {
          final seatId = change.doc.id;

          if (change.type == DocumentChangeType.removed) {
            _holdsCache.remove(seatId);
          } else {
            _holdsCache[seatId] = SeatHold.fromDoc(change.doc);
          }
        }

        emit(state.copyWith(heldSeats: _holdsCache.values.toList()));
      },
      onError: (error) {
        emit(state.copyWith(errorMessage: error.toString()));
      },
    );
  }

  Future<void> _deleteExpiredHolds(String slotId) async { 
    try {
      final holdsSnapshot = await _heldSeatsRef(slotId)
      .where('holdExpiresAt',isLessThanOrEqualTo: Timestamp.now())
      .get();

      for (final holdDoc in holdsSnapshot.docs) {
        await holdDoc.reference.delete();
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


  Future<void> _releaseMyHolds(String slotId) async {
    try {
      final uid = state.userId;
      if (uid == null) return;

      final holdsSnapshot = await _heldSeatsRef(slotId)
      .where('heldBy', isEqualTo: uid)
      .get();

      for (final holdDoc in holdsSnapshot.docs) {
        await holdDoc.reference.delete();
      }
    } catch (_) {}
  }

  @override
  Future<void> close() {
    final slotId = state.selectedSlotId;
    if (slotId != null) _releaseMyHolds(slotId);
    _slotsSubscription?.cancel();
    _bookingsSubscription?.cancel();
    _expiryTimer?.cancel();
    _holdsSubscription?.cancel();
    return super.close();
  }
}
