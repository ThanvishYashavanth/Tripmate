class DestinationModel {
  const DestinationModel({
    required this.id,
    required this.name,
    required this.country,
    required this.description,
    this.state = '',
    this.imageUrl = '',
    this.category = 'Other',
    this.rating = 0,
    this.reviewCount = 0,
    this.latitude,
    this.longitude,
    this.tags = const [],
  });

  final String id;
  final String name;
  final String country;
  final String description;
  final String state;
  final String imageUrl;
  final String category;
  final double rating;
  final int reviewCount;
  final double? latitude;
  final double? longitude;
  final List<String> tags;

  factory DestinationModel.fromMap(
    Map<String, dynamic> map,
    String documentId,
  ) {
    return DestinationModel(
      id: documentId,
      name: map['name'] as String? ?? '',
      country: map['country'] as String? ?? '',
      description: map['description'] as String? ?? '',
      state: map['state'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      category: map['category'] as String? ?? 'Other',
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      tags: List<String>.from(map['tags'] as List? ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'country': country,
      'description': description,
      'state': state,
      'imageUrl': imageUrl,
      'category': category,
      'rating': rating,
      'reviewCount': reviewCount,
      'latitude': latitude,
      'longitude': longitude,
      'tags': tags,
    };
  }
}
