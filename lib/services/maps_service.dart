class MapsService {
  MapsService._();

  static bool hasValidCoordinates({
    required double? latitude,
    required double? longitude,
  }) {
    if (latitude == null || longitude == null) {
      return false;
    }

    if (latitude < -90 || latitude > 90) {
      return false;
    }

    if (longitude < -180 || longitude > 180) {
      return false;
    }

    return true;
  }

  static Uri searchPlace(String placeName) {
    return Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': placeName,
    });
  }

  static Uri openCoordinates({
    required double latitude,
    required double longitude,
  }) {
    if (!hasValidCoordinates(latitude: latitude, longitude: longitude)) {
      throw ArgumentError('Valid latitude and longitude are required.');
    }

    return Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$latitude,$longitude',
    });
  }

  static Uri getDirections({
    required double destinationLatitude,
    required double destinationLongitude,
    double? originLatitude,
    double? originLongitude,
  }) {
    if (!hasValidCoordinates(
      latitude: destinationLatitude,
      longitude: destinationLongitude,
    )) {
      throw ArgumentError('Valid destination coordinates are required.');
    }

    final queryParameters = <String, String>{
      'api': '1',
      'destination': '$destinationLatitude,$destinationLongitude',
      'travelmode': 'driving',
    };

    final hasOriginLatitude = originLatitude != null;
    final hasOriginLongitude = originLongitude != null;

    if (hasOriginLatitude != hasOriginLongitude) {
      throw ArgumentError('Both origin coordinates must be provided together.');
    }

    if (hasOriginLatitude && hasOriginLongitude) {
      if (!hasValidCoordinates(
        latitude: originLatitude,
        longitude: originLongitude,
      )) {
        throw ArgumentError('Valid origin coordinates are required.');
      }

      queryParameters['origin'] = '$originLatitude,$originLongitude';
    }

    return Uri.https('www.google.com', '/maps/dir/', queryParameters);
  }
}
