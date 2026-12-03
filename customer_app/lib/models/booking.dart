
class Booking {

  String? id;
  String? userId;
  String? showId;
  String? slotId;
  List<int>? seatNumbers;
  DateTime? bookingDate;

  Booking({
    required this.id,
    required this.userId,
    required this.showId,
    required this.slotId,
    required this.seatNumbers,
    required this.bookingDate,
  });
}
