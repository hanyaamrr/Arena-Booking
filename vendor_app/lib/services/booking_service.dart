import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/booking_model.dart';

class BookingService {
    final FirebaseFirestore _firestore;

    BookingService({FirebaseFirestore? firestore}) 
    : _firestore = firestore ?? FirebaseFirestore.instance;

    Stream<List<BookingModel>> getBookingsForSession({
        required String showId,
        required String slotId,
    }) {
      final Map<String, BookingModel> _bookingsCache = {};
      return _firestore
          .collection('bookings')
          .where('showId', isEqualTo: showId)
          .where('slotId', isEqualTo: slotId)
          .orderBy('bookingDate', descending: true)
          .snapshots()
          .map((snapshot) {
        for (final change in snapshot.docChanges) {
          final bookingId = change.doc.id;

          if (change.type == DocumentChangeType.removed) {
            _bookingsCache.remove(bookingId);
          } else {
            _bookingsCache[bookingId] =
                BookingModel.fromFirestore(change.doc);
          }
        }
        return _bookingsCache.values.toList();
          });
  }
}