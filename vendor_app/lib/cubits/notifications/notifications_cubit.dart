import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/notification_model.dart';
import '../../services/notification_service.dart';
import 'notifications_state.dart';

class NotificationsCubit extends Cubit<NotificationsState> {
    final NotificationService _notificationService;

    StreamSubscription<List<NotificationModel>>? _notificationSubscription;

    NotificationsCubit(this._notificationService)
        : super(const NotificationsState());
    
    void listenToNotifications() {
        _notificationSubscription?.cancel();

        emit(state.copyWith(isLoading: true, clearError: true));

        _notificationSubscription = 
            _notificationService.getNotifications().listen(
                (notifications) {
                    emit(state.copyWith(
                        notifications: notifications,
                        isLoading: false,
                        clearError: true,
                    ));
                },
                onError: (Object error) {
                    emit(state.copyWith(
                        isLoading: false,
                        errorMessage: error.toString(),
                    ));
                },
            );
    }

    Future<void> markAsRead(String notificationId) async {
        try {
            await _notificationService.markAsRead(notificationId);
        } catch (error) {
            emit(state.copyWith(errorMessage: error.toString()));
        }
    }

    @override
    Future<void> close() {
        _notificationSubscription?.cancel();
        return super.close();
    }
}