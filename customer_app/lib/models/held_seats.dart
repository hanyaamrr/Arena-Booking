import 'package:cloud_firestore/cloud_firestore.dart';

class SeatHold {
  final int seatNumber;
  final String heldBy;
  final DateTime holdExpiresAt;

  SeatHold(this.seatNumber, this.heldBy, this.holdExpiresAt);

  factory SeatHold.fromMap(Map<String, dynamic> m) => SeatHold(
        m['seatNumber'] as int,
        m['heldBy'] as String,
        (m['holdExpiresAt'] as Timestamp).toDate(),
      );

  Map<String, dynamic> toMap() => {
        'seatNumber': seatNumber,
        'heldBy': heldBy,
        'holdExpiresAt': Timestamp.fromDate(holdExpiresAt),
      };

  bool isActive(DateTime now) => holdExpiresAt.isAfter(now);
}