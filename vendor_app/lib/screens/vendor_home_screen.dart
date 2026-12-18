import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/shows/shows_cubit.dart';
import '../cubits/shows/shows_state.dart';
import '../models/show_model.dart';
import '../widgets/show_card.dart';
import 'show_form_screen.dart';

import 'vendor_bookings_screen.dart';

import '../cubits/notifications/notifications_cubit.dart';
import '../cubits/notifications/notifications_state.dart';
import 'vendor_notifications_screen.dart';

/// Main vendor screen displaying all shows and providing add/edit/delete actions.
class VendorHomeScreen extends StatelessWidget {
  const VendorHomeScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, ShowModel show) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Show'),
          content: Text('Are you sure you want to delete "${show.title}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await context.read<ShowsCubit>().deleteShow(show);
    }
  }

  void _openForm(BuildContext context, {ShowModel? show}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShowFormScreen(existingShow: show),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor Shows'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                BlocBuilder<NotificationsCubit, NotificationsState>(
                  builder: (context, state) {
                    return IconButton(
                      tooltip: 'Notifications',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                              const VendorNotificationsScreen(),
                          ),
                        );
                      },
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.notifications_outlined, size: 28),
                          if (state.unreadCount > 0)
                            Positioned(
                              right: -7,
                              top: -7,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                constraints: const BoxConstraints(
                                  minWidth: 18,
                                  minHeight: 18,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  state.unreadCount > 99
                                    ? '99+'
                                    : '${state.unreadCount}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(width: 8),

                FilledButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const VendorBookingsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.event_seat_rounded),
                  label: const Text('Bookings'),
                ),
              ],
            ),
          ),
        ],
      ),
      body: BlocConsumer<ShowsCubit, ShowsState>(
        listenWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage &&
            current.errorMessage != null,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        },
        builder: (context, state) {
          if (state.isLoading && state.shows.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.errorMessage != null && state.shows.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      state.errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => context.read<ShowsCubit>().fetchShows(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state.shows.isEmpty) {
            return const Center(
              child: Text('No shows added yet. Tap + to create one.'),
            );
          }

          return Stack(
            children: [
              ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                itemCount: state.shows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final show = state.shows[index];
                  return ShowCard(
                    show: show,
                    onEdit: () => _openForm(context, show: show),
                    onDelete: () => _confirmDelete(context, show),
                  );
                },
              ),
              if (state.isSubmitting)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Show'),
      ),
    );
  }
}
