import '../../models/notification_model.dart';

class NotificationsState {
    final List<NotificationModel> notifications;
    final bool isLoading;
    final String? errorMessage;

    const NotificationsState({
        this.notifications = const [],
        this.isLoading = false,
        this.errorMessage,
    });

    int get unreadCount =>
        notifications.where((notification) => !notification.isRead).length;
    
    NotificationsState copyWith({
        List<NotificationModel>? notifications,
        bool? isLoading,
        String? errorMessage,
        bool clearError = false,
    }) {
        return NotificationsState(
            notifications: notifications ?? this.notifications,
            isLoading: isLoading ?? this.isLoading,
            errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        );
    }
}