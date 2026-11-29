import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tripmate/data/demo_places_data.dart';
import 'package:tripmate/models/destination_model.dart';
import 'package:tripmate/models/hotel_model.dart';
import 'package:tripmate/models/restaurant_model.dart';

class PlacesService {
  PlacesService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  // Read a collection from Firestore.
  // If Firestore is empty or unavailable, existing demo data remains usable.
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _readDocuments(
    String collectionName,
  ) async {
    try {
      final snapshot = await _firestore.collection(collectionName).get();
      return snapshot.docs;
    } catch (_) {
      return <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    }
  }

  // Return Firestore destinations, or demo destinations when none are available.
  Future<List<DestinationModel>> getDestinations() async {
    final documents = await _readDocuments('destinations');

    if (documents.isEmpty) {
      return List.unmodifiable(DemoPlacesData.destinations);
    }

    return documents.map((document) {
      return DestinationModel.fromMap(document.data(), document.id);
    }).toList();
  }

  // Find a destination by its document ID.
  Future<DestinationModel?> getDestinationById(String destinationId) async {
    try {
      final document = await _firestore
          .collection('destinations')
          .doc(destinationId)
          .get();

      final data = document.data();

      if (document.exists && data != null) {
        return DestinationModel.fromMap(data, document.id);
      }
    } catch (_) {
      // Fall back to the existing demo destinations.
    }

    for (final destination in DemoPlacesData.destinations) {
      if (destination.id == destinationId) {
        return destination;
      }
    }

    return null;
  }

  // Search destinations by name, state, or tag.
  Future<List<DestinationModel>> searchDestinations(String query) async {
    final destinations = await getDestinations();
    final normalizedQuery = query.trim().toLowerCase();

    if (normalizedQuery.isEmpty) {
      return destinations;
    }

    return destinations.where((destination) {
      final matchesName = destination.name.toLowerCase().contains(
        normalizedQuery,
      );

      final matchesState = destination.state.toLowerCase().contains(
        normalizedQuery,
      );

      final matchesCountry = destination.country.toLowerCase().contains(
        normalizedQuery,
      );

      final matchesTag = destination.tags.any((tag) {
        return tag.toLowerCase().contains(normalizedQuery);
      });

      return matchesName || matchesState || matchesCountry || matchesTag;
    }).toList();
  }

  // Return Firestore hotels, optionally filtered by destination.
  Future<List<HotelModel>> getHotels({String? destinationId}) async {
    final documents = await _readDocuments('hotels');

    if (documents.isEmpty) {
      if (destinationId == null || destinationId.isEmpty) {
        return List.unmodifiable(DemoPlacesData.hotels);
      }

      return DemoPlacesData.hotels.where((hotel) {
        return hotel.destinationId == destinationId;
      }).toList();
    }

    final hotels = documents.map((document) {
      return HotelModel.fromMap(document.data(), document.id);
    }).toList();

    if (destinationId == null || destinationId.isEmpty) {
      return hotels;
    }

    return hotels.where((hotel) {
      return hotel.destinationId == destinationId;
    }).toList();
  }

  // Find a hotel by its document ID.
  Future<HotelModel?> getHotelById(String hotelId) async {
    try {
      final document = await _firestore.collection('hotels').doc(hotelId).get();

      final data = document.data();

      if (document.exists && data != null) {
        return HotelModel.fromMap(data, document.id);
      }
    } catch (_) {
      // Fall back to the existing demo hotels.
    }

    for (final hotel in DemoPlacesData.hotels) {
      if (hotel.id == hotelId) {
        return hotel;
      }
    }

    return null;
  }

  // Return Firestore restaurants, optionally filtered by destination.
  Future<List<RestaurantModel>> getRestaurants({String? destinationId}) async {
    final documents = await _readDocuments('restaurants');

    if (documents.isEmpty) {
      if (destinationId == null || destinationId.isEmpty) {
        return List.unmodifiable(DemoPlacesData.restaurants);
      }

      return DemoPlacesData.restaurants.where((restaurant) {
        return restaurant.destinationId == destinationId;
      }).toList();
    }

    final restaurants = documents.map((document) {
      return RestaurantModel.fromMap(document.data(), document.id);
    }).toList();

    if (destinationId == null || destinationId.isEmpty) {
      return restaurants;
    }

    return restaurants.where((restaurant) {
      return restaurant.destinationId == destinationId;
    }).toList();
  }

  // Find a restaurant by its document ID.
  Future<RestaurantModel?> getRestaurantById(String restaurantId) async {
    try {
      final document = await _firestore
          .collection('restaurants')
          .doc(restaurantId)
          .get();

      final data = document.data();

      if (document.exists && data != null) {
        return RestaurantModel.fromMap(data, document.id);
      }
    } catch (_) {
      // Fall back to the existing demo restaurants.
    }

    for (final restaurant in DemoPlacesData.restaurants) {
      if (restaurant.id == restaurantId) {
        return restaurant;
      }
    }

    return null;
  }
}
