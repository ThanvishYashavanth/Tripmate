import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/models/destination_model.dart';
import 'package:tripmate/models/trip_model.dart';
import 'package:tripmate/services/firestore_service.dart';
import 'package:tripmate/services/places_service.dart';
import 'package:tripmate/services/notification_service.dart';

class CreateTripScreen extends StatefulWidget {
  const CreateTripScreen({super.key});

  @override
  State<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends State<CreateTripScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  final FirestoreService _firestoreService = FirestoreService();
  final PlacesService _placesService = PlacesService();

  late Future<List<DestinationModel>> _destinationsFuture;

  DateTime? _startDate;
  DateTime? _endDate;
  TimeOfDay _departureTime = const TimeOfDay(hour: 9, minute: 0);
  String _transportMode = 'Not specified';

  final Set<String> _selectedDestinationIds = {};

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _destinationsFuture = _placesService.getDestinations();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Select date';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> _selectStartDate() async {
    final today = DateUtils.dateOnly(DateTime.now());

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _startDate ?? today,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Select trip start date',
    );

    if (selectedDate == null || !mounted) {
      return;
    }

    setState(() {
      _startDate = DateUtils.dateOnly(selectedDate);

      // Keep the end date valid if the start date changes.
      if (_endDate != null && _endDate!.isBefore(_startDate!)) {
        _endDate = _startDate;
      }
    });
  }

  Future<void> _selectEndDate() async {
    if (_startDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the start date first.')),
      );
      return;
    }

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _endDate != null && !_endDate!.isBefore(_startDate!)
          ? _endDate!
          : _startDate!,
      firstDate: _startDate!,
      lastDate: DateTime(2100),
      helpText: 'Select trip end date',
    );

    if (selectedDate == null || !mounted) {
      return;
    }

    setState(() {
      _endDate = DateUtils.dateOnly(selectedDate);
    });
  }

  Future<void> _selectDepartureTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _departureTime,
      helpText: 'Select departure time',
    );

    if (selected != null && mounted) {
      setState(() {
        _departureTime = selected;
      });
    }
  }

  void _toggleDestination(String destinationId, bool selected) {
    setState(() {
      if (selected) {
        _selectedDestinationIds.add(destinationId);
      } else {
        _selectedDestinationIds.remove(destinationId);
      }
    });
  }

  Future<void> _saveTrip() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both trip dates.')),
      );
      return;
    }

    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date cannot be before start date.')),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to create a trip.')),
      );
      return;
    }

    final departureDateTime = DateTime(
      _startDate!.year,
      _startDate!.month,
      _startDate!.day,
      _departureTime.hour,
      _departureTime.minute,
    );

    if (departureDateTime.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Departure time must be in the future.')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final trip = TripModel(
        id: '',
        userId: user.uid,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        startDate: _startDate!,
        endDate: _endDate!,
        createdAt: DateTime.now(),
        destinationIds: _selectedDestinationIds.toList(),
        status: 'planned',
        departureHour: _departureTime.hour,
        departureMinute: _departureTime.minute,
        transportMode: _transportMode,
      );

      final tripId = await _firestoreService.saveTrip(trip);

      final reminderScheduled = await NotificationService.instance
          .scheduleTripReminders(
            tripId: tripId,
            startDate: trip.startDate,
            tripTitle: trip.title,
            departureHour: trip.departureHour,
            departureMinute: trip.departureMinute,
          );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            reminderScheduled
                ? 'Trip created. Your reminders have been scheduled.'
                : 'Trip created successfully. Reminders could not be scheduled on this device.',
          ),
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to create trip. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text('Create Trip'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _buildSectionTitle(
                'Trip details',
                'Start with the basic information about your trip.',
              ),
              const SizedBox(height: 18),

              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(
                  label: 'Trip title',
                  hint: 'Example: Summer Vacation',
                  icon: Icons.luggage_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a trip title.';
                  }

                  if (value.trim().length < 3) {
                    return 'Trip title must be at least 3 characters.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  label: 'Description (optional)',
                  hint: 'Add a short note about your trip...',
                  icon: Icons.notes_outlined,
                ),
              ),

              const SizedBox(height: 28),

              _buildSectionTitle(
                'Travel dates',
                'Choose when your trip starts and ends.',
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _buildDateField(
                      label: 'Start date',
                      date: _startDate,
                      onTap: _selectStartDate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDateField(
                      label: 'End date',
                      date: _endDate,
                      onTap: _selectEndDate,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              _buildSectionTitle(
                'Departure details',
                'Set your planned departure time and transport preference.',
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _selectDepartureTime,
                      icon: const Icon(Icons.access_time),
                      label: Text(_departureTime.format(context)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _transportMode,
                      decoration: const InputDecoration(
                        labelText: 'Transport',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Not specified',
                          child: Text('Not specified'),
                        ),
                        DropdownMenuItem(value: 'Car', child: Text('Car')),
                        DropdownMenuItem(value: 'Train', child: Text('Train')),
                        DropdownMenuItem(
                          value: 'Flight',
                          child: Text('Flight'),
                        ),
                        DropdownMenuItem(value: 'Bus', child: Text('Bus')),
                        DropdownMenuItem(value: 'Other', child: Text('Other')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _transportMode = value;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              _buildSectionTitle(
                'Destinations',
                'Optional: select one or more destinations. '
                    'You can also skip this and decide later.',
              ),
              const SizedBox(height: 12),

              _buildDestinationSelection(),

              const SizedBox(height: 28),

              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveTrip,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isSaving ? 'Creating trip...' : 'Create Trip',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: TextStyle(color: Colors.grey.shade600, height: 1.4),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Widget _buildDateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: _isSaving ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    _formatDate(date),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDestinationSelection() {
    return FutureBuilder<List<DestinationModel>>(
      future: _destinationsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return _buildDestinationMessage(
            'Unable to load destinations. You can still create your trip '
            'without selecting destinations.',
          );
        }

        final destinations = snapshot.data ?? <DestinationModel>[];

        if (destinations.isEmpty) {
          return _buildDestinationMessage(
            'No destinations are available right now. '
            'You can add destinations to your trip later.',
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Available destinations',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${_selectedDestinationIds.length} selected',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ...destinations.map((destination) {
                final isSelected = _selectedDestinationIds.contains(
                  destination.id,
                );

                final location = [
                  destination.state,
                  destination.country,
                ].where((value) => value.trim().isNotEmpty).join(', ');

                return CheckboxListTile(
                  value: isSelected,
                  onChanged: _isSaving
                      ? null
                      : (selected) {
                          _toggleDestination(destination.id, selected ?? false);
                        },
                  activeColor: AppColors.primary,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    destination.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: location.isEmpty ? null : Text(location),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDestinationMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Text(
        message,
        style: TextStyle(color: Colors.grey.shade600, height: 1.5),
      ),
    );
  }
}
