import 'package:flutter/material.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/features/dining/restaurant_details_screen.dart';
import 'package:tripmate/models/restaurant_model.dart';
import 'package:tripmate/services/places_service.dart';

class DiningScreen extends StatefulWidget {
  const DiningScreen({super.key});

  @override
  State<DiningScreen> createState() => _DiningScreenState();
}

class _DiningScreenState extends State<DiningScreen> {
  final PlacesService _placesService = PlacesService();
  final TextEditingController _searchController = TextEditingController();

  late Future<List<RestaurantModel>> _restaurantsFuture;

  String _searchQuery = '';
  String _selectedCuisine = 'All';

  @override
  void initState() {
    super.initState();
    _loadRestaurants();
  }

  void _loadRestaurants() {
    // ACTIVE ASSIGNMENT IMPLEMENTATION:
    // Load demo restaurants and Firestore restaurant data
    // through the existing PlacesService.
    _restaurantsFuture = _placesService.getRestaurants();

    /*
    ================================================================
    FUTURE IMPLEMENTATION: VENDOR-POSTED DINING LISTINGS
    ================================================================

    When the vendor listing feature is ready, connect this screen
    to the confirmed vendor listing schema and approval workflow.

    Example approach:

    Future<List<RestaurantModel>>
        getPublishedVendorRestaurants() async {
      try {
        final snapshot = await _firestore
            .collection('vendor_listings')
            .where('category', isEqualTo: 'restaurant')
            .where('status', isEqualTo: 'approved')
            .get();

        final vendorRestaurants = snapshot.docs.map((document) {
          final data = document.data();

          return RestaurantModel.fromMap({
            ...data,
            'id': document.id,
          });
        }).toList();

        if (vendorRestaurants.isNotEmpty) {
          return vendorRestaurants;
        }

        return DemoPlacesData.restaurants;
      } catch (error) {
        return DemoPlacesData.restaurants;
      }
    }

    The model may require fields such as:
    name, destinationId, description, address, imageUrl,
    phoneNumber, websiteUrl, cuisine, priceRange, rating,
    reviewCount, latitude, and longitude.

    Only approved listings should be visible to customers.
    Verify collection and field names against the existing
    vendor and admin implementation before implementing this.

    ================================================================
    */
  }

  Future<void> _refreshRestaurants() async {
    final future = _placesService.getRestaurants();

    setState(() {
      _restaurantsFuture = future;
    });

    try {
      await future;
    } catch (_) {
      // FutureBuilder handles the error state.
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<RestaurantModel> _filterRestaurants(
    List<RestaurantModel> restaurants,
    String selectedCuisine,
  ) {
    final query = _searchQuery.trim().toLowerCase();

    return restaurants.where((restaurant) {
      final matchesSearch =
          query.isEmpty ||
          restaurant.name.toLowerCase().contains(query) ||
          restaurant.cuisine.toLowerCase().contains(query) ||
          restaurant.address.toLowerCase().contains(query) ||
          restaurant.destinationId.toLowerCase().contains(query) ||
          restaurant.description.toLowerCase().contains(query);

      final matchesCuisine =
          selectedCuisine == 'All' ||
          restaurant.cuisine.trim().toLowerCase() ==
              selectedCuisine.trim().toLowerCase();

      return matchesSearch && matchesCuisine;
    }).toList();
  }

  List<String> _getCuisines(List<RestaurantModel> restaurants) {
    final cuisines = restaurants
        .map((restaurant) => restaurant.cuisine.trim())
        .where((cuisine) => cuisine.isNotEmpty)
        .toSet()
        .toList();

    cuisines.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return ['All', ...cuisines];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshRestaurants,
          child: FutureBuilder<List<RestaurantModel>>(
            future: _restaurantsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return _buildErrorState();
              }

              final restaurants = snapshot.data ?? <RestaurantModel>[];

              final cuisines = _getCuisines(restaurants);

              final selectedCuisine = cuisines.contains(_selectedCuisine)
                  ? _selectedCuisine
                  : 'All';

              final filteredRestaurants = _filterRestaurants(
                restaurants,
                selectedCuisine,
              );

              return LayoutBuilder(
                builder: (context, constraints) {
                  final isWideScreen = constraints.maxWidth >= 850;
                  final horizontalPadding = isWideScreen ? 36.0 : 20.0;

                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 20,
                    ),
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 24),

                      _buildSearchBar(),
                      const SizedBox(height: 24),

                      _buildSectionHeading(
                        title: 'Explore local dining',
                        subtitle: 'Find restaurants and discover new flavours.',
                      ),
                      const SizedBox(height: 16),

                      _buildCuisineFilters(cuisines, selectedCuisine),
                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Restaurants',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            '${filteredRestaurants.length} found',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      if (restaurants.isEmpty)
                        _buildEmptyState(
                          icon: Icons.restaurant_menu,
                          title: 'No restaurants yet',
                          message:
                              'Restaurant listings will appear here '
                              'when demo or Firestore data is available.',
                        )
                      else if (filteredRestaurants.isEmpty)
                        _buildEmptyState(
                          icon: Icons.search_off,
                          title: 'No matching restaurants',
                          message:
                              'Try another search term or select '
                              'a different cuisine.',
                        )
                      else
                        _buildRestaurantGrid(
                          filteredRestaurants,
                          constraints.maxWidth,
                        ),

                      const SizedBox(height: 24),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final canGoBack = Navigator.of(context).canPop();

    return Row(
      children: [
        if (canGoBack) ...[
          IconButton(
            tooltip: 'Back',
            onPressed: () {
              Navigator.of(context).maybePop();
            },
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 4),
        ],
        Container(
          height: 54,
          width: 54,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(Icons.restaurant, color: AppColors.primary, size: 29),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dining',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Good food makes every trip better.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Refresh restaurants',
          onPressed: _refreshRestaurants,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'Search restaurants, cuisine or location',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();

                  setState(() {
                    _searchQuery = '';
                  });
                },
                icon: const Icon(Icons.close),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildSectionHeading({
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: TextStyle(color: Colors.grey.shade600, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildCuisineFilters(List<String> cuisines, String selectedCuisine) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cuisines.length,
        separatorBuilder: (context, index) {
          return const SizedBox(width: 8);
        },
        itemBuilder: (context, index) {
          final cuisine = cuisines[index];
          final isSelected = cuisine == selectedCuisine;

          return ChoiceChip(
            label: Text(cuisine),
            selected: isSelected,
            showCheckmark: false,
            onSelected: (_) {
              setState(() {
                _selectedCuisine = cuisine;
              });
            },
            selectedColor: AppColors.primary,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: isSelected ? Colors.white : null,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
            side: BorderSide(
              color: isSelected
                  ? AppColors.primary
                  : Colors.grey.withValues(alpha: 0.3),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRestaurantGrid(
    List<RestaurantModel> restaurants,
    double availableWidth,
  ) {
    int crossAxisCount = 1;

    if (availableWidth >= 1100) {
      crossAxisCount = 3;
    } else if (availableWidth >= 650) {
      crossAxisCount = 2;
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: restaurants.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 18,
        mainAxisSpacing: 18,
        mainAxisExtent: 340,
      ),
      itemBuilder: (context, index) {
        return _buildRestaurantCard(restaurants[index]);
      },
    );
  }

  Widget _buildRestaurantCard(RestaurantModel restaurant) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) {
                return RestaurantDetailsScreen(restaurant: restaurant);
              },
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 165,
              width: double.infinity,
              child: _buildRestaurantImage(restaurant.imageUrl),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            restaurant.name.trim().isNotEmpty
                                ? restaurant.name
                                : 'Restaurant',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (restaurant.rating > 0) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.star, color: Colors.amber, size: 18),
                          const SizedBox(width: 3),
                          Text(
                            restaurant.rating.toStringAsFixed(1),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 7),

                    Row(
                      children: [
                        Icon(
                          Icons.restaurant_menu,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            restaurant.cuisine.trim().isNotEmpty
                                ? restaurant.cuisine
                                : 'Cuisine not specified',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                        ),
                        if (restaurant.priceRange.trim().isNotEmpty)
                          Text(
                            restaurant.priceRange,
                            style: TextStyle(
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 7),

                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            restaurant.address.trim().isNotEmpty
                                ? restaurant.address
                                : restaurant.destinationId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Spacer(),

                    Row(
                      children: [
                        if (restaurant.reviewCount > 0)
                          Expanded(
                            child: Text(
                              '${restaurant.reviewCount} reviews',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        Text(
                          'View details',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRestaurantImage(String imageUrl) {
    final trimmedImageUrl = imageUrl.trim();

    if (trimmedImageUrl.startsWith('assets/')) {
      return Image.asset(
        trimmedImageUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildImagePlaceholder();
        },
      );
    }

    if (trimmedImageUrl.startsWith('https://') ||
        trimmedImageUrl.startsWith('http://')) {
      return Image.network(
        trimmedImageUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildImagePlaceholder();
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }

          return Container(
            color: Colors.grey.shade100,
            child: const Center(child: CircularProgressIndicator()),
          );
        },
      );
    }

    return _buildImagePlaceholder();
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.08),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant,
            size: 42,
            color: AppColors.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 8),
          Text(
            'Restaurant photo',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 58, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 54),
            const SizedBox(height: 16),
            const Text(
              'Could not load restaurants',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Check your connection and try again.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _refreshRestaurants,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
