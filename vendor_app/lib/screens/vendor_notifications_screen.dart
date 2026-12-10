import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/notifications/notifications_cubit.dart';
import '../cubits/notifications/notifications_state.dart';
import '../models/notification_model.dart';
import 'vendor_bookings_screen.dart';

class VendorNotificationsScreen extends StatelessWidget {
    const VendorNotificationsScreen({super.key});

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            appBar: AppBar(
                title: const Text('Notifications'),
            ),
            body: BlocBuilder<NotificationsCubit, NotificationsState> (
                builder: (context, state) {
                    if (state.isLoading && state.notifications.isEmpty) {
                        return const Center(
                            child: CircularProgressIndicator(),
                        );
                    }

                    if (state.errorMessage != null &&
                        state.notifications.isEmpty) {
                            return Center(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                        const Icon(Icons.error_outline, size: 48),
                                        const SizedBox(height: 12),
                                        Text(
                                            'Failed to load notifications',
                                            style: Theme.of(context).textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(state.errorMessage!),
                                        const SizedBox(height: 16),
                                        FilledButton(
                                            onPressed: () {
                                                context
                                                    .read<NotificationsCubit>()
                                                    .listenToNotifications();
                                            },
                                            child: const Text('Retry'),
                                        ),
                                    ],
                                ),
                            );
                        }

                        if (state.notifications.isEmpty) {
                            return const Center(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                        Icon(
                                            Icons.notifications_none_rounded,
                                            size: 64,
                                            color: Colors.grey,
                                        ),
                                        SizedBox(height: 12),
                                        Text(
                                            'No notifications yet',
                                            style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w600,
                                            ),
                                        ),
                                    ],
                                ),
                            );
                        }

                        return ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: state.notifications.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                                final notification = state.notifications[index];

                                return _NotificationCard(
                                    notification: notification,
                                );
                            },
                        );
                },
            ),
        );
    }
}

class _NotificationCard extends StatelessWidget {
    final NotificationModel notification;

    const _NotificationCard({
        required this.notification,
    });

    String _formatDate(DateTime date) {
        final localDate = date.toLocal();

        final day = localDate.day.toString().padLeft(2, '0');
        final month = localDate.month.toString().padLeft(2, '0');
        final year = localDate.year;

        final hour = localDate.hour.toString().padLeft(2, '0');
        final minute = localDate.minute.toString().padLeft(2, '0');

        return '$day/$month/$year at $hour:$minute';
    }

    @override
    Widget build(BuildContext context) {
        final theme = Theme.of(context);
        final isUnread = !notification.isRead;

        return Card(
            color: isUnread
                ? theme.colorScheme.primary.withValues(alpha: 0.10)
                : theme.colorScheme.surface,
            child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                    if (isUnread) {
                        await context
                            .read<NotificationsCubit>()
                            .markAsRead(notification.notificationId);
                    }

                    if (!context.mounted) return;

                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => VendorBookingsScreen(
                                initialShowId: notification.showId,
                            ),
                        ),
                    );
                },
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Icon(
                                Icons.event_seat_rounded,
                                size: 30,
                                color: isUnread
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                        Row(
                                            children: [
                                                Expanded(
                                                    child: Text(
                                                        notification.showTitle,
                                                        style: theme.textTheme.titleMedium?.copyWith(
                                                            fontWeight: FontWeight.bold,
                                                        ),
                                                    ),
                                                ),
                                                if (isUnread)
                                                    Container(
                                                        width: 9,
                                                        height: 9,
                                                        decoration: BoxDecoration(
                                                            color: theme.colorScheme.primary,
                                                            shape: BoxShape.circle,
                                                        ),
                                                    ),
                                            ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                            notification.message,
                                            style: theme.textTheme.bodyMedium,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                            'Total booked seats: ${notification.totalBookedSeats}',
                                            style: theme.textTheme.bodyMedium?.copyWith(
                                                fontWeight: FontWeight.w600,
                                            ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                            _formatDate(notification.createdAt),
                                            style: theme.textTheme.bodySmall?.copyWith(
                                                color: theme.colorScheme.onSurfaceVariant,
                                            ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                            'Tap to view show bookings',
                                            style: theme.textTheme.labelSmall?.copyWith(
                                                color: theme.colorScheme.primary,
                                            ),
                                        ),
                                    ],
                                ),
                            ),
                        ],
                    ),
                ),
            ),
        );
    }
}