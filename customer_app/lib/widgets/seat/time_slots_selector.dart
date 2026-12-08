import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubits/seat_selection/seat_selection_cubit.dart';
import '../../cubits/seat_selection/seat_selection_state.dart';

class TimeSlotsSelector extends StatelessWidget {
  const TimeSlotsSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SeatSelectionCubit, SeatSelectionState>(
      builder: (context, state) {
        if (!state.slotsLoaded) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: LinearProgressIndicator(),
          );
        }
        if (state.slots.isEmpty) {
          return const Text('No time slots available for this show.');
        }
        return Wrap(
          spacing: 8,
          children: [
            for (final slot in state.slots)
              ChoiceChip(
                label: Text(slot.time),
                selected: state.selectedSlotId == slot.id,
                onSelected: (_) =>
                    context.read<SeatSelectionCubit>().selectSlot(slot.id),
              ),
          ],
        );
      },
    );
  }
}
