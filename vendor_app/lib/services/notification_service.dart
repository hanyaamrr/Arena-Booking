import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/notification_model.dart';

class NotificationService {
    final FirebaseFirestore _firestore;

    NotificationService({FirebaseFirestore? firestore})
        : _firestore = firestore ?? FirebaseFirestore.instance;

    Stream<List<NotificationModel>> getNotifications() {
      final _notificationsCache = <String, NotificationModel>{};
      return _firestore
          .collection('notifications')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
            for (final change in snapshot.docChanges) {
              final notificationId = change.doc.id;

              if (change.type == DocumentChangeType.removed) {
                _notificationsCache.remove(notificationId);
              } else {
                _notificationsCache[notificationId] =
                    NotificationModel.fromFirestore(change.doc);
              }
            }
          return _notificationsCache.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        });
    }

    Future<void> markAsRead(String notificationId) {
        return _firestore
            .collection('notifications')
            .doc(notificationId)
            .update({'isRead': true});
    }
}