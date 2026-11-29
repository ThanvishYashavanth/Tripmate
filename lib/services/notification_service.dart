import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:tripmate/data/notification_data.dart';
import 'package:tripmate/services/firestore_service.dart';

@pragma('vm:entry-point')
Future<void> tripMateFirebaseBackgroundHandler(RemoteMessage message) async {
  debugPrint('Background notification received: ${message.messageId}');
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  final FirestoreService _firestoreService = FirestoreService();

  // Keep your actual Firebase Web Push public VAPID key here.
  // Do not share the key in chat.
  // Android does not use this key.
  static const String _webVapidKey =
      'BN5nGoQfBEiJAJypx8lt8gX-hxXzv7rsjtic_WYy1hnBTKFJpLj9JvHe-zHt0-JqNngfkSSK1pyYh-Loaewlogk';

  Future<void>? _initialization;
  bool _initialized = false;

  StreamSubscription<RemoteMessage>? _foregroundSubscription;

  // ---------------------------------------------------------------------------
  // INITIALIZATION
  // ---------------------------------------------------------------------------

  Future<void> initialize() {
    if (_initialized) {
      return Future<void>.value();
    }

    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      // Configure timezone.
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

      if (!kIsWeb) {
        // Android local notification initialization.
        const androidSettings = AndroidInitializationSettings(
          '@mipmap/ic_launcher',
        );

        const initializationSettings = InitializationSettings(
          android: androidSettings,
        );

        await _localNotifications.initialize(settings: initializationSettings);

        // Create notification channel.
        const channel = AndroidNotificationChannel(
          'tripmate_notifications',
          'TripMate Notifications',
          description: 'Trip reminders and important TripMate updates',
          importance: Importance.high,
        );

        await _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.createNotificationChannel(channel);

        // Register background message handler.
        FirebaseMessaging.onBackgroundMessage(
          tripMateFirebaseBackgroundHandler,
        );
      }

      // Handle messages received while the app is open.
      await _foregroundSubscription?.cancel();

      _foregroundSubscription = FirebaseMessaging.onMessage.listen(
        (RemoteMessage message) {
          final notification = message.notification;

          if (notification == null || kIsWeb) {
            return;
          }

          showNotification(
            title: notification.title ?? 'TripMate',
            body: notification.body ?? '',
          );
        },
        onError: (Object error) {
          debugPrint('Foreground notification listener error: $error');
        },
      );

      _initialized = true;

      debugPrint('TripMate notifications initialized.');
    } catch (error, stackTrace) {
      _initialization = null;

      debugPrint('TripMate notification initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // FCM DEVICE REGISTRATION
  // ---------------------------------------------------------------------------

  // Register the device and obtain its Firebase Installation ID.

  Future<String?> _registerAndGetInstallationId() async {
    StreamSubscription<String>? subscription;
    final completer = Completer<String>();

    try {
      if (kIsWeb &&
          (_webVapidKey.trim().isEmpty ||
              _webVapidKey == 'PASTE_YOUR_PUBLIC_VAPID_KEY_HERE' ||
              _webVapidKey == 'YOUR_ACTUAL_PUBLIC_VAPID_KEY')) {
        debugPrint('FCM ERROR: Web VAPID key is missing.');
        return null;
      }

      debugPrint('FCM STEP 1: Requesting notification permission.');

      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      debugPrint(
        'FCM STEP 2: Permission status: ${settings.authorizationStatus}',
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('FCM ERROR: Notification permission denied.');
        return null;
      }

      debugPrint('FCM STEP 3: Listening for installation ID.');

      subscription = _messaging.onRegistered.listen(
        (installationId) {
          debugPrint('FCM EVENT: Installation ID received.');

          if (!completer.isCompleted) {
            completer.complete(installationId);
          }
        },
        onError: (Object error) {
          debugPrint('FCM STREAM ERROR: $error');

          if (!completer.isCompleted) {
            completer.completeError(error);
          }
        },
      );

      debugPrint('FCM STEP 4: Calling register().');

      await _messaging.register(
        vapidKey: kIsWeb ? _webVapidKey : null,
        serviceWorkerScriptPath: kIsWeb ? 'firebase-messaging-sw.js' : null,
      );

      debugPrint('FCM STEP 5: register() completed.');

      final installationId = await completer.future.timeout(
        const Duration(seconds: 30),
      );

      debugPrint('FCM STEP 6: Installation ID received successfully.');

      return installationId;
    } on TimeoutException {
      debugPrint(
        'FCM ERROR: register() completed, but onRegistered did not emit an ID within 30 seconds.',
      );
      return null;
    } catch (error, stackTrace) {
      debugPrint('FCM REGISTRATION ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    } finally {
      await subscription?.cancel();
    }
  }

  // Register the current device and save its FID in Firestore.
  Future<bool> registerDeviceForUser({required String userId}) async {
    try {
      if (userId.trim().isEmpty) {
        debugPrint('Cannot register FCM without a user ID.');
        return false;
      }

      await initialize();

      String platform;

      if (kIsWeb) {
        platform = 'web';
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        platform = 'android';
      } else {
        debugPrint('FCM registration is not configured for this platform.');
        return false;
      }

      final installationId = await _registerAndGetInstallationId();

      if (installationId == null || installationId.isEmpty) {
        debugPrint('FCM installation ID was not obtained.');
        return false;
      }

      // Save the installation ID in the signed-in user's Firestore document.
      await _firestoreService.saveFcmInstallation(
        userId: userId,
        installationId: installationId,
        platform: platform,
      );

      debugPrint('FCM device registration saved successfully.');

      return true;
    } catch (error, stackTrace) {
      debugPrint('Could not save FCM device registration: $error');
      debugPrintStack(stackTrace: stackTrace);

      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // LOCAL NOTIFICATIONS
  // ---------------------------------------------------------------------------

  Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    await initialize();

    // Local notification display is currently Android-only.
    if (kIsWeb) {
      return;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'tripmate_notifications',
        'TripMate Notifications',
        channelDescription: 'Trip reminders and important TripMate updates',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(2147483647),
      title: title,
      body: body,
      notificationDetails: details,
    );
  }

  // ---------------------------------------------------------------------------
  // TRIP REMINDER HELPERS
  // ---------------------------------------------------------------------------

  // Generate stable notification IDs for a trip and reminder type.
  int _createNotificationId(String tripId, int reminderType) {
    var hash = 0x811c9dc5;

    for (final codeUnit in tripId.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }

    return (hash + reminderType) & 0x7fffffff;
  }

  // Schedule three local reminders for a customer trip.
  Future<bool> scheduleTripReminders({
    required DateTime startDate,
    required String tripTitle,
    String tripId = '',
    int departureHour = 9,
    int departureMinute = 0,
  }) async {
    try {
      await initialize();

      if (kIsWeb) {
        debugPrint('Local trip reminders are currently Android-only.');
        return false;
      }

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      final permissionGranted = await androidPlugin
          ?.requestNotificationsPermission();

      if (permissionGranted == false) {
        debugPrint('Notification permission was not granted.');
        return false;
      }

      final now = DateTime.now();

      // Actual departure date and time.
      final departureDateTime = DateTime(
        startDate.year,
        startDate.month,
        startDate.day,
        departureHour,
        departureMinute,
      );

      // Three days before the trip at 9 AM.
      final upcomingDateTime = DateTime(
        startDate.year,
        startDate.month,
        startDate.day,
      ).subtract(const Duration(days: 3)).add(const Duration(hours: 9));

      // Thirty minutes before departure.
      final beforeDepartureDateTime = departureDateTime.subtract(
        const Duration(minutes: 30),
      );

      final tripKey = tripId.isNotEmpty
          ? tripId
          : '${tripTitle}_${startDate.year}_${startDate.month}_${startDate.day}';

      final upcomingId = _createNotificationId(tripKey, 1);
      final departureReminderId = _createNotificationId(tripKey, 2);
      final tripStartingId = _createNotificationId(tripKey, 3);

      // Cancel previous reminders for this trip before rescheduling.
      await _localNotifications.cancel(id: upcomingId);
      await _localNotifications.cancel(id: departureReminderId);
      await _localNotifications.cancel(id: tripStartingId);

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'tripmate_notifications',
          'TripMate Notifications',
          channelDescription: 'Trip reminders and important TripMate updates',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

      var scheduledCount = 0;

      // Reminder 1: Three days before the trip at 9 AM.
      if (upcomingDateTime.isAfter(now)) {
        await _localNotifications.zonedSchedule(
          id: upcomingId,
          title: NotificationData.tripUpcomingTitle,
          body: NotificationData.tripUpcomingMessage(tripTitle),
          scheduledDate: tz.TZDateTime.from(upcomingDateTime, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );

        scheduledCount++;
      }

      // Reminder 2: Thirty minutes before departure.
      if (beforeDepartureDateTime.isAfter(now)) {
        await _localNotifications.zonedSchedule(
          id: departureReminderId,
          title: NotificationData.departureReminderTitle,
          body: NotificationData.departureReminderMessage(tripTitle),
          scheduledDate: tz.TZDateTime.from(beforeDepartureDateTime, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );

        scheduledCount++;
      }

      // Reminder 3: At the actual departure time.
      if (departureDateTime.isAfter(now)) {
        await _localNotifications.zonedSchedule(
          id: tripStartingId,
          title: NotificationData.tripStartingTitle,
          body: NotificationData.tripStartingMessage(tripTitle),
          scheduledDate: tz.TZDateTime.from(departureDateTime, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );

        scheduledCount++;
      }

      debugPrint('Scheduled $scheduledCount reminders for trip: $tripTitle');

      return scheduledCount > 0;
    } catch (error, stackTrace) {
      debugPrint('Could not schedule trip reminders: $error');
      debugPrintStack(stackTrace: stackTrace);

      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // BACKWARD COMPATIBILITY
  // ---------------------------------------------------------------------------

  // Kept temporarily for compatibility with existing callers.
  // This returns an FID, not a traditional FCM registration token.
  @Deprecated('Use registerDeviceForUser instead.')
  Future<String?> getFCMToken({String? vapidKey}) async {
    return _registerAndGetInstallationId();
  }

  // ---------------------------------------------------------------------------
  // TOPIC SUBSCRIPTIONS
  // ---------------------------------------------------------------------------

  Future<void> subscribeToTopic(String topic) async {
    if (topic.trim().isEmpty || kIsWeb) {
      return;
    }

    await _messaging.subscribeToTopic(topic.trim());
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    if (topic.trim().isEmpty || kIsWeb) {
      return;
    }

    await _messaging.unsubscribeFromTopic(topic.trim());
  }
}
