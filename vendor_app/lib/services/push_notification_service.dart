import 'dart:html' as html;
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../app_navigation.dart';
import '../screens/vendor_bookings_screen.dart';

class PushNotificationService {
    static const String _vapidKey = 
    'BGxp7kfiZbyKPLlJDLzEWp5uNiujBJbJeA-cndhlQiSylTjdAYv5ABEOZMuaDFdZRAADKFLXTroOPOR-nk6-KPs';

    final FirebaseMessaging _messaging = FirebaseMessaging.instance;
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;

    Future<void> initialize() async {
        try {
            final permission = await html.Notification.requestPermission();

            if (permission != 'granted') {
                print('Chrome notification permission was not granted.');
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

            _listenForBackgroundNotificationClicks();

            _messaging.onTokenRefresh.listen((newToken) {
                _saveToken(newToken);
            });

        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
            final title = message.data['title'] ?? 'Arena Booking';
            final body = message.data['body'] ?? 'A new booking was received.';
            final showId = message.data['showId']?.toString();

            final desktopNotification = html.Notification(
                title,
                body: body,
                icon: '/icons/Icon-192.png',
            );

        desktopNotification.onClick.listen((event) {
            desktopNotification.close();

            if (showId == null || showId.isEmpty) {
                print('No showId found in notification.');
                return;
            }

            navigatorKey.currentState?.push(
            MaterialPageRoute(
                builder: (_) => VendorBookingsScreen(
                initialShowId: showId,
                ),
            ),
            );
        });
        });

            print('Vendor FCM token registered successfully.');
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


    void _listenForBackgroundNotificationClicks() {
        html.window.navigator.serviceWorker?.onMessage.listen((event) {
            try {
                final message = jsonDecode(event.data as String);

                if (message['type'] != 'OPEN_SHOW_BOOKINGS') {
                    return;
                }

                final showId = message['showId']?.toString();

                if (showId == null || showId.isEmpty) {
                    return;
                }

                navigatorKey.currentState?.push(
                    MaterialPageRoute(
                        builder: (_) => VendorBookingsScreen(
                            initialShowId: showId,
                        ),
                    ),
                );
            } catch (e) {
                print('Failed to handle notification click: $e');
            }
        });
    }
}