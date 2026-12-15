import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class PushNotificationService {
    static const String _vapidKey = 
    'BGxp7kfiZbyKPLlJDLzEWp5uNiujBJbJeA-cndhlQiSylTjdAYv5ABEOZMuaDFdZRAADKFLXTroOPOR-nk6-KPs';

    final FirebaseMessaging _messaging = FirebaseMessaging.instance;
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;

    Future<void> initialize() async {
        try {
            final settings = await _messaging.requestPermission(
                alert: true,
                badge: true,
                sound: true,
            );

            if (settings.authorizationStatus != AuthorizationStatus.authorized) {
                print('Notification permission was not granted.');
                return;
            }

            final token = await _messaging.getToken(
                vapidKey: _vapidKey,
            );

            if (token == null) {
                print('Could not obtain FCM token.');
                return;
            }

            await _saveToken(token);

            _messaging.onTokenRefresh.listen((newToken) {
                _saveToken(newToken);
            });

            print('Vendor FCM tiken registered successfully.');
            print('FCM Token: $token');
        } catch (e) {
            print('Push notification initialization failed: $e');
        }
    }

    Future<void> _saveToken(String token) async {
        await _firestore
            .collection('vendor_devices')
            .doc('vendor_chrome')
            .set({
                'token': token,
                'platform': 'web',
                'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
    }
}