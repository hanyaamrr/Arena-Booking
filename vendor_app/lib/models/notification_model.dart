import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
    final String notificationId;
    final String showId;
    final String showTitle;
    final int totalBookedSeats;
    final String message;
    final bool isRead;
    final DateTime createdAt;

    const NotificationModel({
        required this.notificationId,
        required this.showId,
        required this.showTitle,
        required this.totalBookedSeats,
        required this.message,
        required this.isRead,
        required this.createdAt,
    });

    factory NotificationModel.fromFirestore(
        DocumentSnapshot<Map<String, dynamic>> document,
    ) {
        final data = document.data() ?? {};

        return NotificationModel(
            notificationId: document.id,
            showId: data['showId'] as String? ?? '',
            showTitle: data['showTitle'] as String? ?? '',
            totalBookedSeats:
                (data['totalBookedSeats'] as num?)?.toInt() ?? 0,
            message: data['message'] as String? ?? '',
            isRead: data['isRead'] as bool? ?? false,
            createdAt: data['createdAt'] is Timestamp
                ? (data['createdAt'] as Timestamp).toDate()
                : DateTime.now(),
        );
    }

    Map<String, dynamic> toMap() {
        return {
            'showId': showId,
            'showTitle': showTitle,
            'totalBookedSeats': totalBookedSeats,
            'message': message,
            'isRead': isRead,
            'createdAt': Timestamp.fromDate(createdAt),
        };
    }
}