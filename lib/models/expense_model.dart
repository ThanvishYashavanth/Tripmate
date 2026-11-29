class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.tripId,
    required this.userId,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    this.notes = '',
    this.currencyCode = 'INR',
  });

  final String id;
  final String tripId;
  final String userId;
  final String title;
  final double amount;
  final String category;
  final DateTime date;
  final String notes;
  final String currencyCode;

  factory ExpenseModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ExpenseModel(
      id: documentId,
      tripId: map['tripId'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      category: map['category'] as String? ?? 'Other',
      date: _readExpenseDate(map['date']),
      notes: map['notes'] as String? ?? '',
      currencyCode: map['currencyCode'] as String? ?? 'INR',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'tripId': tripId,
      'userId': userId,
      'title': title,
      'amount': amount,
      'category': category,
      'date': date,
      'notes': notes,
      'currencyCode': currencyCode,
    };
  }
}

DateTime _readExpenseDate(dynamic value) {
  if (value is DateTime) {
    return value;
  }

  if (value != null) {
    try {
      final dynamic timestamp = value;
      return timestamp.toDate() as DateTime;
    } catch (_) {
      final parsed = DateTime.tryParse(value.toString());

      if (parsed != null) {
        return parsed;
      }
    }
  }

  return DateTime.fromMillisecondsSinceEpoch(0);
}
