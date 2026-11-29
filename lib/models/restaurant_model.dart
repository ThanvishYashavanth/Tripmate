class RestaurantModel {
  const RestaurantModel({
    required this.id,
    required this.name,
    required this.destinationId,
    this.description = '',
    this.address = '',
    this.imageUrl = '',
    this.phoneNumber = '',
    this.websiteUrl = '',
    this.cuisine = 'Other',
    this.priceRange = '',
    this.rating = 0,
    this.reviewCount = 0,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String destinationId;
  final String description;
  final String address;
  final String imageUrl;
  final String phoneNumber;
  final String websiteUrl;
  final String cuisine;
  final String priceRange;
  final double rating;
  final int reviewCount;
  final double? latitude;
  final double? longitude;

  factory RestaurantModel.fromMap(Map<String, dynamic> map, String documentId) {
    return RestaurantModel(
      id: documentId,
      name: map['name'] as String? ?? '',
      destinationId: map['destinationId'] as String? ?? '',
      description: map['description'] as String? ?? '',
      address: map['address'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      phoneNumber: map['phoneNumber'] as String? ?? '',
      websiteUrl: map['websiteUrl'] as String? ?? '',
      cuisine: map['cuisine'] as String? ?? 'Other',
      priceRange: map['priceRange'] as String? ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'destinationId': destinationId,
      'description': description,
      'address': address,
      'imageUrl': imageUrl,
      'phoneNumber': phoneNumber,
      'websiteUrl': websiteUrl,
      'cuisine': cuisine,
      'priceRange': priceRange,
      'rating': rating,
      'reviewCount': reviewCount,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
