class SeatConfig {
  static const int totalSeats = 47;

  // Layout: 4 rows of (4 seats | aisle | 5 seats) + one back row.
  static const int topRows = 4;
  static const int leftBlockSeats = 4;
  static const int rightBlockSeats = 5;
  static const int seatsPerTopRow = leftBlockSeats + rightBlockSeats; // 9

  /// 47 - (4 * 9) = 11 seats in the back row.
  static const int backRowSeats = totalSeats - topRows * seatsPerTopRow;

  /// How long a selected seat stays reserved for a customer.
  static const Duration holdDuration = Duration(minutes: 5);
}
