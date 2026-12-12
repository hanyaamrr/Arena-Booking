import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../cubits/bookings/bookings_cubit.dart';
import '../cubits/bookings/bookings_state.dart';
import '../cubits/shows/shows_cubit.dart';
import '../cubits/shows/shows_state.dart';
import '../models/show_model.dart';

class VendorBookingsScreen extends StatefulWidget {
    final String? initialShowId;

    const VendorBookingsScreen({
        super.key,
        this.initialShowId,
    });

    @override
    State<VendorBookingsScreen> createState() => 
    _VendorBookingsScreenState();
}

class _VendorBookingsScreenState extends State<VendorBookingsScreen> {
    ShowModel? _selectedShow;
    TimeSlotModel? _selectedSlot;
    bool _initialShowHandled = false;

    List<TimeSlotModel> _timeSlots = [];
    bool _isLoadingSlots = false;
    String? _slotsError;

    final Map<String, Future<String?>> _emailCache = {};

    Future<String?> _getUserEmail(String userId) {
        return _emailCache.putIfAbsent(userId, () async {
            final document = await FirebaseFirestore.instance
                .collection('users')
                .doc(userId)
                .get();

            return document.data()?['email'] as String?;
        });
    }

    void _applyInitialShow(List<ShowModel> shows) {
        if (_initialShowHandled || widget.initialShowId == null) {
            return;
        }

        for (final show in shows) {
            if (show.id == widget.initialShowId) {
                _initialShowHandled = true;

                WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                        _selectShow(show);
                    }
                });

                break;
            }
        }
    }

    Future<void> _selectShow(ShowModel? show) async {
        if (show == null) return;

        setState(() {
            _selectedShow = show;
            _selectedSlot = null;
            _timeSlots = [];
            _isLoadingSlots = true;
            _slotsError = null;
        });

        try {
            final slots = await context
            .read<ShowsCubit>()
            .fetchShowTimeSlots(show.id);

            if (!mounted) return;

            setState(() {
                _timeSlots = slots;
                _isLoadingSlots = false;
            });
        } catch (e) {
            if (!mounted) return;

            setState(() {
                _isLoadingSlots = false;
                _slotsError = e.toString();
            });
        }
    }

    void _selectSlot(TimeSlotModel? slot) {
        if (slot == null || _selectedShow == null) return;

        setState(() {
            _selectedSlot = slot;
        });

        context.read<BookingsCubit>().listenToSessionBookings(
            showId: _selectedShow!.id,
            slotId: slot.id,
        );
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            appBar: AppBar(
                title: const Text('Booking Management'),
            ),
            body: BlocBuilder<ShowsCubit, ShowsState>(
                builder: (context, showsState) {
                    if (showsState.shows.isNotEmpty) {
                        _applyInitialShow(showsState.shows);
                    }
                    
                    if (showsState.isLoading && showsState.shows.isEmpty) {
                        return const Center(
                            child: CircularProgressIndicator()
                        );
                    }

                    if (showsState.shows.isEmpty) {
                        return const Center(
                            child: Text('No shows available.'),
                        );
                    }

                    return ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                            const Text(
                                'Select a Show',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                ),
                            ),
                            const SizedBox(height: 12),

                            DropdownButtonFormField<ShowModel>(
                                initialValue: _selectedShow,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                    border: OutlineInputBorder(),
                                    labelText: 'Show',
                                ),
                                items: showsState.shows.map((show) {
                                    return DropdownMenuItem(
                                        value: show,
                                        child: Text(show.title,
                                        overflow: TextOverflow.ellipsis,
                                        ),
                                    );
                                }).toList(),
                                onChanged: _selectShow,
                            ),

                            const SizedBox(height: 24),

                            if (_selectedShow != null) ...[
                                const Text(
                                    'Select a session',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                    ),
                                ),
                                const SizedBox(height: 12),

                                if (_isLoadingSlots) 
                                    const Center(
                                        child: CircularProgressIndicator(),
                                    )
                                else if (_slotsError != null)
                                    Text(
                                        'Failed to load sessions: $_slotsError',
                                        style: TextStyle(
                                            color: Theme.of(context).colorScheme.error,
                                        ),
                                    )
                                else if (_timeSlots.isEmpty)
                                    const Text('No sessions available for this show.')
                                else
                                    DropdownButtonFormField<TimeSlotModel>(
                                        initialValue: _selectedSlot,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                            border: OutlineInputBorder(),
                                            labelText: 'Session time',
                                        ),
                                        items: _timeSlots.map((slot) {
                                            return DropdownMenuItem(
                                                value: slot,
                                                child: Text(slot.time),
                                            );
                                        }).toList(),
                                        onChanged: _selectSlot,
                                    ),
                            ],

                            const SizedBox(height: 24),

                            if (_selectedSlot != null)
                                _buildBookingDetails(),
                        ],
                    );
                },
            ),
        );
    }

    Widget _buildBookingDetails() {
        return BlocBuilder<BookingsCubit, BookingsState>(
            builder: (context, state) {
                if (state.isLoading) {
                    return const Center(
                        child: CircularProgressIndicator(),
                    );
                }

                if (state.errorMessage != null) {
                    return Text(
                        'Failed to load bookings: ${state.errorMessage}',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                        ),
                    );
                }

                final bookings = state.bookings;

                final totalBookedSeats = bookings.fold<int>(
                    0, 
                    (total, booking) => total + booking.seatNumbers.length,
                );

                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        const Text(
                            'Session Bookings',
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                            ),
                        ),
                        const SizedBox(height: 16),

                        Row(
                            children: [
                                Expanded(
                                    child: _buildSummaryCard(
                                        'Total Bookings',
                                        bookings.length.toString(),
                                        Icons.confirmation_num_outlined,
                                    ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: _buildSummaryCard(
                                        'Booked seats',
                                        totalBookedSeats.toString(),
                                        Icons.event_seat_outlined,
                                    ),
                                ),
                            ],
                        ),

                        const SizedBox(height: 20),

                        if (bookings.isEmpty)
                            const Center(
                                child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Text('No bookings for this session yet.'),
                                ),
                            )
                        else
                            ...bookings.map((booking) {
                                return Card(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                                FutureBuilder<String?>(
                                                    future: _getUserEmail(booking.userId),
                                                    builder: (context, snapshot) {
                                                        if (snapshot.connectionState == ConnectionState.waiting) {
                                                            return const Text('Loading email...');
                                                        }

                                                        return Text(
                                                            'Email: ${snapshot.data ?? 'Email not found'}',
                                                            style: const TextStyle(
                                                                fontWeight: FontWeight.bold,
                                                            ),
                                                        );
                                                    },
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                    'Booking date: ${booking.bookingDate}',
                                                ),
                                                const SizedBox(height: 12),
                                                const Text(
                                                    'Seats:',
                                                    style: TextStyle(
                                                        fontWeight: FontWeight.w600,
                                                    ),
                                                ),
                                                const SizedBox(height: 8),
                                                Wrap(
                                                    spacing: 8,
                                                    runSpacing: 8,
                                                    children: booking.seatNumbers.map((seat) {
                                                        return Chip(
                                                            label: Text('Seat $seat'),
                                                        );
                                                    }).toList(),
                                                ),
                                            ],
                                        ),
                                    ),
                                );
                            }),
                    ], 
                );
            },
        );
    }

    Widget _buildSummaryCard(
        String title,
        String value,
        IconData icon,
    ) {
        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    children: [
                        Icon(icon, size: 28),
                        const SizedBox(height: 8),
                        Text(
                            value,
                            style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                            ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                            title,
                            textAlign: TextAlign.center,
                        ),
                    ],
                ),
            ),
        );
    }
}