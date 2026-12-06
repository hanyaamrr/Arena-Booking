import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/seat_config.dart';

class TimeSlotModel {
  final String id;
  final String time;
  final int totalSeats;
  final Set<int> bookedSeats;

  TimeSlotModel({
    required this.id,
    required this.time,
    required this.totalSeats,
    required this.bookedSeats,
  });

  factory TimeSlotModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return TimeSlotModel(
      id: doc.id,
      time: d['time'] ?? '',
      totalSeats: d['totalSeats'] ?? SeatConfig.totalSeats,
      bookedSeats: List<int>.from(d['bookedSeats'] ?? []).toSet(),
    );
  }
}