import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/notification_model.dart';

class NotificationService {
    final FirebaseFirestore _firestore;

    NotificationService({FirebaseFirestore? firestore})
        : _firestore = firestore ?? FirebaseFirestore.instance;

    Stream<List<NotificationModel>> getNotifications() {
        return _firestore
            .collection('notifications')
            .orderBy('createdAt', descending: true)
            .snapshots()
            .map(
                (snapshot) => snapshot.docs
                    .map((document) =>
                        NotificationModel.fromFirestore(document))
                    .toList(),
            );
    }

    Future<void> markAsRead(String notificationId) {
        return _firestore
            .collection('notifications')
            .doc(notificationId)
            .update({'isRead': true});
    }
}