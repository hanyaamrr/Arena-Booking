import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubits/seat_selection/seat_selection_cubit.dart';
import '../../cubits/seat_selection/seat_selection_state.dart';
import '../../screens/confirmation_screen.dart';
import '../../cubits/booking/booking_cubit.dart';

class BookingBar extends StatelessWidget {
  const BookingBar({super.key});

  String _timeLeftText(Duration? left) {
    if (left == null || left.isNegative) return 'Hold expired';
    final minutes = (left.inSeconds / 60).ceil();
    return 'Held for $minutes more min';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SeatSelectionCubit, SeatSelectionState>(
      builder: (context, state) {
        final seats = state.mySeats.toList()..sort();
        if (seats.isEmpty) return const SizedBox.shrink();

        final slot = state.selectedSlot;
        final show = state.show;
        final uid = state.userId;
        final canProceed = !state.isSubmitting &&
            show != null &&
            slot != null &&
            uid != null &&
            seats.isNotEmpty;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Seats: ${seats.join(', ')}\n'
                        '${_timeLeftText(state.myHoldTimeLeft)}', style: TextStyle(color: Colors.white),
                  ),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF4B33),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: !canProceed
                      ? null
                      : () {
                          final currentShow = show;
                          final currentSlot = slot;
                          final currentUid = uid;
                          // if (currentShow == null || currentSlot == null || currentUid == null) {
                          //   return;
                          // }
                          final cachedSlots = context.read<SeatSelectionCubit>().cachedTimeSlots;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BlocProvider(
                               create: (_) => BookingCubit(),
                               child: BookingConfirmationScreen(
                                 show: currentShow,
                                 timeSlot: currentSlot,
                                 seatNumbers: seats,
                                 userId: currentUid,
                                  cachedSlots: cachedSlots,
                               ),
                              ),
                            ),
                          );
                      },
                  child: state.isSubmitting
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),

                  )
                      : Text('Book ${seats.length} seat(s)',),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
