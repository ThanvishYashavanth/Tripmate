import 'package:flutter_test/flutter_test.dart';
import 'package:tripmate/models/expense_model.dart';
import 'package:tripmate/models/trip_model.dart';

void main() {
  group('TripModel', () {
    test('serializes trip details and supports older records', () {
      final start = DateTime(2027, 1, 10, 9);
      final end = DateTime(2027, 1, 12);
      final created = DateTime(2026, 11, 4);
      final trip = TripModel(
        id: 'trip-1',
        userId: 'user-1',
        title: 'Coorg weekend',
        startDate: start,
        endDate: end,
        createdAt: created,
        departureHour: 8,
        departureMinute: 30,
        transportMode: 'Car',
      );

      final restored = TripModel.fromMap(trip.toMap(), 'trip-1');

      expect(restored.title, 'Coorg weekend');
      expect(restored.durationInDays, 3);
      expect(restored.departureHour, 8);
      expect(restored.departureMinute, 30);
      expect(restored.transportMode, 'Car');

      final olderRecord = TripModel.fromMap({
        'userId': 'user-1',
        'title': 'Older trip',
        'startDate': start,
        'endDate': end,
        'createdAt': created,
      }, 'older-trip');
      expect(olderRecord.departureHour, 9);
      expect(olderRecord.departureMinute, 0);
      expect(olderRecord.transportMode, 'Not specified');
    });
  });

  group('ExpenseModel', () {
    test('serializes expense amounts and categories', () {
      final date = DateTime(2026, 11, 4);
      final expense = ExpenseModel(
        id: 'expense-1',
        tripId: 'trip-1',
        userId: 'user-1',
        title: 'Lunch',
        amount: 450.50,
        category: 'Food',
        date: date,
      );

      final restored = ExpenseModel.fromMap(expense.toMap(), 'expense-1');
      expect(restored.amount, 450.50);
      expect(restored.category, 'Food');
      expect(restored.currencyCode, 'INR');
    });
  });
}
