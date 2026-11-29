# TripMate project notes

This archive is based on the supplied `TripMate_clean_source.zip` and keeps the existing Flutter/Firebase project structure.

## Included repairs and additions

- Added the missing notification dependencies to `pubspec.yaml`.
- Added Android core-library desugaring required by `flutter_local_notifications`.
- Added Android notification permissions and scheduled-notification receivers.
- Added `NotificationService` with Android local notifications, one-day-before trip reminders, Firebase Messaging registration using the current Firebase Installation ID flow, and a web messaging service worker.
- Added the notifications screen and route.
- Added trip expense listing, totals, add, and delete UI backed by the existing Firestore expense collection.
- Completed route handlers for login, registration, trip details, itinerary, expenses, restaurant details, and notifications.
- Added departure time and transport mode to trips while preserving defaults for older Firestore trip documents.
- Changed startup so the Flutter app can render its Firebase initialization error screen instead of failing before `runApp()`.
- Corrected the post-login admin destination.

## First run

From the folder containing `pubspec.yaml`:

```bash
flutter clean
flutter pub get
flutter analyze
flutter run
```

The first `flutter pub get` will update `pubspec.lock` for the notification packages added to `pubspec.yaml`.

## Firebase requirements

- The project is configured for Firebase project `tripmate-f7aa2` using the included FlutterFire options and Android `google-services.json`.
- Email/password and Google sign-in providers must be enabled in Firebase Authentication.
- Firestore rules must be deployed from `firestore.rules` before using trips, vendor applications, and listings.
- The Firebase project must contain destination, hotel, and restaurant documents for live Firestore listings. Demo fallback data remains available through `PlacesService`.
- FCM delivery requires sending messages from a trusted server/Cloud Function. The client service receives foreground messages and registers an FCM installation ID; this project does not yet include a notification campaign/admin composer.

## Web push setup

`web/firebase-messaging-sw.js` is included and uses the existing web Firebase app configuration. To register web push, generate a public Web Push VAPID key in Firebase Console and pass it to `NotificationService.instance.getFCMToken(vapidKey: 'YOUR_PUBLIC_VAPID_KEY')`. Web push requires HTTPS (localhost is allowed for development) and browser notification permission. Do not put a private VAPID key or service-account key in this Flutter project.

## Important limits

- Android local trip reminders are scheduled for 9:00 AM on the day before the trip. The operating system may deliver inexact alarms later than the scheduled time.
- The notifications screen is an empty-state page, not a persisted inbox. Notifications are not written to a Firestore history collection.
- Vendor/admin flows and Firestore rules are preserved from the source archive; they still require the matching Firebase project and deployed Cloud Functions.
- Google sign-in on Android requires the correct SHA fingerprints and OAuth client configuration in Firebase. Web sign-in requires the authorized domains configured in Firebase.
- This environment does not have the Flutter SDK installed, so `flutter analyze` and Android Gradle compilation could not be executed here. Run the commands above locally and share any remaining analyzer/build output for a targeted follow-up.
