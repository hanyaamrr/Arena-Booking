import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/booking/booking_cubit.dart';
import '../cubits/booking/booking_state.dart';
import '../models/show.dart';
import '../models/time_slot.dart';

const _successColor = Color.fromARGB(255, 253, 255, 253);
const _serifFallback = ['Georgia', 'Times New Roman', 'serif'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

class BookingConfirmationScreen extends StatelessWidget {
  final ShowModel show;
  final TimeSlotModel timeSlot;
  final List<int> seatNumbers;
  final String userId;

  const BookingConfirmationScreen({
    super.key,
    required this.show,
    required this.timeSlot,
    required this.seatNumbers,
    required this.userId,
  });

  String _formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  void _goHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final sortedSeats = [...seatNumbers]..sort();

    return BlocConsumer<BookingCubit, BookingState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(state.errorMessage!)),
          );
      },
      builder: (context, state) {
        final success = state.isBookingSuccessful;

        return PopScope(
          canPop: !success,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _goHome(context);
          },
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !success,
              scrolledUnderElevation: 0,
              centerTitle: false,
              title: Text(
                success ? 'Booking complete' : 'Confirm booking',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),
            body: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: success
                  ? _buildSuccess(context, colors, sortedSeats)
                  : _buildBookingDetails(
                      context,
                      colors,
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
    ColorScheme colors,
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
          Text(
            show.title,
            style: const TextStyle(
              fontFamilyFallback: _serifFallback,
              fontSize: 28,
              height: 1.2,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Review your booking before confirming.',
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 20),

          Divider(height: 1, color: colors.outline),
          _detailRow(
            context,
            'Date',
            Text(_formatDate(show.showDate), style: _valueStyle(context)),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          _detailRow(
            context,
            'Time',
            Text(timeSlot.time, style: _valueStyle(context)),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          _detailRow(
            context,
            'Seats',
            Text('${sortedSeats.length}', style: _valueStyle(context)),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          _detailRow(
            context,
            'Seat numbers',
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final seat in sortedSeats) _seatChip(context, colors, seat),
              ],
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),

          const SizedBox(height: 12),

          Text(
            "Seats can't be changed after you confirm.",
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 24),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: _outlinedStyle(),
                  onPressed:
                      isSubmitting ? null : () => Navigator.of(context).pop(),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: _filledStyle(),
                  onPressed: isSubmitting
                      ? null
                      : () {
                          context.read<BookingCubit>().confirmBooking(
                                userId: userId,
                                showId: show.id,
                                slotId: timeSlot.id,
                                seatNumbers: sortedSeats,
                              );
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Confirm booking'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, Widget value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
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

  TextStyle? _valueStyle(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
        );
  }

  Widget _seatChip(BuildContext context, ColorScheme colors, int seat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outline, width: 0.5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text('$seat', style: _valueStyle(context)),
    );
  }

  ButtonStyle _filledStyle() {
    return FilledButton.styleFrom(
      minimumSize: const Size(0, 36),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
  }

  ButtonStyle _outlinedStyle() {
    return OutlinedButton.styleFrom(
      minimumSize: const Size(0, 36),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: const TextStyle(fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
  }

  Widget _buildSuccess(
    BuildContext context,
    ColorScheme colors,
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
                border: Border.all(color: _successColor, width: 1.2),
              ),
              child: const Icon(Icons.check, color: _successColor, size: 24),
            ),

            const SizedBox(height: 18),

            const Text(
              "You're booked",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamilyFallback: _serifFallback,
                fontSize: 26,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Seats ${sortedSeats.join(', ')} for ${show.title} '
              'on ${_formatDate(show.showDate)}.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),

            const SizedBox(height: 28),

            FilledButton(
              style: _filledStyle(),
              onPressed: () => _goHome(context),
              child: const Text('Back to home'),
            ),
          ],
        ),
      ),
    );
  }
}