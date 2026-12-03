import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/show_model.dart';
import 'shows_state.dart';

/// Manages vendor shows CRUD and Firebase Storage poster uploads.
class ShowsCubit extends Cubit<ShowsState> {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _showsSubscription;

  ShowsCubit({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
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
        final shows = snapshot.docs.map(ShowModel.fromFirestore).toList();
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

  /// Creates a new show in Firestore and uploads its poster image to Storage.
  Future<bool> addShow({
    required String title,
    required String description,
    required DateTime showDate,
    required XFile imageFile,
    required List<TimeSlotModel> timeSlots,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final docRef = _firestore.collection('shows').doc();
      final uploaded = await _uploadShowImage(docRef.id, imageFile);

      final show = ShowModel(
        id: docRef.id,
        title: title.trim(),
        description: description.trim(),
        imageUrl: uploaded.url,
        imagePath: uploaded.path,
        showDate: showDate,
        totalSeats: ShowModel.defaultTotalSeats,
        timeSlots: timeSlots,
      );

      await docRef.set({
        ...show.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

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

  /// Updates an existing show in Firestore and optionally replaces its image.
  Future<bool> updateShow({
    required ShowModel existingShow,
    required String title,
    required String description,
    required DateTime showDate,
    required List<TimeSlotModel> timeSlots,
    XFile? newImageFile,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      String imageUrl = existingShow.imageUrl;
      String imagePath = existingShow.imagePath;

      if (newImageFile != null) {
        final uploaded = await _uploadShowImage(existingShow.id, newImageFile);
        imageUrl = uploaded.url;
        imagePath = uploaded.path;
      }

      final updated = existingShow.copyWith(
        title: title.trim(),
        description: description.trim(),
        imageUrl: imageUrl,
        imagePath: imagePath,
        showDate: showDate,
        timeSlots: timeSlots,
      );

      await _firestore.collection('shows').doc(existingShow.id).update({
        ...updated.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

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

  /// Deletes a show from Firestore and best-effort removes its Storage image.
  Future<bool> deleteShow(ShowModel show) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      await _firestore.collection('shows').doc(show.id).delete();

      if (show.imagePath.isNotEmpty) {
        try {
          await _storage.ref(show.imagePath).delete();
        } catch (_) {
          // Ignore missing Storage object so Firestore deletion still succeeds.
        }
      }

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

  Future<({String url, String path})> _uploadShowImage(
    String showId,
    XFile imageFile,
  ) async {
    final bytes = await imageFile.readAsBytes();
    final path = 'shows/$showId.jpg';
    final ref = _storage.ref(path);
    await ref.putData(
      bytes,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    final url = await ref.getDownloadURL();
    return (url: url, path: path);
  }

  @override
  Future<void> close() {
    _showsSubscription?.cancel();
    return super.close();
  }
}
