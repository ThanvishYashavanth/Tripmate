import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class VendorLocationPickerScreen extends StatefulWidget {
  const VendorLocationPickerScreen({super.key});

  @override
  State<VendorLocationPickerScreen> createState() =>
      _VendorLocationPickerScreenState();
}

class _VendorLocationPickerScreenState
    extends State<VendorLocationPickerScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  static const LatLng _initialCenter = LatLng(20.5937, 78.9629);

  LatLng? _selectedLocation;
  List<Map<String, dynamic>> _searchResults = [];

  bool _isSearching = false;
  String? _searchError;

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _searchPlaces() async {
    final query = _searchController.text.trim();

    if (query.isEmpty) {
      setState(() {
        _searchError = 'Enter a place, city, area or address.';
        _searchResults = [];
      });
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSearching = true;
      _searchError = null;
      _searchResults = [];
    });

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'jsonv2',
        'limit': '5',
        'addressdetails': '1',
        'countrycodes': 'in',
      });

      final response = await http.get(
        uri,
        headers: {'User-Agent': 'TripMate/1.0', 'Accept': 'application/json'},
      );

      if (response.statusCode != 200) {
        throw Exception('Place search returned status ${response.statusCode}.');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! List) {
        throw const FormatException('Unexpected search response.');
      }

      final results = decoded.whereType<Map<String, dynamic>>().toList();

      if (!mounted) {
        return;
      }

      setState(() {
        _isSearching = false;
        _searchResults = results;

        if (results.isEmpty) {
          _searchError =
              'No places found. Try another name or a more detailed address.';
        }
      });
    } catch (error) {
      debugPrint('TripMate place search error: $error');

      if (!mounted) {
        return;
      }

      setState(() {
        _isSearching = false;
        _searchError =
            'Search failed. Check your internet connection and try again.';
      });
    }
  }

  void _selectSearchResult(Map<String, dynamic> result) {
    final latitude = double.tryParse(result['lat']?.toString() ?? '');
    final longitude = double.tryParse(result['lon']?.toString() ?? '');

    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      setState(() {
        _searchError = 'This search result has invalid coordinates.';
        _searchResults = [];
      });
      return;
    }

    final selected = LatLng(latitude, longitude);
    final displayName =
        result['display_name']?.toString() ?? 'Selected location';

    setState(() {
      _selectedLocation = selected;
      _searchController.text = displayName;
      _searchResults = [];
      _searchError = null;
    });

    FocusScope.of(context).unfocus();

    // Move the map to the selected place and zoom in.
    _mapController.move(selected, 16);
  }

  void _handleMapTap(TapPosition tapPosition, LatLng point) {
    setState(() {
      _selectedLocation = point;
      _searchResults = [];
      _searchError = null;
    });
  }

  void _zoomIn() {
    final camera = _mapController.camera;

    if (camera.zoom < 18) {
      _mapController.move(camera.center, camera.zoom + 1);
    }
  }

  void _zoomOut() {
    final camera = _mapController.camera;

    if (camera.zoom > 3) {
      _mapController.move(camera.center, camera.zoom - 1);
    }
  }

  void _confirmLocation() {
    final location = _selectedLocation;

    if (location == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Search for a place or tap the map to select a location.',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pop(location);
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchPlaces(),
              decoration: InputDecoration(
                hintText: 'Search place, area or address',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Clear search',
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchResults = [];
                      _searchError = null;
                    });
                  },
                  icon: const Icon(Icons.close),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _isSearching ? null : _searchPlaces,
              child: _isSearching
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.search),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searchResults.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 150),
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: _searchResults.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final result = _searchResults[index];
          final name = result['display_name']?.toString() ?? 'Unknown place';

          return ListTile(
            dense: true,
            leading: const Icon(Icons.location_on_outlined),
            title: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
            onTap: () => _selectSearchResult(result),
          );
        },
      ),
    );
  }

  Widget _buildMap() {
    final location = _selectedLocation;

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _initialCenter,
        initialZoom: 5,
        minZoom: 3,
        maxZoom: 18,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all,
        ),
        onTap: _handleMapTap,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.tripmate',
        ),
        if (location != null)
          MarkerLayer(
            markers: [
              Marker(
                point: location,
                width: 48,
                height: 48,
                child: const Icon(
                  Icons.location_pin,
                  color: Colors.red,
                  size: 44,
                ),
              ),
            ],
          ),
        RichAttributionWidget(
          attributions: [TextSourceAttribution('OpenStreetMap contributors')],
        ),
      ],
    );
  }

  Widget _buildLocationDetails() {
    final location = _selectedLocation;

    return Material(
      elevation: 4,
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Business Location',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Zoom in',
                  onPressed: _zoomIn,
                  icon: const Icon(Icons.add_circle_outline),
                ),
                IconButton(
                  tooltip: 'Zoom out',
                  onPressed: _zoomOut,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
            if (location == null)
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Search or tap the map to choose a location.'),
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Lat: ${location.latitude.toStringAsFixed(6)}   '
                  'Lon: ${location.longitude.toStringAsFixed(6)}',
                  maxLines: 2,
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _confirmLocation,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Confirm Location'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Business Location')),
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchBar(),

            if (_searchError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  _searchError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),

            _buildSearchResults(),

            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Pinch to zoom, drag to move, or tap to mark a location.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),

            Expanded(child: ClipRect(child: _buildMap())),

            _buildLocationDetails(),
          ],
        ),
      ),
    );
  }
}
