import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:tripmate/features/vendor/vendor_location_picker_screen.dart';

class VendorBusinessRegistrationScreen extends StatefulWidget {
  const VendorBusinessRegistrationScreen({super.key});

  @override
  State<VendorBusinessRegistrationScreen> createState() =>
      _VendorBusinessRegistrationScreenState();
}

class _VendorBusinessRegistrationScreenState
    extends State<VendorBusinessRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _businessNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();

  final List<String> _categories = [
    'Hotel',
    'Restaurant',
    'Homestay',
    'Resort',
    'Travel Agency',
    'Other',
  ];

  String _selectedCategory = 'Hotel';
  LatLng? _selectedLocation;

  @override
  void dispose() {
    _businessNameController.dispose();
    _phoneController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _selectLocation() async {
    final selectedLocation = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute<LatLng>(
        builder: (context) {
          return const VendorLocationPickerScreen();
        },
      ),
    );

    if (!mounted) {
      return;
    }

    if (selectedLocation != null) {
      setState(() {
        _selectedLocation = selectedLocation;
      });
    }
  }

  void _submitForm() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select your business location on the map.'),
        ),
      );
      return;
    }

    final businessDetails = <String, dynamic>{
      'businessName': _businessNameController.text.trim(),
      'category': _selectedCategory,
      'phoneNumber': _phoneController.text.trim(),
      'description': _descriptionController.text.trim(),
      'address': _addressController.text.trim(),
      'latitude': _selectedLocation!.latitude,
      'longitude': _selectedLocation!.longitude,
    };

    Navigator.of(context).pop(businessDetails);
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = true,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        alignLabelWithHint: maxLines > 1,
        counterText: label == 'Contact Number' ? '' : null,
      ),
      validator: (value) {
        final text = value?.trim() ?? '';

        if (requiredField && text.isEmpty) {
          return 'Please enter $label';
        }

        if (label == 'Contact Number') {
          if (text.isEmpty) {
            return 'Please enter your contact number';
          }

          if (!RegExp(r'^[0-9]{10}$').hasMatch(text)) {
            return 'Contact number must contain exactly 10 digits';
          }
        }

        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedLocation = _selectedLocation;

    return Scaffold(
      appBar: AppBar(title: const Text('Register Your Business')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Icon(Icons.storefront_outlined, size: 56),
                  const SizedBox(height: 12),
                  Text(
                    'Tell travellers about your business',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add your business information and location so '
                    'travellers can discover your listing.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 28),

                  _buildTextField(
                    controller: _businessNameController,
                    label: 'Business Name',
                    hint: 'Enter your business name',
                  ),
                  const SizedBox(height: 18),

                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    decoration: InputDecoration(
                      labelText: 'Business Category',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: _categories.map((category) {
                      return DropdownMenuItem<String>(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      setState(() {
                        _selectedCategory = value;
                      });
                    },
                  ),
                  const SizedBox(height: 18),

                  _buildTextField(
                    controller: _phoneController,
                    label: 'Contact Number',
                    hint: 'Enter your 10-digit contact number',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                  ),
                  const SizedBox(height: 18),

                  _buildTextField(
                    controller: _descriptionController,
                    label: 'Business Description',
                    hint: 'Describe your business for travellers',
                    maxLines: 4,
                  ),
                  const SizedBox(height: 18),

                  _buildTextField(
                    controller: _addressController,
                    label: 'Business Address',
                    hint: 'Street, area, city and PIN code',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 22),

                  Text(
                    'Business Location',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),

                  OutlinedButton.icon(
                    onPressed: _selectLocation,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Choose Location on Map'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (selectedLocation != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.location_on, color: Colors.green),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Location Selected',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Latitude: '
                              '${selectedLocation.latitude.toStringAsFixed(6)}',
                            ),
                            Text(
                              'Longitude: '
                              '${selectedLocation.longitude.toStringAsFixed(6)}',
                            ),
                            TextButton(
                              onPressed: _selectLocation,
                              child: const Text('Change Location'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    const Text(
                      'No location selected yet.',
                      textAlign: TextAlign.center,
                    ),

                  const SizedBox(height: 24),

                  FilledButton.icon(
                    onPressed: _submitForm,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Continue'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your business details will be saved securely '
                    'when we connect the registration flow.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
