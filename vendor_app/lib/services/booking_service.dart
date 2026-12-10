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
        return _firestore
            .collection('bookings')
            .where('showId', isEqualTo: showId)
            .where('slotId', isEqualTo: slotId)
            .snapshots()
            .map((snapshot) {
                return snapshot.docs
                .map((doc) => BookingModel.fromFirestore(doc))
                .toList();
            });
    }
}