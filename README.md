<<<<<<< HEAD
# TripMate

TripMate is a cross-platform travel-planning application built with **Flutter** and
**Firebase**. It lets travelers explore destinations, hotels, and restaurants,
build multi-stop itineraries, track trip expenses, and receive reminders — while
supporting a vendor/admin marketplace where local businesses can list their
services.

## Highlights

- **Authentication** — Email/password, Google Sign-In, and password reset via
  Firebase Auth.
- **Trip planning** — Create trips with dates, departure time, and transport mode;
  view trip history, details, itinerary stops, and expenses.
- **Explore** — Destination, hotel, and restaurant listings with detail screens
  and OpenStreetMap-based maps (`flutter_map` + `latlong2`).
- **Expense tracking** — Per-trip expenses with categories and running totals
  (Firestore subcollection).
- **Vendor marketplace** — Business applications, admin review, listing
  management, and insights for approved vendors.
- **Notifications** — Android local reminders scheduled the day before a trip,
  plus Firebase Cloud Messaging integration (web service worker included).
- **Role-based routing** — Customer, vendor, and admin dashboards with startup
  error handling and profile-loading resilience.

## Tech stack

| Layer | Technology |
|---|---|
| UI | Flutter (Material 3), cross-platform (Android, iOS, Web, Desktop) |
| State | StatefulWidget + StreamBuilder / FutureBuilder |
| Auth | Firebase Authentication (Email/Password, Google) |
| Data | Cloud Firestore (rules + indexes included) |
| Backend | Firebase Cloud Functions (Node 24, region `asia-south1`) |
| Maps | `flutter_map`, `latlong2`, `google_maps_flutter` |
| Notifications | `flutter_local_notifications`, `firebase_messaging` |
| Location | `geolocator` |
| Localization | `intl`, `timezone` |

## Project structure

```
tripmate/
├── lib/
│   ├── app.dart                 # App startup, auth gate, role routing
│   ├── main.dart
│   ├── core/                    # theme, colors, constants, routing
│   ├── data/                    # demo seed data
│   ├── features/                # auth, home, trips, stays, dining, expenses,
│   │                            # destinations, vendor, admin, notifications, profile
│   ├── models/                  # TripModel, ExpenseModel, HotelModel, ...
│   └── services/                # AuthService, FirestoreService, NotificationService, ...
├── functions/                   # Cloud Functions (vendor approval/rejection)
├── firestore.rules              # Security rules
├── firestore.indexes.json       # Composite indexes
├── firebase.json                # Firebase project config
└── test/                        # Unit tests for models
```

## Getting started

### Prerequisites

- Flutter SDK 3.47+ / Dart 3.13+
- A Firebase project (this repo is pre-configured for `tripmate-f7aa2`)

### Run locally

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run
```

### Firebase setup

1. Enable **Email/Password** and **Google** providers in Firebase Authentication.
2. Deploy security rules and indexes:
   ```bash
   firebase deploy --only firestore
   ```
3. Deploy Cloud Functions:
   ```bash
   cd functions && npm install && cd ..
   firebase deploy --only functions
   ```
4. For live listings, seed `destinations`, `hotels`, and `restaurants` collections
   (demo fallback data is available via `PlacesService`).

### Notifications

- Android local reminders fire at **9:00 AM the day before** a trip (Android 13+
  notification permission is requested on scheduling).
- FCM push requires a trusted server/Cloud Function to send messages.
- Web push: generate a public VAPID key in Firebase Console and pass it to
  `NotificationService.instance.getFCMToken(vapidKey: 'PUBLIC_VAPID_KEY')`.
  Requires HTTPS (localhost is fine for development). Never commit private keys.

## Tests

```bash
flutter test
```

Unit tests cover `TripModel` (serialization + backward compatibility with older
Firestore documents) and `ExpenseModel`.

## Security

- Firestore rules enforce per-user ownership of trips/expenses and admin-gated
  vendor approval.
- No private keys or service accounts are committed.

## License

MIT — see [LICENSE](LICENSE).
=======
# Tripmate
>>>>>>> d55401d4a945717706acde86c3348d0f02e4b0e5
