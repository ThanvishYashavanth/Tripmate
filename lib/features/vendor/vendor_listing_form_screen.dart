import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:tripmate/features/vendor/vendor_location_picker_screen.dart';
import 'package:tripmate/services/vendor_listing_service.dart';

class VendorListingFormScreen extends StatefulWidget {
  const VendorListingFormScreen({this.listingId, this.initialData, super.key});

  final String? listingId;
  final Map<String, dynamic>? initialData;

  @override
  State<VendorListingFormScreen> createState() =>
      _VendorListingFormScreenState();
}

class _VendorListingFormScreenState extends State<VendorListingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = VendorListingService();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _priceController;

  final List<String> _categories = [
    'Hotel',
    'Restaurant',
    'Homestay',
    'Resort',
    'Travel Agency',
    'Other',
  ];

  late String _category;
  LatLng? _location;
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final data = widget.initialData ?? {};

    _nameController = TextEditingController(
      text: data['businessName'] as String? ?? '',
    );
    _descriptionController = TextEditingController(
      text: data['description'] as String? ?? '',
    );
    _phoneController = TextEditingController(
      text: data['phoneNumber'] as String? ?? '',
    );
    _addressController = TextEditingController(
      text: data['address'] as String? ?? '',
    );
    _priceController = TextEditingController(
      text: data['price']?.toString() ?? '',
    );

    final savedCategory = data['category'] as String? ?? 'Hotel';
    _category = _categories.contains(savedCategory) ? savedCategory : 'Other';

    final latitude = data['latitude'];
    final longitude = data['longitude'];

    if (latitude is num && longitude is num) {
      _location = LatLng(latitude.toDouble(), longitude.toDouble());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _chooseLocation() async {
    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute<LatLng>(
        builder: (context) => const VendorLocationPickerScreen(),
      ),
    );

    if (!mounted || result == null) {
      return;
    }

    setState(() {
      _location = result;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_location == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose the listing location on the map.'),
        ),
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      await _service.saveListing(
        listingId: widget.listingId,
        details: {
          'businessName': _nameController.text.trim(),
          'category': _category,
          'description': _descriptionController.text.trim(),
          'phoneNumber': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'price': double.parse(_priceController.text.trim()),
          'latitude': _location!.latitude,
          'longitude': _location!.longitude,
        },
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.listingId == null
                ? 'Listing added successfully.'
                : 'Listing updated successfully.',
          ),
        ),
      );

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to save listing: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.listingId != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Listing' : 'Add Listing')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    isEditing ? 'Update your listing' : 'Create a listing',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add accurate information so travellers can discover '
                    'your business.',
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Listing Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a listing name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                    items: _categories.map((category) {
                      return DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _category = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a description.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Contact Number',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null ||
                          !RegExp(r'^[0-9]{10}$').hasMatch(value.trim())) {
                        return 'Enter a valid 10-digit contact number.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _addressController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Full Address',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter the address.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Starting Price (₹)',
                      helperText: 'Enter 0 if the listing has no fixed price.',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final price = double.tryParse(value?.trim() ?? '');

                      if (price == null || price < 0) {
                        return 'Enter a valid price.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _chooseLocation,
                    icon: const Icon(Icons.location_on_outlined),
                    label: Text(
                      _location == null
                          ? 'Choose Location on Map'
                          : 'Change Listing Location',
                    ),
                  ),
                  if (_location != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Location: ${_location!.latitude.toStringAsFixed(5)}, '
                      '${_location!.longitude.toStringAsFixed(5)}',
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(isEditing ? 'Save Changes' : 'Publish Listing'),
                  ),
                  if (_saving) ...[
                    const SizedBox(height: 16),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
