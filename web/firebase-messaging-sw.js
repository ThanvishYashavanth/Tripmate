/* Firebase Cloud Messaging background service worker for TripMate web. */
importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyDygVaWO9Wg9P9Jubap_-XxpJ0_kCC_3Kk',
  appId: '1:868666284113:web:44d30c87e2a55b8e554070',
  messagingSenderId: '868666284113',
  projectId: 'tripmate-f7aa2',
  authDomain: 'tripmate-f7aa2.firebaseapp.com',
  storageBucket: 'tripmate-f7aa2.firebasestorage.app',
  measurementId: 'G-J7HQ4B5W31'
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  const notification = payload.notification || {};
  const title = notification.title || 'TripMate';
  const options = {
    body: notification.body || 'You have a new TripMate update.',
    icon: '/icons/Icon-192.png'
  };
  self.registration.showNotification(title, options);
});
