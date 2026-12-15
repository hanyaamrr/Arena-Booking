import 'package:cloud_firestore/cloud_firestore.dart';

class SeatHold {
  final String id;
  final int seatNumber;
  final String heldBy;
  final DateTime holdExpiresAt;

  SeatHold({
    required this.id,
    required this.seatNumber,
    required this.heldBy,
    required this.holdExpiresAt,
  });

  factory SeatHold.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;

    return SeatHold(
      id: doc.id,
      seatNumber: int.parse(doc.id),
      heldBy: m['heldBy'] as String,
      holdExpiresAt: (m['holdExpiresAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'seatNumber': seatNumber,
        'heldBy': heldBy,
        'holdExpiresAt': Timestamp.fromDate(holdExpiresAt),
      };

  bool isActive(DateTime now) => holdExpiresAt.isAfter(now);
}