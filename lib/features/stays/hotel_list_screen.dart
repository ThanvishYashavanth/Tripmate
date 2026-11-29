import 'package:flutter/material.dart';

import 'package:tripmate/core/routing/route_names.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/models/destination_model.dart';
import 'package:tripmate/models/hotel_model.dart';
import 'package:tripmate/services/places_service.dart';

class HotelListScreen extends StatefulWidget {
  const HotelListScreen({this.initialDestinationId, super.key});

  final String? initialDestinationId;

  @override
  State<HotelListScreen> createState() => _HotelListScreenState();
}

class _HotelListScreenState extends State<HotelListScreen> {
  final PlacesService _placesService = PlacesService();

  late Future<List<HotelModel>> _hotelsFuture;
  late Future<List<DestinationModel>> _destinationsFuture;

  String _selectedDestinationId = '';

  @override
  void initState() {
    super.initState();

    _selectedDestinationId = widget.initialDestinationId ?? '';

    _loadData();
  }

  void _loadData() {
    _hotelsFuture = _placesService.getHotels();
    _destinationsFuture = _placesService.getDestinations();

    // FUTURE IMPLEMENTATION:
    // Load approved hotel listings submitted by vendors from Firestore.
    // Keep existing demo hotel data available as fallback data.
    //
    // Future<List<HotelModel>> getHotelsWithVendorListings() async {
    //   final demoHotels = await _placesService.getHotels();
    //   final vendorHotels =
    //       await VendorListingsService().getApprovedHotels();
    //
    //   return [...demoHotels, ...vendorHotels];
    // }

    // Validate the initial destination after loading.
    _destinationsFuture.then(
      (destinations) {
        if (!mounted) return;

        final destinationExists = destinations.any(
          (destination) => destination.id == _selectedDestinationId,
        );

        if (!destinationExists && _selectedDestinationId.isNotEmpty) {
          setState(() {
            _selectedDestinationId = '';
          });
        }
      },
      onError: (Object error) {
        // FutureBuilder handles the loading error.
      },
    );
  }

  Future<void> _refreshHotels() async {
    late Future<List<HotelModel>> future;

    setState(() {
      future = _placesService.getHotels();
      _hotelsFuture = future;
    });

    try {
      await future;
    } catch (_) {
      // FutureBuilder displays the error state.
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 800;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F8),
      appBar: AppBar(
        title: const Text('Find a Stay'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh hotels',
            onPressed: _refreshHotels,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: RefreshIndicator(
            onRefresh: _refreshHotels,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(isDesktop ? 32 : 18),
              children: [
                _buildHeader(isDesktop),
                const SizedBox(height: 24),
                _buildDestinationFilter(),
                const SizedBox(height: 24),
                _buildHotelResults(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // HEADER
  // ================================================================

  Widget _buildHeader(bool isDesktop) {
    return Container(
      padding: EdgeInsets.all(isDesktop ? 28 : 22),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.hotel_rounded, color: Colors.white, size: 36),
          const SizedBox(height: 16),
          Text(
            'Find your place to stay',
            style: TextStyle(
              color: Colors.white,
              fontSize: isDesktop ? 28 : 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Explore sample accommodation listings for your trip.',
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'DEMO LISTINGS',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 11,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // DESTINATION FILTER
  // ================================================================

  Widget _buildDestinationFilter() {
    return FutureBuilder<List<DestinationModel>>(
      future: _destinationsFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorMessage(
            'Could not load destinations. Please try again.',
          );
        }

        if (!snapshot.hasData) {
          return const LinearProgressIndicator();
        }

        final destinations = snapshot.data!;

        final destinationExists = destinations.any(
          (destination) => destination.id == _selectedDestinationId,
        );

        final dropdownValue = destinationExists ? _selectedDestinationId : '';

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: dropdownValue,
              isExpanded: true,
              borderRadius: BorderRadius.circular(14),
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              items: [
                const DropdownMenuItem<String>(
                  value: '',
                  child: Text('All destinations'),
                ),
                ...destinations.map((destination) {
                  return DropdownMenuItem<String>(
                    value: destination.id,
                    child: Text(
                      destination.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }),
              ],
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _selectedDestinationId = value;
                });
              },
            ),
          ),
        );
      },
    );
  }

  // ================================================================
  // HOTEL RESULTS
  // ================================================================

  Widget _buildHotelResults() {
    return FutureBuilder<List<HotelModel>>(
      future: _hotelsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return _buildErrorMessage(
            'Could not load hotel listings. Please try again.',
          );
        }

        final hotels = snapshot.data ?? <HotelModel>[];

        final filteredHotels = hotels.where((hotel) {
          if (_selectedDestinationId.isEmpty) {
            return true;
          }

          return hotel.destinationId == _selectedDestinationId;
        }).toList();

        if (filteredHotels.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.hotel_outlined,
                  size: 48,
                  color: AppColors.textSecondary,
                ),
                SizedBox(height: 12),
                Text(
                  'No stays listed for this destination yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${filteredHotels.length} sample '
              '${filteredHotels.length == 1 ? 'stay' : 'stays'}',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            ...filteredHotels.map(_buildHotelCard),

            const SizedBox(height: 12),

            const Text(
              'Prices and ratings are sample data. Contact and booking '
              'details will need to be provided before a stay can be booked.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),

            /*
            FUTURE IMPLEMENTATION:
            - Replace sample prices with verified hotel prices.
            - Add actual booking availability.
            - Display hotel contact information.
            - Connect approved vendor hotel listings.

            if (hotel.bookingUrl != null) {
              // Open the hotel's actual booking page.
            }

            if (hotel.contactNumber != null) {
              // Add a call or contact action.
            }
            */
          ],
        );
      },
    );
  }

  // ================================================================
  // HOTEL CARD
  // ================================================================

  Widget _buildHotelCard(HotelModel hotel) {
    return InkWell(
      onTap: () {
        Navigator.pushNamed(context, RouteNames.hotelDetails, arguments: hotel);
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HOTEL IMAGE
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: double.infinity,
                height: 190,
                child: _buildHotelImage(hotel.imageUrl),
              ),
            ),

            const SizedBox(height: 16),

            // HOTEL NAME
            Text(
              hotel.name,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 8),

            // HOTEL ADDRESS
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    hotel.address,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // DESCRIPTION
            Text(
              hotel.description,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 18),

            // RATING AND PRICE
            Row(
              children: [
                const Icon(
                  Icons.star_rounded,
                  color: AppColors.accent,
                  size: 22,
                ),
                const SizedBox(width: 5),
                Text(
                  hotel.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${(hotel.pricePerNight ?? 0).toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'per night · sample price',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),

            // VIEW DETAILS
            Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View hotel details',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(Icons.arrow_forward, size: 17, color: AppColors.primary),
                ],
              ),
            ),

            /*
            FUTURE IMPLEMENTATION:
            - Display verified hotel photos.
            - Add hotel location using flutter_map.
            - Display customer reviews.
            - Integrate actual booking availability.
            - Load approved vendor hotel listings.
            */
          ],
        ),
      ),
    );
  }

  // ================================================================
  // HOTEL IMAGE HANDLING
  // ================================================================

  Widget _buildHotelImage(String imageUrl) {
    final path = imageUrl.trim();

    Widget placeholder() {
      return Container(
        color: AppColors.primary.withValues(alpha: 0.08),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.hotel_rounded,
              size: 48,
              color: AppColors.primary.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 8),
            Text(
              'Hotel photo',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (path.isEmpty) {
      return placeholder();
    }

    // LOCAL ASSET IMAGE
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        width: double.infinity,
        height: 190,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return placeholder();
        },
      );
    }

    // NETWORK IMAGE
    if (path.startsWith('https://') || path.startsWith('http://')) {
      return Image.network(
        path,
        width: double.infinity,
        height: 190,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) {
            return child;
          }

          return Container(
            color: AppColors.primary.withValues(alpha: 0.06),
            alignment: Alignment.center,
            child: const CircularProgressIndicator(),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return placeholder();
        },
      );
    }

    return placeholder();
  }

  // ================================================================
  // ERROR MESSAGE
  // ================================================================

  Widget _buildErrorMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 40,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }
}
