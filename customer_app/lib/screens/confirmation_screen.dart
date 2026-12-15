
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../cubits/booking/booking_cubit.dart';
import '../cubits/booking/booking_state.dart';
import '../models/show.dart';
import '../models/time_slot.dart';

const _backgroundColor = Color(0xFF263037);
const _accentColor = Color(0xFFFF4B33);
const _cardColor = Color(0xFF303D45);
const _textColor = Colors.white;
const _secondaryTextColor = Color(0xFFB8C0C5);

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

class BookingConfirmationScreen extends StatelessWidget {
  final ShowModel show;
  final TimeSlotModel timeSlot;
  final List<int> seatNumbers;
  final String userId;
  final List<TimeSlotModel> cachedSlots;

  const BookingConfirmationScreen({
    super.key,
    required this.show,
    required this.timeSlot,
    required this.seatNumbers,
    required this.userId,
    required this.cachedSlots,
  });

  String _formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  String _friendlyError(String error) {
    final message = error.replaceFirst('Exception: ', '');

    if (message.contains('already booked')) {
      return 'One or more seats are no longer available. Please go back and choose different seats.';
    }

    if (message.contains('hold') ||
        message.contains('do not hold')) {
      return 'Your seat reservation has expired or is no longer available. Please select your seats again.';
    }

    if (message.contains('Time slot not found')) {
      return 'This time slot is no longer available. Please choose another one.';
    }

    return 'Could not complete your booking. Please check your connection and try again.';
  }

  void _goHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final sortedSeats = [...seatNumbers]..sort();

    return BlocConsumer<BookingCubit, BookingState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(_friendlyError(state.errorMessage!)),
                backgroundColor: _accentColor,
              ),
            );
        }
      },
      builder: (context, state) {
        final success = state.isBookingSuccessful;

        return PopScope(
          canPop: !success && !state.isSubmitting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && success) {
              _goHome(context);
            }
          },
          child: Scaffold(
            backgroundColor: _backgroundColor,
            appBar: AppBar(
              backgroundColor: _backgroundColor,
              foregroundColor: _textColor,
              automaticallyImplyLeading: false,
              leading: success
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: state.isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
              scrolledUnderElevation: 0,
              title: Text(
                success ? 'Booking complete' : 'Confirm booking',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            body: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: success
                  ? _buildSuccess(context, sortedSeats)
                  : _buildBookingDetails(
                      context,
                      sortedSeats,
                      state.isSubmitting,
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBookingDetails(
    BuildContext context,
    List<int> sortedSeats,
    bool isSubmitting,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      key: const ValueKey('bookingDetails'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Almost there!',
            style: TextStyle(
              color: _textColor,
              fontSize: 28,
              height: 1.2,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Review your booking before confirming.',
            style: textTheme.bodyMedium?.copyWith(
              color: _secondaryTextColor,
            ),
          ),

          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const SizedBox(height: 16),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    show.title,
                    style: const TextStyle(
                      color: _textColor,
                      fontSize: 23,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                _detailRow(
                  context,
                  'Date',
                  Text(
                    _formatDate(show.showDate),
                    style: _valueStyle(context),
                  ),
                ),

                _divider(),

                _detailRow(
                  context,
                  'Time',
                  Text(
                    timeSlot.time,
                    style: _valueStyle(context),
                  ),
                ),

                _divider(),

                _detailRow(
                  context,
                  'Seats',
                  Text(
                    '${sortedSeats.length}',
                    style: _valueStyle(context),
                  ),
                ),

                _divider(),

                _detailRow(
                  context,
                  'Seat numbers',
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final seat in sortedSeats)
                        _seatChip(context, seat),
                    ],
                  ),
                ),

                const SizedBox(height: 8),
              ],
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  color: _accentColor,
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Seats can't be changed after you confirm.",
                    style: textTheme.bodySmall?.copyWith(
                      color: _secondaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: _filledStyle(),
              onPressed: isSubmitting
                  ? null
                  : () {
                      final uid = FirebaseAuth.instance.currentUser?.uid;
                      if (uid == null)
                        return;

                      context.read<BookingCubit>().confirmBooking(
                        userId: uid,
                        showId: show.id,
                        slotId: timeSlot.id,
                        seatNumbers: sortedSeats,
                        cachedSlots: cachedSlots,
                      );
                    },
              child: isSubmitting
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            color: _textColor,
                            strokeWidth: 2,
                          ),
                        ),
                        SizedBox(width: 10),
                        Text('Confirming...'),
                      ],
                    )
                  : const Text('Confirm booking'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    String label,
    Widget value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: _secondaryTextColor,
                ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: value,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return const Divider(
      height: 1,
      color: Color(0xFF46535B),
    );
  }

  TextStyle? _valueStyle(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: _textColor,
          fontWeight: FontWeight.w500,
        );
  }

  Widget _seatChip(BuildContext context, int seat) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: _backgroundColor,
        border: Border.all(
          color: const Color(0xFF56636B),
          width: 0.7,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$seat',
        style: _valueStyle(context),
      ),
    );
  }

  ButtonStyle _filledStyle() {
    return FilledButton.styleFrom(
      backgroundColor: _accentColor,
      foregroundColor: _textColor,
      minimumSize: const Size(0, 42),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildSuccess(
    BuildContext context,
    List<int> sortedSeats,
  ) {
    return Center(
      key: const ValueKey('bookingSuccess'),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _textColor,
                  width: 1.2,
                ),
              ),
              child: const Icon(
                Icons.check,
                color: _textColor,
                size: 24,
              ),
            ),

            const SizedBox(height: 18),

            const Text(
              'Booking Confirmed!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _textColor,
                fontSize: 26,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Seats ${sortedSeats.join(', ')} for ${show.title} '
              'on ${_formatDate(show.showDate)}.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: _secondaryTextColor,
                    height: 1.5,
                  ),
            ),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: _filledStyle(),
                onPressed: () => _goHome(context),
                child: const Text('Back to home'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
