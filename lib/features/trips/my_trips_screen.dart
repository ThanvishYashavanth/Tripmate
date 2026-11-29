import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tripmate/core/routing/route_names.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/features/trips/trip_detail_screen.dart';
import 'package:tripmate/models/trip_model.dart';
import 'package:tripmate/services/firestore_service.dart';

class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({super.key});

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  late Future<List<TripModel>> _tripsFuture;

  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  void _loadTrips() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _tripsFuture = Future<List<TripModel>>.value(<TripModel>[]);
      return;
    }

    _tripsFuture = _firestoreService.getTrips(user.uid);
  }

  Future<void> _refreshTrips() async {
    setState(() {
      _loadTrips();
    });

    await _tripsFuture;
  }

  Future<void> _createTrip() async {
    await Navigator.pushNamed<bool>(context, RouteNames.createTrip);

    if (!mounted) {
      return;
    }

    setState(() {
      _loadTrips();
    });
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _getStatus(TripModel trip) {
    if (trip.isCompleted) {
      return 'Completed';
    }

    if (trip.isCancelled) {
      return 'Cancelled';
    }

    return 'Planned';
  }

  Color _getStatusColor(TripModel trip) {
    if (trip.isCompleted) {
      return Colors.green;
    }

    if (trip.isCancelled) {
      return Colors.red;
    }

    return AppColors.primary;
  }

  IconData _getStatusIcon(TripModel trip) {
    if (trip.isCompleted) {
      return Icons.check_circle_outline;
    }

    if (trip.isCancelled) {
      return Icons.cancel_outlined;
    }

    return Icons.event_note_outlined;
  }

  List<TripModel> _filterTrips(List<TripModel> trips) {
    if (_selectedFilter == 'All') {
      return trips;
    }

    return trips.where((trip) {
      return _getStatus(trip) == _selectedFilter;
    }).toList();
  }

  Future<void> _openTrip(TripModel trip) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) {
          return TripDetailScreen(trip: trip);
        },
      ),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _loadTrips();
    });
  }

  Future<void> _confirmDeleteTrip(TripModel trip) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete trip?'),
          content: Text(
            'Are you sure you want to delete "${trip.title}"? '
            'Its itinerary stops and expenses will also be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !mounted) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    try {
      await _firestoreService.deleteTrip(userId: user.uid, tripId: trip.id);

      if (!mounted) {
        return;
      }

      setState(() {
        _loadTrips();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trip deleted successfully.')),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to delete this trip. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 800;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text('My Trips'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: user == null
            ? _buildSignInMessage()
            : FutureBuilder<List<TripModel>>(
                future: _tripsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return _buildErrorState();
                  }

                  final trips = snapshot.data ?? <TripModel>[];
                  final filteredTrips = _filterTrips(trips);

                  return RefreshIndicator(
                    onRefresh: _refreshTrips,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.all(isDesktop ? 28 : 16),
                      children: [
                        _buildHeader(trips.length),
                        const SizedBox(height: 24),
                        _buildFilters(),
                        const SizedBox(height: 20),
                        if (trips.isEmpty)
                          _buildEmptyState()
                        else if (filteredTrips.isEmpty)
                          _buildNoFilteredTripsState()
                        else
                          ...filteredTrips.map((trip) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _buildTripCard(trip),
                            );
                          }),
                      ],
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: user == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _createTrip,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Create Trip'),
            ),
    );
  }

  Widget _buildHeader(int tripCount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primary.withValues(alpha: 0.78),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.luggage_outlined, color: Colors.white, size: 40),
          const SizedBox(height: 16),
          const Text(
            'Your travel history',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tripCount == 1
                ? 'You have 1 saved trip.'
                : 'You have $tripCount saved trips.',
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    const filters = ['All', 'Planned', 'Completed', 'Cancelled'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedFilter == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              onSelected: (selected) {
                if (!selected) {
                  return;
                }

                setState(() {
                  _selectedFilter = filter;
                });
              },
              selectedColor: AppColors.primary.withValues(alpha: 0.15),
              labelStyle: TextStyle(
                color: isSelected ? AppColors.primary : Colors.grey.shade700,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              side: BorderSide(
                color: isSelected ? AppColors.primary : Colors.grey.shade300,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTripCard(TripModel trip) {
    final statusColor = _getStatusColor(trip);

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          _openTrip(trip);
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.map_outlined,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trip.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          '${_formatDate(trip.startDate)}'
                          ' - ${_formatDate(trip.endDate)}',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Trip options',
                    onSelected: (value) {
                      if (value == 'delete') {
                        _confirmDeleteTrip(trip);
                      }
                    },
                    itemBuilder: (context) {
                      return const [
                        PopupMenuItem<String>(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Delete trip'),
                            ],
                          ),
                        ),
                      ];
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildInfoChip(
                    icon: Icons.calendar_today_outlined,
                    label: '${trip.durationInDays} days',
                  ),
                  _buildInfoChip(
                    icon: Icons.place_outlined,
                    label: '${trip.destinationIds.length} destinations',
                  ),
                  _buildInfoChip(
                    icon: _getStatusIcon(trip),
                    label: _getStatus(trip),
                    color: statusColor,
                  ),
                ],
              ),
              if (trip.description.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  trip.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey.shade700, height: 1.5),
                ),
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    _openTrip(trip);
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('View trip'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    Color? color,
  }) {
    final chipColor = color ?? AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: chipColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: chipColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return _buildMessageCard(
      icon: Icons.luggage_outlined,
      title: 'No trips yet',
      message: 'Your planned trips will appear here once you create one.',
    );
  }

  Widget _buildNoFilteredTripsState() {
    return _buildMessageCard(
      icon: Icons.filter_list_off,
      title: 'No $_selectedFilter trips',
      message: 'Try selecting another filter to view your trips.',
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Unable to load your trips',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Check your connection and try again.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _loadTrips();
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignInMessage() {
    return _buildMessageCard(
      icon: Icons.account_circle_outlined,
      title: 'Sign in to view your trips',
      message: 'Your saved trips will appear here after you sign in.',
    );
  }

  Widget _buildMessageCard({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 64,
              color: AppColors.primary.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
