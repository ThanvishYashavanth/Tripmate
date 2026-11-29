import 'package:flutter/material.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/models/trip_model.dart';
import 'package:tripmate/models/trip_stop_model.dart';
import 'package:tripmate/services/auth_service.dart';
import 'package:tripmate/services/firestore_service.dart';

class ItineraryScreen extends StatefulWidget {
  const ItineraryScreen({required this.trip, super.key});

  final TripModel trip;

  @override
  State<ItineraryScreen> createState() => _ItineraryScreenState();
}

class _ItineraryScreenState extends State<ItineraryScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  late Future<List<TripStopModel>> _stopsFuture;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _stopsFuture = _loadStops();
  }

  Future<List<TripStopModel>> _loadStops() async {
    final userId = _authService.currentUser?.uid;

    if (userId == null) {
      return [];
    }

    return _firestoreService.getTripStops(
      userId: userId,
      tripId: widget.trip.id,
    );
  }

  Future<void> _refreshStops() async {
    final future = _loadStops();

    if (!mounted) {
      return;
    }

    setState(() {
      _stopsFuture = future;
    });

    await future;
  }

  Future<void> _addStop() async {
    final userId = _authService.currentUser?.uid;

    if (userId == null) {
      _showMessage('Please sign in to manage your itinerary.');
      return;
    }

    if (widget.trip.status == 'completed' ||
        widget.trip.status == 'cancelled') {
      _showMessage('You cannot add stops to this trip.');
      return;
    }

    final titleController = TextEditingController();
    final notesController = TextEditingController();

    final firstDate = DateTime(
      widget.trip.startDate.year,
      widget.trip.startDate.month,
      widget.trip.startDate.day,
    );

    final tripEndDate = DateTime(
      widget.trip.endDate.year,
      widget.trip.endDate.month,
      widget.trip.endDate.day,
    );

    final lastDate = tripEndDate.isBefore(firstDate) ? firstDate : tripEndDate;

    DateTime selectedDate = firstDate;
    String selectedType = 'destination';

    final formKey = GlobalKey<FormState>();

    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('Add itinerary stop'),
                content: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: titleController,
                          decoration: const InputDecoration(
                            labelText: 'Place name',
                            hintText: 'Enter a destination or hotel',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter a place name.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: selectedType,
                          decoration: const InputDecoration(
                            labelText: 'Place type',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'destination',
                              child: Text('Destination'),
                            ),
                            DropdownMenuItem(
                              value: 'hotel',
                              child: Text('Hotel'),
                            ),
                            DropdownMenuItem(
                              value: 'restaurant',
                              child: Text('Restaurant'),
                            ),
                            DropdownMenuItem(
                              value: 'other',
                              child: Text('Other'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() {
                                selectedType = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.calendar_month),
                          title: const Text('Visit date'),
                          subtitle: Text(_formatDate(selectedDate)),
                          trailing: const Icon(Icons.edit_calendar),
                          onTap: () async {
                            final pickedDate = await showDatePicker(
                              context: dialogContext,
                              initialDate: selectedDate,
                              firstDate: firstDate,
                              lastDate: lastDate,
                            );

                            if (pickedDate != null) {
                              setDialogState(() {
                                selectedDate = pickedDate;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: notesController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Notes (optional)',
                            hintText: 'Anything to remember about this stop?',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Visit dates must fall within your trip dates.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext, false);
                    },
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (formKey.currentState!.validate()) {
                        Navigator.pop(dialogContext, true);
                      }
                    },
                    child: const Text('Add stop'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result != true || !mounted) {
        return;
      }

      setState(() {
        _isSaving = true;
      });

      final existingStops = await _firestoreService.getTripStops(
        userId: userId,
        tripId: widget.trip.id,
      );

      final stop = TripStopModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        tripId: widget.trip.id,
        title: titleController.text.trim(),
        placeType: selectedType,
        notes: notesController.text.trim(),
        visitDate: selectedDate,
        order: existingStops.length,
      );

      await _firestoreService.saveTripStop(userId: userId, stop: stop);

      if (!mounted) {
        return;
      }

      await _refreshStops();
      _showMessage('Stop added to your itinerary.');
    } catch (error) {
      if (mounted) {
        _showMessage('Could not add the stop. Please try again.');
      }
    } finally {
      titleController.dispose();
      notesController.dispose();

      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _toggleVisited(TripStopModel stop) async {
    final userId = _authService.currentUser?.uid;

    if (userId == null) {
      _showMessage('Please sign in to update your itinerary.');
      return;
    }

    try {
      final updatedStop = stop.copyWith(
        isVisited: !stop.isVisited,
        visitedAt: !stop.isVisited ? DateTime.now() : null,
      );

      await _firestoreService.saveTripStop(userId: userId, stop: updatedStop);

      if (!mounted) {
        return;
      }

      await _refreshStops();
    } catch (error) {
      if (mounted) {
        _showMessage('Could not update this stop.');
      }
    }
  }

  Future<void> _deleteStop(TripStopModel stop) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete stop?'),
          content: Text(
            'Are you sure you want to delete "${stop.title}" '
            'from your itinerary?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) {
      return;
    }

    final userId = _authService.currentUser?.uid;

    if (userId == null) {
      _showMessage('Please sign in to delete this stop.');
      return;
    }

    try {
      await _firestoreService.deleteTripStop(
        userId: userId,
        tripId: widget.trip.id,
        stopId: stop.id,
      );

      if (!mounted) {
        return;
      }

      await _refreshStops();
      _showMessage('Stop deleted successfully.');
    } catch (error) {
      if (mounted) {
        _showMessage('Could not delete the stop. Please try again.');
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'hotel':
        return Icons.hotel_outlined;
      case 'restaurant':
        return Icons.restaurant_outlined;
      case 'other':
        return Icons.place_outlined;
      default:
        return Icons.landscape_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text('Trip itinerary'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSaving ? null : _addStop,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(_isSaving ? 'Saving...' : 'Add stop'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildTripHeader(),
            Expanded(
              child: FutureBuilder<List<TripStopModel>>(
                future: _stopsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return _buildMessage(
                      icon: Icons.cloud_off_outlined,
                      title: 'Could not load itinerary',
                      subtitle: 'Please try again.',
                      showRetry: true,
                    );
                  }

                  final stops = snapshot.data ?? [];

                  if (stops.isEmpty) {
                    return _buildMessage(
                      icon: Icons.map_outlined,
                      title: 'No stops planned yet',
                      subtitle:
                          'Add destinations, hotels, or restaurants '
                          'to organise your trip.',
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: _refreshStops,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      itemCount: stops.length,
                      itemBuilder: (context, index) {
                        final stop = stops[index];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 1,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(12),
                            leading: CircleAvatar(
                              backgroundColor: stop.isVisited
                                  ? Colors.green.shade100
                                  : AppColors.primary.withValues(alpha: 0.12),
                              child: Icon(
                                stop.isVisited
                                    ? Icons.check
                                    : _iconForType(stop.placeType),
                                color: stop.isVisited
                                    ? Colors.green.shade800
                                    : AppColors.primary,
                              ),
                            ),
                            title: Text(
                              stop.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: stop.isVisited
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${stop.placeType.toUpperCase()}'
                                    ' • ${_formatDate(stop.visitDate)}',
                                  ),
                                  if (stop.notes.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(stop.notes),
                                  ],
                                  const SizedBox(height: 4),
                                  Text(
                                    stop.isVisited
                                        ? 'Visited'
                                        : 'Not visited yet',
                                    style: TextStyle(
                                      color: stop.isVisited
                                          ? Colors.green.shade700
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'visited') {
                                  _toggleVisited(stop);
                                } else if (value == 'delete') {
                                  _deleteStop(stop);
                                }
                              },
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'visited',
                                  child: Text(
                                    stop.isVisited
                                        ? 'Mark not visited'
                                        : 'Mark as visited',
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete stop'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.luggage_outlined, color: Colors.white, size: 30),
          const SizedBox(height: 12),
          Text(
            widget.trip.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_formatDate(widget.trip.startDate)}'
            ' – ${_formatDate(widget.trip.endDate)}',
            style: const TextStyle(color: Colors.white),
          ),
          if (widget.trip.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              widget.trip.description,
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String subtitle,
    bool showRetry = false,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Colors.grey.shade500),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center),
            if (showRetry) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  _refreshStops();
                },
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
