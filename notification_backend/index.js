
const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

// Initialize Firebase Admin
const serviceAccount = require('./serviceAccountKey.json');

initializeApp({
  credential: cert(serviceAccount),
});

const db = getFirestore();
const messaging = getMessaging();

console.log('Firebase Admin initialized successfully.');

// Listen for new booking notifications
let firstSnapshot = true;

db.collection('notifications').onSnapshot(async (snapshot) => {
  // Ignore existing notifications when the backend first starts.
  if (firstSnapshot) {
    firstSnapshot = false;
    console.log('Listening for new notifications...');
    return;
  }

  for (const change of snapshot.docChanges()) {
    if (change.type !== 'added') continue;

    const notification = change.doc.data();

    try {
      const deviceDoc = await db
        .collection('vendor_devices')
        .doc('vendor_chrome')
        .get();

      if (!deviceDoc.exists || !deviceDoc.data().token) {
        console.log('No vendor FCM token found.');
        continue;
      }

      const token = deviceDoc.data().token;

      await messaging.send({
        token,
        data: {
            title: notification.showTitle || 'Arena Booking',
            body: notification.message || 'A new booking was received.',
            showId: String(notification.showId || ''),
            notificationId: String(change.doc.id),
        },
      });

      console.log('Push notification sent:', change.doc.id);
    } catch (error) {
      console.error('Failed to send notification:', error);
    }
  }
}, (error) => {
  console.error('Firestore listener error:', error);
});
