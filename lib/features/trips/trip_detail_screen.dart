import 'package:flutter/material.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/features/trips/itinerary_screen.dart';
import 'package:tripmate/features/expenses/expenses_screen.dart';
import 'package:tripmate/models/trip_model.dart';

class TripDetailScreen extends StatelessWidget {
  const TripDetailScreen({required this.trip, super.key});

  final TripModel trip;

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Color _getStatusColor() {
    if (trip.isCompleted) {
      return Colors.green;
    }

    if (trip.isCancelled) {
      return Colors.red;
    }

    return AppColors.primary;
  }

  String _getStatusText() {
    if (trip.isCompleted) {
      return 'Completed';
    }

    if (trip.isCancelled) {
      return 'Cancelled';
    }

    return 'Planned';
  }

  IconData _getStatusIcon() {
    if (trip.isCompleted) {
      return Icons.check_circle_outline;
    }

    if (trip.isCancelled) {
      return Icons.cancel_outlined;
    }

    return Icons.event_note_outlined;
  }

  void _openItinerary(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) {
          return ItineraryScreen(trip: trip);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 800;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text('Trip Details'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isDesktop ? 28 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTripBanner(),
                  const SizedBox(height: 24),
                  Text(
                    'Trip Overview',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                  _buildOverviewCards(isDesktop),
                  const SizedBox(height: 24),
                  _buildDescription(context),
                  const SizedBox(height: 24),
                  _buildItinerarySection(context),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => ExpensesScreen(trip: trip),
                        ));
                      },
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('Manage trip expenses'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildTripInformation(context),
                  const SizedBox(height: 28),

                  // FUTURE IMPLEMENTATION:
                  // Add an edit-trip option for changing the title,
                  // description, and dates of a planned trip.
                  //
                  // Add a trip expense summary using the existing
                  // expense model and service.
                  //
                  // Add a trip report showing visited places,
                  // total expenses, and trip completion statistics.
                  //
                  // Add a share-trip feature when trip sharing
                  // and access permissions are implemented.
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTripBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primary.withValues(alpha: 0.75),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.luggage_outlined, color: Colors.white, size: 42),
          const SizedBox(height: 18),
          Text(
            trip.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                color: Colors.white,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_formatDate(trip.startDate)}'
                  ' - ${_formatDate(trip.endDate)}',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_getStatusIcon(), color: Colors.white, size: 17),
                const SizedBox(width: 7),
                Text(
                  _getStatusText(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCards(bool isDesktop) {
    final cards = [
      _OverviewItem(
        icon: Icons.date_range_outlined,
        title: 'Duration',
        value: '${trip.durationInDays} days',
      ),
      _OverviewItem(
        icon: Icons.place_outlined,
        title: 'Destinations',
        value: '${trip.destinationIds.length}',
      ),
      _OverviewItem(
        icon: _getStatusIcon(),
        title: 'Trip status',
        value: _getStatusText(),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cards.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isDesktop ? 3 : 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 115,
      ),
      itemBuilder: (context, index) {
        return _buildOverviewCard(cards[index]);
      },
    );
  }

  Widget _buildOverviewCard(_OverviewItem item) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(item.icon, color: AppColors.primary, size: 25),
          const SizedBox(height: 10),
          Text(
            item.title,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildDescription(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'About this trip',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            trip.description.isNotEmpty
                ? trip.description
                : 'No description has been added for this trip yet.',
            style: TextStyle(color: Colors.grey.shade700, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _buildItinerarySection(BuildContext context) {
    final canManageItinerary = !trip.isCompleted && !trip.isCancelled;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.map_outlined,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your itinerary',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Organise places you want to visit.',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: canManageItinerary
                  ? () => _openItinerary(context)
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Open itinerary'),
            ),
          ),
          if (!canManageItinerary) ...[
            const SizedBox(height: 10),
            Text(
              'This trip is ${_getStatusText().toLowerCase()}. '
              'Itinerary editing is unavailable.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTripInformation(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Trip information',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 18),
          _informationRow(
            icon: Icons.event_available_outlined,
            title: 'Start date',
            value: _formatDate(trip.startDate),
          ),
          const Divider(height: 24),
          _informationRow(
            icon: Icons.event_busy_outlined,
            title: 'End date',
            value: _formatDate(trip.endDate),
          ),
          const Divider(height: 24),
          _informationRow(
            icon: Icons.schedule_outlined,
            title: 'Departure',
            value: TimeOfDay(
              hour: trip.departureHour,
              minute: trip.departureMinute,
            ).format(context),
          ),
          const Divider(height: 24),
          _informationRow(
            icon: Icons.directions_car_outlined,
            title: 'Transport',
            value: trip.transportMode,
          ),
          const Divider(height: 24),
          _informationRow(
            icon: Icons.access_time_outlined,
            title: 'Created on',
            value: _formatDate(trip.createdAt),
          ),
          const Divider(height: 24),
          _informationRow(
            icon: _getStatusIcon(),
            title: 'Status',
            value: _getStatusText(),
          ),
        ],
      ),
    );
  }

  Widget _informationRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(title, style: TextStyle(color: Colors.grey.shade700)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: _getStatusColor(),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _OverviewItem {
  const _OverviewItem({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;
}
