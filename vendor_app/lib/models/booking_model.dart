import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
    final String bookingId;
    final String userId;
    final String showId;
    final String slotId;
    final List<int> seatNumbers;
    final DateTime bookingDate;

    BookingModel({
        required this.bookingId,
        required this.userId,
        required this.showId,
        required this.slotId,
        required this.seatNumbers,
        required this.bookingDate,
    });

    factory BookingModel.fromFirestore(
        DocumentSnapshot<Map<String, dynamic>> document,
    ) {
        final data = document.data()!;

        return BookingModel(
            bookingId: document.id,
            userId: data['userId'] as String,
            showId: data['showId'] as String,
            slotId: data['slotId'] as String,
            seatNumbers: List<int>.from(data['seatNumbers'] ?? []),
            bookingDate: (data['bookingDate'] as Timestamp).toDate(),
        );
    }
    Map<String, dynamic> toMap() {
        return {
            'userId': userId,
            'showId': showId,
            'slotId': slotId,
            'seatNumbers': seatNumbers,
            'bookingDate': Timestamp.fromDate(bookingDate),
        };
    }
}