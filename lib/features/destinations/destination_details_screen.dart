import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/models/destination_model.dart';

class DestinationDetailsScreen extends StatelessWidget {
  const DestinationDetailsScreen({required this.destination, super.key});

  final DestinationModel destination;

  bool get _hasValidCoordinates {
    final latitude = destination.latitude;
    final longitude = destination.longitude;

    if (latitude == null || longitude == null) {
      return false;
    }

    if (!latitude.isFinite || !longitude.isFinite) {
      return false;
    }

    return latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 800;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F8),
      appBar: AppBar(
        title: const Text('Destination Details'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: false,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: ListView(
            padding: EdgeInsets.all(isDesktop ? 32 : 18),
            children: [
              _buildDestinationImage(),
              const SizedBox(height: 24),

              _buildDestinationHeading(),
              const SizedBox(height: 22),

              _buildRatingCard(isDesktop),
              const SizedBox(height: 28),

              _buildDescriptionSection(),
              const SizedBox(height: 28),

              _buildTagsSection(),

              if (_hasValidCoordinates) ...[
                const SizedBox(height: 30),
                _buildMapSection(context),
              ],

              const SizedBox(height: 32),
              _buildActionButton(context),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // Destination image supports both local assets and network URLs.
  Widget _buildDestinationImage() {
    final imagePath = destination.imageUrl.trim();

    Widget image;

    if (imagePath.startsWith('assets/')) {
      image = Image.asset(
        imagePath,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildImagePlaceholder();
        },
      );
    } else if (imagePath.startsWith('https://') ||
        imagePath.startsWith('http://')) {
      image = Image.network(
        imagePath,
        width: double.infinity,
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
    } else {
      image = _buildImagePlaceholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(height: 280, width: double.infinity, child: image),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF124E40), Color(0xFF247C64), Color(0xFF9CCDB5)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -15,
            bottom: -25,
            child: Icon(
              Icons.landscape_rounded,
              size: 190,
              color: Colors.white12,
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.travel_explore_rounded,
                    size: 64,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    destination.name.trim().isNotEmpty
                        ? destination.name
                        : 'Explore destination',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Destination image coming soon',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDestinationHeading() {
    final locationParts = <String>[];

    if (destination.state.trim().isNotEmpty) {
      locationParts.add(destination.state.trim());
    }

    if (destination.country.trim().isNotEmpty) {
      locationParts.add(destination.country.trim());
    }

    final location = locationParts.isNotEmpty
        ? locationParts.join(', ')
        : 'Location not available';

    final category = destination.category.trim().isNotEmpty
        ? destination.category
        : 'Destination';

    final name = destination.name.trim().isNotEmpty
        ? destination.name
        : 'Unnamed destination';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            category,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 14),

        Text(
          name,
          style: const TextStyle(
            fontSize: 32,
            height: 1.2,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.location_on_rounded,
              color: AppColors.primary,
              size: 21,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                location,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRatingCard(bool isDesktop) {
    final hasRating = destination.rating > 0 && destination.rating.isFinite;

    return Container(
      padding: EdgeInsets.all(isDesktop ? 22 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildRatingItem(
              icon: Icons.star_rounded,
              iconColor: AppColors.accent,
              value: hasRating ? destination.rating.toStringAsFixed(1) : 'N/A',
              label: 'Rating',
            ),
          ),
          Container(height: 48, width: 1, color: AppColors.divider),
          Expanded(
            child: _buildRatingItem(
              icon: Icons.rate_review_outlined,
              iconColor: AppColors.primary,
              value: destination.reviewCount.toString(),
              label: 'Reviews',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingItem({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: iconColor, size: 27),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionSection() {
    final description = destination.description.trim().isNotEmpty
        ? destination.description.trim()
        : 'More information about this destination will be available soon.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'About this destination',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          description,
          style: const TextStyle(
            fontSize: 15,
            height: 1.8,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildTagsSection() {
    final validTags = destination.tags
        .where((tag) => tag.trim().isNotEmpty)
        .toList();

    if (validTags.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Things to explore',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: validTags.map((tag) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 17,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    tag.trim(),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMapSection(BuildContext context) {
    final latitude = destination.latitude!;
    final longitude = destination.longitude!;

    final location = LatLng(latitude, longitude);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Explore on the map',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'View the approximate location of this destination.',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),

        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 280,
            width: double.infinity,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: location,
                initialZoom: 10,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.tripmate.app',
                  errorTileCallback: (tile, error, stackTrace) {
                    debugPrint('Map tile error: $error');
                  },
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: location,
                      width: 54,
                      height: 64,
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: AppColors.primary,
                        size: 48,
                      ),
                    ),
                  ],
                ),
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution(
                      '© OpenStreetMap contributors',
                      onTap: () async {
                        final uri = Uri.parse(
                          'https://www.openstreetmap.org/copyright',
                        );

                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              _openExternalMap(context);
            },
            icon: const Icon(Icons.directions_outlined),
            label: const Text('View directions in Maps'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openExternalMap(BuildContext context) async {
    if (!_hasValidCoordinates) {
      return;
    }

    final latitude = destination.latitude!;
    final longitude = destination.longitude!;

    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$latitude,$longitude',
    });

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the maps application.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open Maps. Please try again.'),
          ),
        );
      }
    }
  }

  Widget _buildActionButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.of(context).pop();
        },
        icon: const Icon(Icons.arrow_back_rounded),
        label: const Text('Back to Explore'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }
}
