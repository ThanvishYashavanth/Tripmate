class TripStopModel {
  const TripStopModel({
    required this.id,
    required this.tripId,
    required this.title,
    required this.visitDate,
    this.placeId = '',
    this.placeType = 'destination',
    this.notes = '',
    this.order = 0,
    this.isVisited = false,
    this.visitedAt,
    this.latitude,
    this.longitude,
    this.visitMethod,
  });

  final String id;
  final String tripId;
  final String title;
  final String placeId;
  final String placeType;
  final String notes;
  final DateTime visitDate;
  final int order;
  final bool isVisited;
  final DateTime? visitedAt;

  final double? latitude;
  final double? longitude;
  final String? visitMethod;

  bool get hasCoordinates => latitude != null && longitude != null;

  factory TripStopModel.fromMap(Map<String, dynamic> map, String documentId) {
    return TripStopModel(
      id: documentId,
      tripId: map['tripId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      placeId: map['placeId'] as String? ?? '',
      placeType: map['placeType'] as String? ?? 'destination',
      notes: map['notes'] as String? ?? '',
      visitDate: _readStopDate(map['visitDate']),
      order: (map['order'] as num?)?.toInt() ?? 0,
      isVisited: map['isVisited'] as bool? ?? false,
      visitedAt: _readOptionalStopDate(map['visitedAt']),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      visitMethod: map['visitMethod'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'tripId': tripId,
      'title': title,
      'placeId': placeId,
      'placeType': placeType,
      'notes': notes,
      'visitDate': visitDate,
      'order': order,
      'isVisited': isVisited,
      'visitedAt': visitedAt,
      'latitude': latitude,
      'longitude': longitude,
      'visitMethod': visitMethod,
    };
  }

  TripStopModel copyWith({
    String? title,
    String? notes,
    DateTime? visitDate,
    int? order,
    bool? isVisited,
    DateTime? visitedAt,
    bool clearVisitedAt = false,
    String? visitMethod,
    bool clearVisitMethod = false,
    double? latitude,
    double? longitude,
  }) {
    return TripStopModel(
      id: id,
      tripId: tripId,
      title: title ?? this.title,
      placeId: placeId,
      placeType: placeType,
      notes: notes ?? this.notes,
      visitDate: visitDate ?? this.visitDate,
      order: order ?? this.order,
      isVisited: isVisited ?? this.isVisited,
      visitedAt: clearVisitedAt ? null : visitedAt ?? this.visitedAt,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      visitMethod: clearVisitMethod ? null : visitMethod ?? this.visitMethod,
    );
  }
}

DateTime _readStopDate(dynamic value) {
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

DateTime? _readOptionalStopDate(dynamic value) {
  if (value == null) {
    return null;
  }

  if (value is DateTime) {
    return value;
  }

  try {
    final dynamic timestamp = value;
    return timestamp.toDate() as DateTime;
  } catch (_) {
    return DateTime.tryParse(value.toString());
  }
}
