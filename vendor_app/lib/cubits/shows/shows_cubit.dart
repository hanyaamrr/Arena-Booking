import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/show_model.dart';
import 'shows_state.dart';

/// Manages vendor shows CRUD and timeSlots subcollections.
class ShowsCubit extends Cubit<ShowsState> {
  final FirebaseFirestore _firestore;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _showsSubscription;
  final Map<String, ShowModel> _showsCache = {};

  ShowsCubit({
    FirebaseFirestore? firestore,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        super(const ShowsState(isLoading: true)) {
    fetchShows();
  }

  /// Subscribes to the Firestore `shows` collection ordered by newest first.
  void fetchShows() {
    _showsSubscription?.cancel();
    emit(state.copyWith(isLoading: true, clearError: true));

    _showsSubscription = _firestore
        .collection('shows')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
      (snapshot) {
        for (final change in snapshot.docChanges) {
          final showId = change.doc.id;

          if (change.type == DocumentChangeType.removed) {
            _showsCache.remove(showId);
          } else {
            _showsCache[showId] = ShowModel.fromFirestore(change.doc);
          }
        }

        final shows = _showsCache.values.toList();
        emit(state.copyWith(
          isLoading: false,
          shows: shows,
          clearError: true,
        ));
      },
      onError: (Object error) {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: error.toString(),
        ));
      },
    );
  }

  /// Fetches the timeSlots subcollection for a specific show (used in Edit mode).
  Future<List<TimeSlotModel>> fetchShowTimeSlots(String showId) async {
    final snap = await _firestore
        .collection('shows')
        .doc(showId)
        .collection('timeSlots')
        .get();
    return snap.docs.map(TimeSlotModel.fromFirestore).toList();
  }

  /// Creates a new show and its timeSlots subcollection atomically in a WriteBatch.
  Future<bool> addShow({
    required String title,
    required String description,
    required DateTime showDate,
    required String imageBase64,
    required List<TimeSlotModel> timeSlots,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final batch = _firestore.batch();
      final docRef = _firestore.collection('shows').doc();

      final show = ShowModel(
        id: docRef.id,
        title: title.trim(),
        description: description.trim(),
        imageBase64: imageBase64,
        showDate: showDate,
      );

      batch.set(docRef, {
        ...show.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final slotsCol = docRef.collection('timeSlots');
      for (final slot in timeSlots.take(ShowModel.maxTimeSlots)) {
        final slotRef =
            slot.id.isNotEmpty ? slotsCol.doc(slot.id) : slotsCol.doc();
        batch.set(slotRef, {
          'time': slot.time.trim(),
          'totalSeats': ShowModel.defaultTotalSeats,
          'bookedSeats': <int>[],
        });
      }

      await batch.commit();
      emit(state.copyWith(isSubmitting: false));
      return true;
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to add show: $e',
      ));
      return false;
    }
  }

  /// Updates show metadata and syncs its timeSlots subcollection in a WriteBatch.
  Future<bool> updateShow({
    required ShowModel existingShow,
    required String title,
    required String description,
    required DateTime showDate,
    required List<TimeSlotModel> timeSlots,
    String? newImageBase64,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final docRef = _firestore.collection('shows').doc(existingShow.id);
      final slotsCol = docRef.collection('timeSlots');
      final existingSlotsSnap = await slotsCol.get();
      final existingById = {
        for (final doc in existingSlotsSnap.docs)
          doc.id: TimeSlotModel.fromFirestore(doc),
      };

      final batch = _firestore.batch();
      final updatedShow = existingShow.copyWith(
        title: title.trim(),
        description: description.trim(),
        imageBase64: newImageBase64 ?? existingShow.imageBase64,
        showDate: showDate,
      );

      batch.update(docRef, {
        ...updatedShow.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final keptIds = <String>{};
      for (final slot in timeSlots.take(ShowModel.maxTimeSlots)) {
        final existingSlot = existingById[slot.id];
        final slotRef =
            slot.id.isNotEmpty ? slotsCol.doc(slot.id) : slotsCol.doc();
        keptIds.add(slotRef.id);

        if (existingSlot != null) {
          batch.update(slotRef, {
            'time': slot.time.trim(),
            'totalSeats': ShowModel.defaultTotalSeats,
            'bookedSeats': existingSlot.bookedSeats,
          });
        } else {
          batch.set(slotRef, {
            'time': slot.time.trim(),
            'totalSeats': ShowModel.defaultTotalSeats,
            'bookedSeats': <int>[],
          });
        }
      }

      for (final doc in existingSlotsSnap.docs) {
        if (!keptIds.contains(doc.id)) {
          batch.delete(doc.reference);
        }
      }

      await batch.commit();
      emit(state.copyWith(isSubmitting: false));
      return true;
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to update show: $e',
      ));
      return false;
    }
  }

  /// Deletes all timeSlots subcollection documents and the parent show in a WriteBatch.
  Future<bool> deleteShow(ShowModel show) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final docRef = _firestore.collection('shows').doc(show.id);
      final slotsSnap = await docRef.collection('timeSlots').get();

      final batch = _firestore.batch();
      for (final slotDoc in slotsSnap.docs) {
        batch.delete(slotDoc.reference);
      }
      batch.delete(docRef);

      await batch.commit();
      emit(state.copyWith(isSubmitting: false));
      return true;
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to delete show: $e',
      ));
      return false;
    }
  }

  @override
  Future<void> close() {
    _showsSubscription?.cancel();
    return super.close();
  }
}
