import 'package:flutter/material.dart';
import '../../config/seat_config.dart';

/// Seat layout driven by SeatConfig (47 seats).
class SeatMap extends StatelessWidget {
  final Set<int> bookedSeats;
  final Set<int> heldByOthers;
  final Set<int> mySeats;
  final void Function(int seat) onSeatTap;

  const SeatMap({
    super.key,
    required this.bookedSeats,
    required this.heldByOthers,
    required this.mySeats,
    required this.onSeatTap,
  });

  Widget _seat(int n) {
    final booked = bookedSeats.contains(n);
    final held = heldByOthers.contains(n);
    final mine = mySeats.contains(n);
    final blocked = booked || held;

    final color = booked
        ? Colors.grey.shade400
        : held
        ? Colors.orange.shade200
        : mine
        ? const Color(0xFF1DB98A)
        : Colors.white;

    return GestureDetector(
      onTap: blocked ? null : () => onSeatTap(n),
      child: Container(
        width: 30,
        height: 30,
        margin: const EdgeInsets.all(3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.grey.shade500),
        ),
        child: Text('$n',
            style: TextStyle(
                fontSize: 10, color: mine ? Colors.white : Colors.black87)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (int r = 0; r < SeatConfig.topRows; r++) {
      final start = r * SeatConfig.seatsPerTopRow;
      rows.add(Row(mainAxisSize: MainAxisSize.min, children: [
        for (int i = 1; i <= SeatConfig.leftBlockSeats; i++) _seat(start + i),
        const SizedBox(width: 30), // aisle
        for (int i = SeatConfig.leftBlockSeats + 1;
        i <= SeatConfig.seatsPerTopRow;
        i++)
          _seat(start + i),
      ]));
    }
    final backStart = SeatConfig.topRows * SeatConfig.seatsPerTopRow;
    rows.add(Row(mainAxisSize: MainAxisSize.min, children: [
      for (int n = backStart + 1; n <= SeatConfig.totalSeats; n++) _seat(n)
    ]));

    return Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
            border: Border.all(color: Colors.white), borderRadius: BorderRadius.circular(20)),
        child: Text('${SeatConfig.totalSeats} Seats', style: TextStyle(color: Colors.white),),
      ),
      FittedBox(child: Column(children: rows)),
    ]);
  }
}
