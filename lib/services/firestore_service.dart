import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tripmate/models/expense_model.dart';
import 'package:tripmate/models/trip_model.dart';
import 'package:tripmate/models/trip_stop_model.dart';
import 'package:tripmate/models/user_model.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _trips(String userId) {
    return _firestore.collection('users').doc(userId).collection('trips');
  }

  DocumentReference<Map<String, dynamic>> _user(String userId) {
    return _firestore.collection('users').doc(userId);
  }

  Future<void> saveUserProfile(UserModel user) async {
    await _user(user.uid).set(user.toMap(), SetOptions(merge: true));
  }

  Future<UserModel?> getUserProfile(String userId) async {
    final snapshot = await _user(userId).get();

    if (!snapshot.exists) {
      return null;
    }

    final data = snapshot.data();

    if (data == null) {
      return null;
    }

    return UserModel.fromMap(data, snapshot.id);
  }

  Future<String> saveTrip(TripModel trip) async {
    final CollectionReference<Map<String, dynamic>> collection = _trips(
      trip.userId,
    );

    DocumentReference<Map<String, dynamic>> document;

    if (trip.id.isEmpty) {
      document = collection.doc();
    } else {
      document = collection.doc(trip.id);
    }

    await document.set(trip.toMap());

    return document.id;
  }

  Future<List<TripModel>> getTrips(String userId) async {
    final snapshot = await _trips(userId).get();

    final trips = snapshot.docs.map((document) {
      return TripModel.fromMap(document.data(), document.id);
    }).toList();

    trips.sort((first, second) {
      return first.startDate.compareTo(second.startDate);
    });

    return trips;
  }

  Future<void> deleteTrip({
    required String userId,
    required String tripId,
  }) async {
    final tripReference = _trips(userId).doc(tripId);

    final stops = await tripReference.collection('stops').get();
    final expenses = await tripReference.collection('expenses').get();

    final batch = _firestore.batch();

    for (final document in stops.docs) {
      batch.delete(document.reference);
    }

    for (final document in expenses.docs) {
      batch.delete(document.reference);
    }

    batch.delete(tripReference);

    await batch.commit();
  }

  CollectionReference<Map<String, dynamic>> _stops(
    String userId,
    String tripId,
  ) {
    return _trips(userId).doc(tripId).collection('stops');
  }

  CollectionReference<Map<String, dynamic>> _expenses(
    String userId,
    String tripId,
  ) {
    return _trips(userId).doc(tripId).collection('expenses');
  }

  Future<String> saveTripStop({
    required String userId,
    required TripStopModel stop,
  }) async {
    final collection = _stops(userId, stop.tripId);

    DocumentReference<Map<String, dynamic>> document;

    if (stop.id.isEmpty) {
      document = collection.doc();
    } else {
      document = collection.doc(stop.id);
    }

    await document.set(stop.toMap());

    return document.id;
  }

  Future<List<TripStopModel>> getTripStops({
    required String userId,
    required String tripId,
  }) async {
    final snapshot = await _stops(userId, tripId).orderBy('order').get();

    return snapshot.docs.map((document) {
      return TripStopModel.fromMap(document.data(), document.id);
    }).toList();
  }

  Future<String> saveExpense({
    required String userId,
    required ExpenseModel expense,
  }) async {
    final collection = _expenses(userId, expense.tripId);

    DocumentReference<Map<String, dynamic>> document;

    if (expense.id.isEmpty) {
      document = collection.doc();
    } else {
      document = collection.doc(expense.id);
    }

    await document.set(expense.toMap());

    return document.id;
  }

  // Delete a stop from a trip itinerary.
  Future<void> deleteTripStop({
    required String userId,
    required String tripId,
    required String stopId,
  }) async {
    await _stops(userId, tripId).doc(stopId).delete();
  }

  Future<void> deleteExpense({
    required String userId,
    required String tripId,
    required String expenseId,
  }) async {
    await _expenses(userId, tripId).doc(expenseId).delete();
  }

  Future<List<ExpenseModel>> getExpenses({
    required String userId,
    required String tripId,
  }) async {
    final snapshot = await _expenses(
      userId,
      tripId,
    ).orderBy('date', descending: true).get();

    return snapshot.docs.map((document) {
      return ExpenseModel.fromMap(document.data(), document.id);
    }).toList();
  }

  // --------------------------------------------------
  // NOTIFICATIONS
  // --------------------------------------------------

  CollectionReference<Map<String, dynamic>> _notifications(String userId) {
    return _user(userId).collection('notifications');
  }

  // Save a notification in Firestore.
  Future<String> saveNotification({
    required String userId,
    required String title,
    required String message,
    String type = 'general',
    String relatedTripId = '',
  }) async {
    final document = _notifications(userId).doc();

    await document.set({
      'title': title,
      'message': message,
      'type': type,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
      'relatedTripId': relatedTripId,
    });

    return document.id;
  }

  // Get a user's notifications in real time.
  Stream<List<Map<String, dynamic>>> getNotifications(String userId) {
    return _notifications(userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((document) {
            return {'id': document.id, ...document.data()};
          }).toList();
        });
  }

  // Mark one notification as read.
  Future<void> markNotificationAsRead({
    required String userId,
    required String notificationId,
  }) async {
    await _notifications(userId).doc(notificationId).update({'isRead': true});
  }

  // Mark all notifications as read.
  Future<void> markAllNotificationsAsRead(String userId) async {
    final snapshot = await _notifications(userId)
        .where('isRead', isEqualTo: false)
        .get();

    for (var i = 0; i < snapshot.docs.length; i += 500) {
      final batch = _firestore.batch();
      final end = (i + 500 < snapshot.docs.length)
          ? i + 500
          : snapshot.docs.length;

      for (final document in snapshot.docs.sublist(i, end)) {
        batch.update(document.reference, {'isRead': true});
      }

      await batch.commit();
    }
  }

  // Count unread notifications.
  Stream<int> getUnreadNotificationCount(String userId) {
    return _notifications(userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // Delete a notification.
  Future<void> deleteNotification({
    required String userId,
    required String notificationId,
  }) async {
    await _notifications(userId).doc(notificationId).delete();
  }

  // --------------------------------------------------
  // FIREBASE CLOUD MESSAGING DEVICE REGISTRATIONS
  // --------------------------------------------------

  CollectionReference<Map<String, dynamic>> _fcmInstallations(String userId) {
    return _user(userId).collection('fcmInstallations');
  }

  // Save or update a Firebase Messaging Installation ID.
  Future<void> saveFcmInstallation({
    required String userId,
    required String installationId,
    required String platform,
  }) async {
    final id = installationId.trim();
    final devicePlatform = platform.trim().toLowerCase();

    if (id.isEmpty) {
      throw ArgumentError('Installation ID cannot be empty.');
    }

    if (devicePlatform != 'android' && devicePlatform != 'web') {
      throw ArgumentError('Platform must be android or web.');
    }

    await _fcmInstallations(userId).doc(id).set({
      'installationId': id,
      'platform': devicePlatform,
      'updatedAt': FieldValue.serverTimestamp(),
      'enabled': true,
    });
  }

  // Disable a registered device without deleting its record.
  Future<void> disableFcmInstallation({
    required String userId,
    required String installationId,
    required String platform,
  }) async {
    final id = installationId.trim();
    final devicePlatform = platform.trim().toLowerCase();

    if (id.isEmpty) {
      throw ArgumentError('Installation ID cannot be empty.');
    }

    if (devicePlatform != 'android' && devicePlatform != 'web') {
      throw ArgumentError('Platform must be android or web.');
    }

    await _fcmInstallations(userId).doc(id).update({
      'installationId': id,
      'platform': devicePlatform,
      'updatedAt': FieldValue.serverTimestamp(),
      'enabled': false,
    });
  }
}
