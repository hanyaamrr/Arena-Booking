import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubits/seat_selection/seat_selection_cubit.dart';
import '../../cubits/seat_selection/seat_selection_state.dart';
import './seat_map.dart';

class SeatsSection extends StatelessWidget {
  const SeatsSection({super.key});

  Widget _legend(Color c, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.grey),
        ),
      ),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 12,color: Colors.white)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SeatSelectionCubit, SeatSelectionState>(
      builder: (context, state) {
        if (state.selectedSlot == null) {
          return const Text('Choose a time slot to see available seats.', style: TextStyle(color:Color(0xFFFFFFFF)),);
        }
        return Column(
          children: [
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: 12,
              children: [
                _legend(Colors.white, 'Available'),
                _legend(const Color(0xFF1DB98A), 'Yours'),
                _legend(Colors.orange.shade200, 'On hold'),
                _legend(Colors.grey.shade400, 'Booked'),
              ],
            ),
            const SizedBox(height: 12),
            SeatMap(
              bookedSeats: state.bookedSeats,
              heldByOthers: state.othersSeats,
              mySeats: state.mySeats,
              onSeatTap: (seat) =>
                  context.read<SeatSelectionCubit>().toggleSeat(seat),
            ),
          ],
        );
      },
    );
  }
}
