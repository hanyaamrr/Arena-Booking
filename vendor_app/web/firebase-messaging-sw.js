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
});