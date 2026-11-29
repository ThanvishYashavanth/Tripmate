import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/models/restaurant_model.dart';

class RestaurantDetailsScreen extends StatelessWidget {
  const RestaurantDetailsScreen({required this.restaurant, super.key});

  final RestaurantModel restaurant;

  // ================================================================
  // CALL RESTAURANT
  // ================================================================

  Future<void> _callRestaurant(BuildContext context) async {
    final String phoneNumber = restaurant.phoneNumber.trim();

    if (phoneNumber.isEmpty) {
      _showMessage(context, 'Contact number is not available.');
      return;
    }

    final Uri uri = Uri(scheme: 'tel', path: phoneNumber);

    try {
      final bool launched = await launchUrl(uri);

      if (!launched && context.mounted) {
        _showMessage(context, 'Could not open the phone app.');
      }
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'Could not open the phone app.');
      }
    }
  }

  // ================================================================
  // OPEN RESTAURANT WEBSITE
  // ================================================================

  Future<void> _openWebsite(BuildContext context) async {
    String website = restaurant.websiteUrl.trim();

    if (website.isEmpty) {
      _showMessage(context, 'Website is not available.');
      return;
    }

    // Add HTTPS when the URL does not contain a scheme.
    if (!website.toLowerCase().startsWith('https://') &&
        !website.toLowerCase().startsWith('http://')) {
      website = 'https://$website';
    }

    final Uri? uri = Uri.tryParse(website);

    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      _showMessage(context, 'This website address is not valid.');
      return;
    }

    try {
      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        _showMessage(context, 'Could not open this website.');
      }
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'Could not open this website.');
      }
    }
  }

  // ================================================================
  // SHOW MESSAGE
  // ================================================================

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ================================================================
  // MAIN SCREEN
  // ================================================================

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final bool isDesktop = width >= 800;

    final String restaurantName = restaurant.name.trim().isEmpty
        ? 'Restaurant'
        : restaurant.name.trim();

    final String address = restaurant.address.trim();

    final String description = restaurant.description.trim().isNotEmpty
        ? restaurant.description.trim()
        : 'More information about this restaurant will be available soon.';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back to Dining',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Restaurant Details',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 32 : 18,
                vertical: 24,
              ),
              children: [
                _buildHeroImage(isDesktop),
                const SizedBox(height: 24),

                _buildCategoryLabel(),
                const SizedBox(height: 12),

                Text(
                  restaurantName,
                  style: TextStyle(
                    fontSize: isDesktop ? 32 : 27,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),

                if (address.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        color: AppColors.primary,
                        size: 21,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          address,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 22),

                _buildInformationCard(),

                const SizedBox(height: 28),

                _buildSectionTitle('About this restaurant'),
                const SizedBox(height: 10),

                Text(
                  description,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                    height: 1.7,
                  ),
                ),

                const SizedBox(height: 28),

                _buildSectionTitle('Contact and information'),
                const SizedBox(height: 14),

                _buildContactCard(context),

                const SizedBox(height: 18),

                _buildDemoNotice(),

                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back to Dining'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                /*
                FUTURE IMPLEMENTATION:
                - Show customer reviews and written feedback.
                - Display the restaurant location using flutter_map
                  and OpenStreetMap when coordinates are available.
                - Allow customers to add this restaurant to their trip.
                - Load approved vendor-posted restaurant details from
                  the confirmed Firestore vendor listing schema.
                */
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // RESTAURANT IMAGE
  // Supports local assets and network images.
  // ================================================================

  Widget _buildHeroImage(bool isDesktop) {
    final String imageUrl = restaurant.imageUrl.trim();

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        width: double.infinity,
        height: isDesktop ? 320 : 260,
        child: _buildImageContent(imageUrl),
      ),
    );
  }

  Widget _buildImageContent(String imageUrl) {
    if (imageUrl.isEmpty) {
      return _buildImagePlaceholder();
    }

    // LOCAL ASSET IMAGE
    if (imageUrl.startsWith('assets/')) {
      return Image.asset(
        imageUrl,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildImagePlaceholder();
        },
      );
    }

    // NETWORK IMAGE
    if (imageUrl.startsWith('https://') || imageUrl.startsWith('http://')) {
      return Image.network(
        imageUrl,
        width: double.infinity,
        height: double.infinity,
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
          return _buildImagePlaceholder();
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
            size: 54,
            color: AppColors.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 10),
          Text(
            'Restaurant photo',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // CATEGORY LABEL
  // ================================================================

  Widget _buildCategoryLabel() {
    final String cuisine = restaurant.cuisine.trim();

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          cuisine.isNotEmpty ? cuisine : 'Restaurant',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // ================================================================
  // RESTAURANT INFORMATION CARD
  // ================================================================

  Widget _buildInformationCard() {
    final String cuisine = restaurant.cuisine.trim();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Wrap(
        spacing: 28,
        runSpacing: 18,
        children: [
          _buildInformationItem(
            icon: Icons.star_rounded,
            title: restaurant.rating > 0
                ? restaurant.rating.toStringAsFixed(1)
                : 'Not rated',
            subtitle: restaurant.reviewCount > 0
                ? '${restaurant.reviewCount} reviews'
                : 'No reviews yet',
            iconColor: Colors.amber.shade700,
          ),
          _buildInformationItem(
            icon: Icons.restaurant_menu,
            title: cuisine.isNotEmpty ? cuisine : 'Not specified',
            subtitle: 'Cuisine',
            iconColor: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildInformationItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
  }) {
    return SizedBox(
      width: 155,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 25),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // SECTION TITLE
  // ================================================================

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 21,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  // ================================================================
  // CONTACT CARD
  // ================================================================

  Widget _buildContactCard(BuildContext context) {
    final String phone = restaurant.phoneNumber.trim();
    final String website = restaurant.websiteUrl.trim();

    final bool hasPhone = phone.isNotEmpty;
    final bool hasWebsite = website.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          if (hasPhone)
            _buildContactRow(
              icon: Icons.phone_outlined,
              title: 'Phone number',
              value: phone,
            ),

          if (hasPhone && hasWebsite) const Divider(height: 26),

          if (hasWebsite)
            _buildContactRow(
              icon: Icons.language,
              title: 'Website',
              value: website,
            ),

          if (!hasPhone && !hasWebsite)
            Text(
              'Contact details have not been added yet.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.5),
            ),

          if (hasPhone || hasWebsite) ...[
            const SizedBox(height: 18),

            LayoutBuilder(
              builder: (context, constraints) {
                final bool compact = constraints.maxWidth < 350;

                if (compact) {
                  return Column(
                    children: [
                      if (hasPhone)
                        SizedBox(
                          width: double.infinity,
                          child: _buildCallButton(context),
                        ),
                      if (hasPhone && hasWebsite) const SizedBox(height: 10),
                      if (hasWebsite)
                        SizedBox(
                          width: double.infinity,
                          child: _buildWebsiteButton(context),
                        ),
                    ],
                  );
                }

                return Row(
                  children: [
                    if (hasPhone) Expanded(child: _buildCallButton(context)),
                    if (hasPhone && hasWebsite) const SizedBox(width: 12),
                    if (hasWebsite)
                      Expanded(child: _buildWebsiteButton(context)),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContactRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              SelectableText(
                value,
                style: TextStyle(color: AppColors.textSecondary, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCallButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => _callRestaurant(context),
      icon: const Icon(Icons.call_outlined),
      label: const Text('Call'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(vertical: 13),
      ),
    );
  }

  Widget _buildWebsiteButton(BuildContext context) {
    return FilledButton.icon(
      onPressed: () => _openWebsite(context),
      icon: const Icon(Icons.open_in_new),
      label: const Text('Website'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 13),
      ),
    );
  }

  // ================================================================
  // DEMO NOTICE
  // ================================================================

  Widget _buildDemoNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppColors.primary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Restaurant information may be demo data. Contact the '
              'restaurant directly to confirm current details before '
              'visiting.',
              style: TextStyle(
                color: AppColors.textSecondary,
                height: 1.5,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
