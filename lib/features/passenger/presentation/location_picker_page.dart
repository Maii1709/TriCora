import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../../core/theme/tricora_theme.dart';

class PickedMapLocation {
  final String name;
  final LatLng coordinates;
  final String landmarkNote;

  const PickedMapLocation({
    required this.name,
    required this.coordinates,
    this.landmarkNote = '',
  });
}

class LocationPickerPage extends StatefulWidget {
  final String title;

  const LocationPickerPage({
    super.key,
    required this.title,
  });

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  static const LatLng _bongao = LatLng(5.0292, 119.7731);
  static const String _nominatimBase = 'https://nominatim.openstreetmap.org';

  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _landmarkController = TextEditingController();

  LatLng _selectedLocation = _bongao;
  String _placeName = 'Move the map to choose a location';
  bool _mapReady = false;
  bool _isLoadingCurrentLocation = false;
  bool _isSearching = false;
  bool _isResolvingAddress = false;
  bool _showSuggestions = false;

  List<_PlaceSuggestion> _suggestions = [];
  Timer? _searchDebounce;
  Timer? _reverseDebounce;
  int _searchRequestId = 0;
  int _reverseRequestId = 0;

  @override
  void initState() {
    super.initState();
    _reverseGeocode(_selectedLocation);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _reverseDebounce?.cancel();
    _searchController.dispose();
    _landmarkController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Map<String, String> get _requestHeaders => const {
        'Accept': 'application/json',
        'Accept-Language': 'en',
        'User-Agent': 'TriCoraPassengerApp/1.0 (OpenStreetMap Nominatim)',
      };

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    if (value.trim().length < 3) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
        _isSearching = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      _searchPlaces(value.trim());
    });
  }

  Future<void> _searchPlaces(String query) async {
    final requestId = ++_searchRequestId;
    if (mounted) {
      setState(() {
        _isSearching = true;
        _showSuggestions = true;
      });
    }

    try {
      final uri = Uri.parse('$_nominatimBase/search').replace(
        queryParameters: {
          'q': query,
          'format': 'jsonv2',
          'limit': '6',
          'addressdetails': '1',
          'countrycodes': 'ph',
        },
      );

      final response = await http.get(uri, headers: _requestHeaders);
      if (response.statusCode != 200) {
        throw Exception('Place search is temporarily unavailable.');
      }

      final decoded = jsonDecode(response.body) as List<dynamic>;
      final results = decoded
          .whereType<Map<String, dynamic>>()
          .map(_PlaceSuggestion.fromJson)
          .toList();

      if (!mounted || requestId != _searchRequestId) return;
      setState(() {
        _suggestions = results;
        _isSearching = false;
        _showSuggestions = true;
      });
    } catch (_) {
      if (!mounted || requestId != _searchRequestId) return;
      setState(() {
        _suggestions = [];
        _isSearching = false;
        _showSuggestions = true;
      });
    }
  }

  void _selectSearchResult(_PlaceSuggestion place) {
    final point = LatLng(place.latitude, place.longitude);
    FocusScope.of(context).unfocus();

    setState(() {
      _selectedLocation = point;
      _placeName = place.displayName;
      _searchController.text = place.shortName;
      _suggestions = [];
      _showSuggestions = false;
      _isResolvingAddress = false;
    });

    if (_mapReady) {
      _mapController.move(point, 17);
    }
  }

  void _onMapPositionChanged(MapCamera camera, bool hasGesture) {
    if (!hasGesture || !mounted) return;

    final center = camera.center;
    setState(() {
      _selectedLocation = center;
      _isResolvingAddress = true;
    });

    _reverseDebounce?.cancel();
    _reverseDebounce = Timer(const Duration(milliseconds: 650), () {
      _reverseGeocode(center);
    });
  }

  Future<void> _reverseGeocode(LatLng point) async {
    final requestId = ++_reverseRequestId;
    if (mounted) {
      setState(() => _isResolvingAddress = true);
    }

    try {
      final uri = Uri.parse('$_nominatimBase/reverse').replace(
        queryParameters: {
          'lat': point.latitude.toString(),
          'lon': point.longitude.toString(),
          'format': 'jsonv2',
          'addressdetails': '1',
          'zoom': '18',
        },
      );

      final response = await http.get(uri, headers: _requestHeaders);
      if (response.statusCode != 200) {
        throw Exception('Address lookup failed.');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final address = data['address'] as Map<String, dynamic>? ?? {};
      final name = _buildReadableName(data, address);

      if (!mounted || requestId != _reverseRequestId) return;
      setState(() {
        _placeName = name;
        _isResolvingAddress = false;
      });
    } catch (_) {
      if (!mounted || requestId != _reverseRequestId) return;
      setState(() {
        _placeName =
            'Pinned location (${point.latitude.toStringAsFixed(5)}, '
            '${point.longitude.toStringAsFixed(5)})';
        _isResolvingAddress = false;
      });
    }
  }

  String _buildReadableName(
    Map<String, dynamic> data,
    Map<String, dynamic> address,
  ) {
    final namedPlace = (data['name'] ?? '').toString().trim();
    final road = (address['road'] ??
            address['pedestrian'] ??
            address['footway'] ??
            address['residential'] ??
            '')
        .toString()
        .trim();
    final neighbourhood = (address['neighbourhood'] ??
            address['suburb'] ??
            address['quarter'] ??
            address['village'] ??
            address['town'] ??
            address['city'] ??
            '')
        .toString()
        .trim();
    final municipality = (address['municipality'] ??
            address['city'] ??
            address['town'] ??
            address['county'] ??
            '')
        .toString()
        .trim();

    final parts = <String>[];
    for (final part in [namedPlace, road, neighbourhood, municipality]) {
      if (part.isNotEmpty && !parts.contains(part)) {
        parts.add(part);
      }
    }

    if (parts.isNotEmpty) return parts.take(3).join(', ');
    final displayName = (data['display_name'] ?? '').toString().trim();
    return displayName.isNotEmpty ? displayName : 'Pinned location';
  }

  Future<void> _goToCurrentLocation() async {
    setState(() => _isLoadingCurrentLocation = true);

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw Exception('Location services are disabled.');

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission was not granted.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      setState(() {
        _selectedLocation = point;
        _isLoadingCurrentLocation = false;
      });
      if (_mapReady) _mapController.move(point, 17);
      await _reverseGeocode(point);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingCurrentLocation = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not get current location: $error')),
      );
    }
  }

  void _confirmLocation() {
    if (_placeName.startsWith('Move the map')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a location on the map.')),
      );
      return;
    }

    Navigator.pop(
      context,
      PickedMapLocation(
        name: _placeName,
        coordinates: _selectedLocation,
        landmarkNote: _landmarkController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPickup = widget.title.toLowerCase().contains('pickup');

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // The map remains full-screen. The pin stays in the center while
          // the passenger drags the map underneath it to choose a point.
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _selectedLocation,
                initialZoom: 15,
                onMapReady: () {
                  _mapReady = true;
                },
                onPositionChanged: _onMapPositionChanged,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.tricora',
                ),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('© OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),

          // Fixed center pin: drag the map to position this pin.
          IgnorePointer(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 38),
                child: Icon(
                  Icons.location_pin,
                  color: TriCoraTheme.red,
                  size: 54,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Search bar and suggestions.
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Material(
                    color: Colors.white,
                    elevation: 5,
                    borderRadius: BorderRadius.circular(18),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search pickup or destination',
                        prefixIcon: IconButton(
                          tooltip: 'Back',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back,
                              color: TriCoraTheme.navy),
                        ),
                        suffixIcon: _isSearching
                            ? const Padding(
                                padding: EdgeInsets.all(14),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: TriCoraTheme.red,
                                  ),
                                ),
                              )
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _suggestions = [];
                                    _showSuggestions = false;
                                  });
                                },
                                icon: const Icon(Icons.close),
                              ),
                        border: InputBorder.none,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 17),
                      ),
                    ),
                  ),
                ),
                if (_showSuggestions)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                    child: Material(
                      color: Colors.white,
                      elevation: 6,
                      borderRadius: BorderRadius.circular(14),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 260),
                        child: _suggestions.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'No places found. Try another search.',
                                  style: TextStyle(
                                    color: TriCoraTheme.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                itemCount: _suggestions.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final place = _suggestions[index];
                                  return ListTile(
                                    dense: true,
                                    leading: const Icon(
                                      Icons.place_outlined,
                                      color: TriCoraTheme.red,
                                    ),
                                    title: Text(
                                      place.shortName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      place.displayName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: () =>
                                        _selectSearchResult(place),
                                  );
                                },
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Current-location control.
          Positioned(
            right: 16,
            bottom: 250,
            child: Material(
              color: Colors.white,
              elevation: 5,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: _isLoadingCurrentLocation
                    ? null
                    : _goToCurrentLocation,
                child: SizedBox(
                  width: 50,
                  height: 50,
                  child: _isLoadingCurrentLocation
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: TriCoraTheme.red,
                          ),
                        )
                      : const Icon(
                          Icons.my_location,
                          color: TriCoraTheme.navy,
                        ),
                ),
              ),
            ),
          ),

          // Compact floating location card; it does not cover the map.
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Material(
                color: Colors.white,
                elevation: 8,
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isPickup ? Icons.trip_origin : Icons.flag,
                            color: isPickup
                                ? Colors.green.shade700
                                : TriCoraTheme.red,
                            size: 20,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              widget.title,
                              style: const TextStyle(
                                color: TriCoraTheme.navy,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (_isResolvingAddress)
                            const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _placeName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TriCoraTheme.navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Drag the map to position the pin at your exact location.',
                        style: TextStyle(
                          color: TriCoraTheme.muted,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _landmarkController,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: 'Add landmark note (optional)',
                          prefixIcon: const Icon(
                            Icons.notes_rounded,
                            color: TriCoraTheme.muted,
                            size: 20,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF5F6F9),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _confirmLocation,
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Confirm Location'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: TriCoraTheme.red,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceSuggestion {
  final String shortName;
  final String displayName;
  final double latitude;
  final double longitude;

  const _PlaceSuggestion({
    required this.shortName,
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  factory _PlaceSuggestion.fromJson(Map<String, dynamic> json) {
    final displayName = (json['display_name'] ?? 'Unknown place').toString();
    final name = (json['name'] ?? '').toString().trim();

    return _PlaceSuggestion(
      shortName: name.isNotEmpty
          ? name
          : displayName.split(',').first.trim(),
      displayName: displayName,
      latitude: double.parse(json['lat'].toString()),
      longitude: double.parse(json['lon'].toString()),
    );
  }
}
