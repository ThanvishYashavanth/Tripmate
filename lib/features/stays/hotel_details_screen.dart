import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/models/hotel_model.dart';

class HotelDetailsScreen extends StatelessWidget {
  const HotelDetailsScreen({required this.hotel, super.key});

  final HotelModel hotel;

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final bool isDesktop = width >= 800;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: const Text('Stay Details'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: ListView(
            padding: EdgeInsets.all(isDesktop ? 32 : 18),
            children: [
              _buildHotelImage(isDesktop),
              const SizedBox(height: 24),
              _buildHotelHeading(),
              const SizedBox(height: 22),
              _buildRatingAndPrice(),
              const SizedBox(height: 28),
              _buildDescription(),
              const SizedBox(height: 28),
              _buildContactSection(context),
              const SizedBox(height: 20),
              _buildDemoNotice(),
              const SizedBox(height: 24),
              _buildBackButton(context),
              const SizedBox(height: 12),

              // FUTURE IMPLEMENTATION:
              // Add an interactive hotel location map using flutter_map,
              // OpenStreetMap, and latlong2 after latitude and longitude
              // fields are available in HotelModel.
              //
              // Add verified customer reviews after the review model
              // and Firestore review service are implemented.
              //
              // Add this accommodation to a planned trip by connecting
              // the existing trip service.
            ],
          ),
        ),
      ),
    );
  }

  // ================================================================
  // HOTEL IMAGE
  // Supports local asset images and network images.
  // ================================================================

  Widget _buildHotelImage(bool isDesktop) {
    final String imageUrl = hotel.imageUrl.trim();

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: isDesktop ? 300 : 240,
        width: double.infinity,
        child: _buildImageContent(imageUrl),
      ),
    );
  }

  Widget _buildImageContent(String imageUrl) {
    // No image path available.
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
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }

          return _buildImagePlaceholder(showLoading: true);
        },
        errorBuilder: (context, error, stackTrace) {
          return _buildImagePlaceholder();
        },
      );
    }

    return _buildImagePlaceholder();
  }

  Widget _buildImagePlaceholder({bool showLoading = false}) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF176B55), Color(0xFF80B9A0)],
        ),
      ),
      child: Center(
        child: showLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.hotel_rounded, color: Colors.white70, size: 76),
                  SizedBox(height: 12),
                  Text(
                    'Accommodation',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ],
              ),
      ),
    );
  }

  // ================================================================
  // HOTEL HEADING
  // ================================================================

  Widget _buildHotelHeading() {
    final String name = hotel.name.trim().isEmpty
        ? 'Accommodation'
        : hotel.name.trim();

    final String address = hotel.address.trim().isEmpty
        ? 'Address not available'
        : hotel.address.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'Accommodation',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          name,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.location_on_outlined,
              color: AppColors.primary,
              size: 21,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                address,
                style: const TextStyle(
                  fontSize: 14,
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

  // ================================================================
  // RATING AND PRICE
  // ================================================================

  Widget _buildRatingAndPrice() {
    final double? price = hotel.pricePerNight;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool isCompact = constraints.maxWidth < 350;

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildRatingInformation(),
                const SizedBox(height: 18),
                const Divider(color: AppColors.divider),
                const SizedBox(height: 14),
                _buildPriceInformation(price, alignEnd: false),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: _buildRatingInformation()),
              Container(width: 1, height: 58, color: AppColors.divider),
              const SizedBox(width: 20),
              Expanded(child: _buildPriceInformation(price)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRatingInformation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.star_rounded, color: AppColors.accent, size: 25),
            const SizedBox(width: 6),
            Text(
              hotel.rating.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          '${hotel.reviewCount} '
          '${hotel.reviewCount == 1 ? 'review' : 'reviews'}',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildPriceInformation(double? price, {bool alignEnd = true}) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          price == null ? 'Price unavailable' : '₹${price.toStringAsFixed(0)}',
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'price per night',
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }

  // ================================================================
  // DESCRIPTION
  // ================================================================

  Widget _buildDescription() {
    final String description = hotel.description.trim().isEmpty
        ? 'More information about this accommodation will be available soon.'
        : hotel.description.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'About this stay',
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
            height: 1.7,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // ================================================================
  // CONTACT AND BOOKING
  // ================================================================

  Widget _buildContactSection(BuildContext context) {
    final String phoneNumber = hotel.phoneNumber.trim();
    final String bookingUrl = hotel.bookingUrl.trim();

    final bool hasPhone = phoneNumber.isNotEmpty;
    final bool hasBookingUrl = bookingUrl.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Contact and booking',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            hasPhone || hasBookingUrl
                ? 'Use the available contact option to enquire about this stay.'
                : 'Contact details have not been added to this sample listing yet.',
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),

          if (hasPhone) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  _openPhoneNumber(context, phoneNumber);
                },
                icon: const Icon(Icons.call_outlined),
                label: const Text('Call accommodation'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],

          if (hasBookingUrl) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  _openBookingUrl(context, bookingUrl);
                },
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Visit booking website'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],

          // FUTURE IMPLEMENTATION:
          // Add WhatsApp contact after validating the vendor's
          // registered phone number.
          //
          // FUTURE IMPLEMENTATION:
          // Connect to a real booking provider or accommodation booking
          // system. Show confirmation only after the provider confirms
          // the reservation.
        ],
      ),
    );
  }

  // ================================================================
  // DEMO NOTICE
  // ================================================================

  Widget _buildDemoNotice() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3DF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: Color(0xFF98651D)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'This is a sample listing. TripMate has not confirmed '
              'availability or made a reservation. Verify the details '
              'with the accommodation before making plans.',
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Color(0xFF79551F),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // BACK BUTTON
  // ================================================================

  Widget _buildBackButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.of(context).pop();
        },
        icon: const Icon(Icons.arrow_back_rounded),
        label: const Text('Back to Stays'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // PHONE ACTION
  // ================================================================

  Future<void> _openPhoneNumber(
    BuildContext context,
    String phoneNumber,
  ) async {
    final String cleanedNumber = phoneNumber.trim();

    if (cleanedNumber.isEmpty) {
      _showContactError(context);
      return;
    }

    final Uri uri = Uri(scheme: 'tel', path: cleanedNumber);

    try {
      final bool launched = await launchUrl(uri);

      if (!launched && context.mounted) {
        _showContactError(context);
      }
    } catch (_) {
      if (context.mounted) {
        _showContactError(context);
      }
    }
  }

  // ================================================================
  // BOOKING WEBSITE ACTION
  // ================================================================

  Future<void> _openBookingUrl(BuildContext context, String bookingUrl) async {
    String cleanedUrl = bookingUrl.trim();

    if (cleanedUrl.isEmpty) {
      _showContactError(context);
      return;
    }

    // Add HTTPS when the URL has no scheme.
    if (!cleanedUrl.startsWith('https://') &&
        !cleanedUrl.startsWith('http://')) {
      cleanedUrl = 'https://$cleanedUrl';
    }

    final Uri? uri = Uri.tryParse(cleanedUrl);

    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      _showContactError(context);
      return;
    }

    try {
      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        _showContactError(context);
      }
    } catch (_) {
      if (context.mounted) {
        _showContactError(context);
      }
    }
  }

  // ================================================================
  // CONTACT ERROR
  // ================================================================

  void _showContactError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to open this contact option. Please try again.'),
      ),
    );
  }
}
