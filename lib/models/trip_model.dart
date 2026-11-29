class TripModel {
  const TripModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    this.description = '',
    this.destinationIds = const [],
    this.status = 'planned',
    this.departureHour = 9,
    this.departureMinute = 0,
    this.transportMode = 'Not specified',
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdAt;
  final List<String> destinationIds;
  final String status;
  final int departureHour;
  final int departureMinute;
  final String transportMode;

  bool get isCompleted {
    return status == 'completed';
  }

  bool get isCancelled {
    return status == 'cancelled';
  }

  int get durationInDays {
    return endDate.difference(startDate).inDays + 1;
  }

  factory TripModel.fromMap(Map<String, dynamic> map, String documentId) {
    return TripModel(
      id: documentId,
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      startDate: _readDate(map['startDate']),
      endDate: _readDate(map['endDate']),
      createdAt: _readDate(map['createdAt']),
      destinationIds: List<String>.from(map['destinationIds'] as List? ?? []),
      status: map['status'] as String? ?? 'planned',
      departureHour: (map['departureHour'] as num?)?.toInt() ?? 9,
      departureMinute: (map['departureMinute'] as num?)?.toInt() ?? 0,
      transportMode: map['transportMode'] as String? ?? 'Not specified',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'startDate': startDate,
      'endDate': endDate,
      'createdAt': createdAt,
      'destinationIds': destinationIds,
      'status': status,
      'departureHour': departureHour,
      'departureMinute': departureMinute,
      'transportMode': transportMode,
    };
  }
}

DateTime _readDate(dynamic value) {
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
