class HotelModel {
  const HotelModel({
    required this.id,
    required this.name,
    required this.destinationId,
    this.description = '',
    this.address = '',
    this.imageUrl = '',
    this.phoneNumber = '',
    this.bookingUrl = '',
    this.websiteUrl = '',
    this.pricePerNight,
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
  final String bookingUrl;
  final String websiteUrl;
  final double? pricePerNight;
  final double rating;
  final int reviewCount;
  final double? latitude;
  final double? longitude;

  factory HotelModel.fromMap(Map<String, dynamic> map, String documentId) {
    return HotelModel(
      id: documentId,
      name: map['name'] as String? ?? '',
      destinationId: map['destinationId'] as String? ?? '',
      description: map['description'] as String? ?? '',
      address: map['address'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      phoneNumber: map['phoneNumber'] as String? ?? '',
      bookingUrl: map['bookingUrl'] as String? ?? '',
      websiteUrl: map['websiteUrl'] as String? ?? '',
      pricePerNight: (map['pricePerNight'] as num?)?.toDouble(),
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
      'bookingUrl': bookingUrl,
      'websiteUrl': websiteUrl,
      'pricePerNight': pricePerNight,
      'rating': rating,
      'reviewCount': reviewCount,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
