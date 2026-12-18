import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../cubits/seat_selection/seat_selection_cubit.dart';
import '../cubits/seat_selection/seat_selection_state.dart';
import '../widgets/seat/booking_bar.dart';
import '../widgets/seat/seats_section.dart';
import '../widgets/seat/time_slots_selector.dart';

const _backgroundColor = Color(0xFF263037);
const _accentColor = Color(0xFFFF4B33);
const _cardColor = Color(0xFF303D45);
const _dividerColor = Color(0xFF46535B);
const _textColor = Colors.white;
const _secondaryTextColor = Color(0xFFB8C0C5);

class ShowDetailsScreen extends StatelessWidget {
  final String showId;
  const ShowDetailsScreen({super.key, required this.showId});

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    final themedData = baseTheme.copyWith(
      scaffoldBackgroundColor: _backgroundColor,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _accentColor,
        brightness: Brightness.dark,
        primary: _accentColor,
        onPrimary: _textColor,
        secondary: _accentColor,
        onSecondary: _textColor,
        surface: _cardColor,
        onSurface: _textColor,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: _backgroundColor,
        foregroundColor: _textColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: _textColor,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
    );

    return Theme(
      data: themedData,
      child: BlocProvider(
        create: (_) => SeatSelectionCubit(showId: showId),
        child: Scaffold(
          backgroundColor: _backgroundColor,
          appBar: AppBar(
            backgroundColor: _backgroundColor,
            foregroundColor: _textColor,
            scrolledUnderElevation: 0,
            title: const Text('Show Details'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          body: BlocListener<SeatSelectionCubit, SeatSelectionState>(
            listenWhen: (prev, curr) =>
            (curr.errorMessage != null &&
                prev.errorMessage != curr.errorMessage) ||
                (curr.successMessage != null &&
                    prev.successMessage != curr.successMessage),
            listener: (context, state) {
              final message = state.errorMessage ?? state.successMessage;
              if (message == null) return;
              final isError = state.errorMessage != null;

              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    backgroundColor: isError ? _accentColor : _cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    content: Row(
                      children: [
                        Icon(
                          isError
                              ? Icons.error_outline
                              : Icons.check_circle_outline,
                          color: _textColor,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            message,
                            style: const TextStyle(color: _textColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
            },
            child: Column(
              children: const [
                Expanded(child: _ShowDetailsBody()),
                _BookingBarShell(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookingBarShell extends StatelessWidget {
  const _BookingBarShell();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _cardColor,
        border: Border(
          top: BorderSide(color: _dividerColor, width: 1),
        ),
      ),
      child: const SafeArea(
        top: false,
        child: BookingBar(),
      ),
    );
  }
}

class _ShowDetailsBody extends StatelessWidget {
  const _ShowDetailsBody();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SeatSelectionCubit, SeatSelectionState>(
      buildWhen: (prev, curr) =>
      prev.show != curr.show ||
          prev.isLoading != curr.isLoading ||
          prev.imageBytes != curr.imageBytes ||
          prev.errorMessage != curr.errorMessage,
      builder: (context, state) {
        // 1. Loading state with no data yet
        if (state.isLoading && state.show == null) {
          return const Center(
            child: CircularProgressIndicator(
              color: _accentColor,
            ),
          );
        }

        // 2. Error state with no data yet
        if (state.show == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _dividerColor),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _backgroundColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: _dividerColor),
                      ),
                      child: const Icon(
                        Icons.event_busy,
                        color: _accentColor,
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Could not load show',
                      style: TextStyle(
                        color: _textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      state.errorMessage ?? 'Show not found',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _secondaryTextColor,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // 3. Loaded state
        final show = state.show!;
        final formattedDate = DateFormat.yMMMEd().format(show.showDate);
        final fullDate = DateFormat.yMMMMEEEEd().format(show.showDate);

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            // Hero Banner Card
            Container(
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (state.imageBytes != null)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                          child: Image.memory(
                            state.imageBytes!,
                            height: 210,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          ),
                        ),
                        Positioned(
                          left: 12,
                          bottom: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _backgroundColor.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _dividerColor),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.calendar_today,
                                  size: 13,
                                  color: _accentColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  formattedDate,
                                  style: const TextStyle(
                                    color: _textColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          show.title,
                          style: const TextStyle(
                            color: _textColor,
                            fontSize: 23,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.schedule,
                              size: 16,
                              color: _accentColor,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                fullDate,
                                style: const TextStyle(
                                  color: _secondaryTextColor,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (show.description.trim().isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Divider(height: 1, color: _dividerColor),
                          const SizedBox(height: 12),
                          Text(
                            show.description,
                            style: const TextStyle(
                              color: _secondaryTextColor,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Time Slot Selection Card
            _SectionCard(
              icon: Icons.access_time,
              title: 'Select a time slot',
              subtitle: 'Pick your preferred session',
              child: const TimeSlotsSelector(),
            ),

            const SizedBox(height: 16),

            // Seat Map Card
            _SectionCard(
              icon: Icons.event_seat,
              title: 'Choose your seats',
              subtitle: 'Tap available seats to hold them',
              child: const SeatsSection(),
            ),
          ],
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _dividerColor),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: _accentColor,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _secondaryTextColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}