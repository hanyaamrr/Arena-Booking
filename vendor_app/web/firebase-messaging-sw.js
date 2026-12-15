importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js');

firebase.initializeApp({
    apiKey: 'AIzaSyCj6feC0RtE7pRuq-MnABExutiUTLK5FqA',
    appId: '1:84091981702:web:d7d5303b56d1c2f788a607',
    messagingSenderId: '84091981702',
    projectId: 'arena-booking-8872f',
    authDomain: 'arena-booking-8872f.firebaseapp.com',
    storageBucket: 'arena-booking-8872f.firebasestorage.app'
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  console.log('Background message received:', payload);

  const notificationTitle =
    payload.data?.title || 'Arena Booking';

  const notificationOptions = {
    body: payload.data?.body || 'A new booking was received.',
    icon: '/icons/Icon-192.png',
    data: {
        showId: payload.data?.showId,
        notificationId: payload.data?.notificationId,
    }
  };

  self.registration.showNotification(
    notificationTitle,
    notificationOptions
  );
});


self.addEventListener('notificationclick', (event) => {
    event.notification.close();

    const showId = event.notification.data?.showId;

    if (!showId) {
        console.error('No showId found in notification.');
        return;
    }

    event.waitUntil(
        (async () => {
            const windowClients = await clients.matchAll({
                type: 'window',
                includeUncontrolled: true,
            });

            for (const client of windowClients) {
                if (new URL(client.url).origin === self.location.origin) {
                    // Send the show ID to the existing Flutter app.
                    client.postMessage(JSON.stringify({
                        type: 'OPEN_SHOW_BOOKINGS',
                        showId: showId,
                    }));

                    // Restore and focus the existing app.
                    return client.focus();
                }
            }

            // If no app tab exists, open it with the show ID in the URL.
            const url = new URL('/', self.location.origin);
            url.searchParams.set('showId', showId);

            return clients.openWindow(url.toString());
        })()
    );
});
