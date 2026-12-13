import 'dart:async';
import 'dart:convert';
import '../../driver/services/driver_avatar_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../../core/theme/tricora_theme.dart';
import '../services/ride_service.dart';
import 'location_picker_page.dart';
import 'ride_chat_page.dart';

class RideBookingPage extends StatefulWidget {
  const RideBookingPage({super.key});

  @override
  State<RideBookingPage> createState() => _RideBookingPageState();
}

class _RideBookingPageState extends State<RideBookingPage> {
  final RideService _rideService = RideService();
  final MapController _mapController = MapController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  final TextEditingController _pickupController =
      TextEditingController();
  final TextEditingController _destinationController =
      TextEditingController();
  final TextEditingController _mapSearchController =
      TextEditingController();

  Timer? _mapSearchDebounce;
  List<_MapPlaceSuggestion> _mapSearchSuggestions = [];
  bool _isMapSearching = false;
  bool _showMapSearchSuggestions = false;
  int _mapSearchRequestId = 0;

  static const LatLng _defaultCenter =
      LatLng(5.0292, 119.7731);

  LatLng? _pickupCoordinates;
  LatLng? _destinationCoordinates;

  List<LatLng> _routePoints = [];

  String? _selectedDriverId;

  double? _routeDistanceKm;
  double? _routeDurationMinutes;

  bool _isSubmitting = false;
  bool _isLoadingRoute = false;
  bool _mapReady = false;

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _mapSearchController.dispose();
    _mapSearchDebounce?.cancel();
    _mapController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  void _onMapSearchChanged(String value) {
    _mapSearchDebounce?.cancel();
    if (value.trim().length < 3) {
      setState(() {
        _mapSearchSuggestions = [];
        _showMapSearchSuggestions = false;
        _isMapSearching = false;
      });
      return;
    }
    _mapSearchDebounce = Timer(
      const Duration(milliseconds: 550),
      () => _searchMapPlaces(value.trim()),
    );
  }

  Future<void> _searchMapPlaces(String query) async {
    final requestId = ++_mapSearchRequestId;
    if (mounted) {
      setState(() {
        _isMapSearching = true;
        _showMapSearchSuggestions = true;
      });
    }
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search',
      ).replace(queryParameters: {
        'q': query,
        'format': 'jsonv2',
        'limit': '6',
        'addressdetails': '1',
        'countrycodes': 'ph',
      });
      final response = await http.get(uri, headers: const {
        'Accept': 'application/json',
        'Accept-Language': 'en',
        'User-Agent': 'TriCoraPassengerApp/1.0',
      });
      if (response.statusCode != 200) {
        throw Exception('Location search is unavailable.');
      }
      final results = (jsonDecode(response.body) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(_MapPlaceSuggestion.fromJson)
          .toList();
      if (!mounted || requestId != _mapSearchRequestId) return;
      setState(() {
        _mapSearchSuggestions = results;
        _isMapSearching = false;
        _showMapSearchSuggestions = true;
      });
    } catch (_) {
      if (!mounted || requestId != _mapSearchRequestId) return;
      setState(() {
        _mapSearchSuggestions = [];
        _isMapSearching = false;
        _showMapSearchSuggestions = true;
      });
    }
  }

  void _selectMapSearchResult(_MapPlaceSuggestion place) {
    FocusScope.of(context).unfocus();
    setState(() {
      _mapSearchController.text = place.shortName;
      _mapSearchSuggestions = [];
      _showMapSearchSuggestions = false;
    });
    if (_mapReady) {
      _mapController.move(
        LatLng(place.latitude, place.longitude),
        16,
      );
    }
  }

  Future<void> _selectLocation({
    required bool isPickup,
  }) async {
    final result = await Navigator.push<PickedMapLocation>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPickerPage(
          title: isPickup
              ? 'Choose Pickup Location'
              : 'Choose Destination',
        ),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      if (isPickup) {
        _pickupController.text = result.name;
        _pickupCoordinates = result.coordinates;
      } else {
        _destinationController.text = result.name;
        _destinationCoordinates = result.coordinates;
      }

      _selectedDriverId = null;
    });

    await _loadRoute();
  }

  void _swapLocations() {
    final oldPickup = _pickupController.text;
    final oldDestination = _destinationController.text;

    final oldPickupCoordinates = _pickupCoordinates;
    final oldDestinationCoordinates = _destinationCoordinates;

    setState(() {
      _pickupController.text = oldDestination;
      _destinationController.text = oldPickup;

      _pickupCoordinates = oldDestinationCoordinates;
      _destinationCoordinates = oldPickupCoordinates;

      _selectedDriverId = null;
    });

    _loadRoute();
  }

  Future<void> _loadRoute() async {
    final pickup = _pickupCoordinates;
    final destination = _destinationCoordinates;

    if (pickup == null || destination == null) {
      setState(() {
        _routePoints = [];
        _routeDistanceKm = null;
        _routeDurationMinutes = null;
        _isLoadingRoute = false;
      });

      if (_mapReady) {
        _mapController.move(
          pickup ?? destination ?? _defaultCenter,
          14,
        );
      }

      return;
    }

    setState(() {
      _isLoadingRoute = true;
      _routePoints = [];
      _routeDistanceKm = null;
      _routeDurationMinutes = null;
    });

    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${pickup.longitude},${pickup.latitude};'
        '${destination.longitude},${destination.latitude}'
        '?overview=full&geometries=geojson',
      );

      final response = await http.get(url);

      if (response.statusCode != 200) {
        throw Exception('Unable to calculate route.');
      }

      final data = jsonDecode(response.body)
          as Map<String, dynamic>;

      final routes = data['routes'] as List<dynamic>;

      if (routes.isEmpty) {
        throw Exception('No route found.');
      }

      final route = routes.first as Map<String, dynamic>;
      final geometry =
          route['geometry'] as Map<String, dynamic>;

      final coordinates =
          geometry['coordinates'] as List<dynamic>;

      final points = coordinates.map((coordinate) {
        final values = coordinate as List<dynamic>;

        return LatLng(
          (values[1] as num).toDouble(),
          (values[0] as num).toDouble(),
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _routePoints = points;
        _routeDistanceKm =
            (route['distance'] as num).toDouble() / 1000;
        _routeDurationMinutes =
            (route['duration'] as num).toDouble() / 60;
        _isLoadingRoute = false;
      });

      _fitRouteOnMap();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingRoute = false;
      });

      _showMessage(
        'Route preview is unavailable. '
        'Your selected locations are still saved.',
      );

      _fitRouteOnMap();
    }
  }

  void _fitRouteOnMap() {
    if (!_mapReady) return;

    final points = <LatLng>[
      if (_pickupCoordinates != null) _pickupCoordinates!,
      if (_destinationCoordinates != null)
        _destinationCoordinates!,
    ];

    if (points.length == 1) {
      _mapController.move(points.first, 15);
      return;
    }

    if (points.length == 2) {
      final bounds = LatLngBounds.fromPoints(points);

      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.fromLTRB(
            50,
            110,
            50,
            360,
          ),
          maxZoom: 16,
        ),
      );
    }
  }

  String _normalizeLocation(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s,.-]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'\s*,\s*'), ',')
        .trim();
  }

  /// Match the passenger's concise OpenStreetMap label against the longer
  /// address saved by the terminal. Extra administrative address components
  /// may be appended to the terminal's address.
  bool _locationsMatch(String passengerLocation, String fareLocation) {
    final passenger = _normalizeLocation(passengerLocation);
    final fare = _normalizeLocation(fareLocation);

    if (passenger.isEmpty || fare.isEmpty) return false;
    if (passenger == fare) return true;

    final passengerParts = passenger
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    final fareParts = fare
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();

    // Require at least two matching address components for partial matches.
    // This avoids matching unrelated places based on a single common name.
    if (passengerParts.length >= 2 &&
        fareParts.length >= passengerParts.length) {
      final matchesPrefix = List.generate(
        passengerParts.length,
        (index) => passengerParts[index] == fareParts[index],
      ).every((matches) => matches);
      if (matchesPrefix) return true;
    }

    if (fareParts.length >= 2 &&
        passengerParts.length >= fareParts.length) {
      final matchesPrefix = List.generate(
        fareParts.length,
        (index) => fareParts[index] == passengerParts[index],
      ).every((matches) => matches);
      if (matchesPrefix) return true;
    }

    return false;
  }

  Map<String, dynamic>? _findMatchingFareGuide(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> guides,
  ) {
    final pickup = _pickupController.text;
    final destination = _destinationController.text;

    if (pickup.trim().isEmpty || destination.trim().isEmpty) {
      return null;
    }

    for (final document in guides) {
      final fare = document.data();
      if (fare['isActive'] == false) continue;

      final origin = (fare['origin'] ?? '').toString();
      final target = (fare['destination'] ?? '').toString();

      final sameDirection =
          _locationsMatch(pickup, origin) &&
          _locationsMatch(destination, target);

      final reverseDirection =
          _locationsMatch(pickup, target) &&
          _locationsMatch(destination, origin);

      if (sameDirection || reverseDirection) {
        return fare;
      }
    }

    return null;
  }

  String _formatFare(dynamic amount) {
    final value = amount is num
        ? amount.toDouble()
        : double.tryParse(amount.toString()) ?? 0;

    return value.toStringAsFixed(2);
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _submitBooking() async {
    final pickup = _pickupController.text.trim();
    final destination = _destinationController.text.trim();

    if (pickup.isEmpty || destination.isEmpty ||
        _pickupCoordinates == null ||
        _destinationCoordinates == null) {
      _showMessage(
        'Please select both locations using the map.',
      );
      return;
    }

    if (_pickupCoordinates == _destinationCoordinates) {
      _showMessage(
        'Pickup and destination must be different.',
      );
      return;
    }

    if (_selectedDriverId == null) {
      _showMessage('Please select an available driver.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final rideId = await _rideService.createRideRequest(
        driverId: _selectedDriverId!,
        pickupLocation: pickup,
        destination: destination,
        pickupCoordinates: GeoPoint(
          _pickupCoordinates!.latitude,
          _pickupCoordinates!.longitude,
        ),
        destinationCoordinates: GeoPoint(
          _destinationCoordinates!.latitude,
          _destinationCoordinates!.longitude,
        ),
      );

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RideStatusPage(rideId: rideId),
        ),
      );
   } catch (e, stackTrace) {
  debugPrint('========== RIDE BOOKING ERROR ==========');
  debugPrint('Error: $e');
  debugPrint('Stack trace: $stackTrace');
  debugPrint('========================================');

  if (mounted) {
    _showMessage('Unable to book your ride: $e');
  }
} finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _locationCard({
    required bool isPickup,
  }) {
    final selected = isPickup
        ? _pickupController.text
        : _destinationController.text;

    final hasLocation = selected.isNotEmpty;

    return InkWell(
      onTap: () => _selectLocation(isPickup: isPickup),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 9,
          horizontal: 4,
        ),
        child: Row(
          children: [
            Icon(
              isPickup
                  ? Icons.my_location
                  : Icons.location_on,
              color: isPickup
                  ? Colors.green.shade600
                  : TriCoraTheme.red,
              size: 25,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isPickup ? 'PICKUP LOCATION' : 'DESTINATION',
                    style: const TextStyle(
                      color: TriCoraTheme.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasLocation
                        ? selected
                        : isPickup
                            ? 'Choose your pickup point'
                            : 'Choose your destination',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: hasLocation
                          ? TriCoraTheme.navy
                          : Colors.grey.shade500,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.edit_location_alt_outlined,
              color: TriCoraTheme.muted,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripSummary() {
    if (_pickupCoordinates == null ||
        _destinationCoordinates == null) {
      return const Text(
        'Select your pickup and destination to preview your trip.',
        style: TextStyle(
          color: TriCoraTheme.muted,
          fontSize: 12,
        ),
      );
    }

    if (_isLoadingRoute) {
      return const Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: TriCoraTheme.red,
            ),
          ),
          SizedBox(width: 10),
          Text(
            'Calculating route...',
            style: TextStyle(color: TriCoraTheme.muted),
          ),
        ],
      );
    }

    if (_routeDistanceKm == null) {
      return const Text(
        'Route preview unavailable. You can still continue booking.',
        style: TextStyle(
          color: TriCoraTheme.muted,
          fontSize: 12,
        ),
      );
    }

    return Row(
      children: [
        const Icon(
          Icons.route_outlined,
          color: TriCoraTheme.red,
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          '${_routeDistanceKm!.toStringAsFixed(1)} km',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: TriCoraTheme.navy,
          ),
        ),
        const SizedBox(width: 18),
        const Icon(
          Icons.access_time,
          color: TriCoraTheme.muted,
          size: 19,
        ),
        const SizedBox(width: 6),
        Text(
          '${_routeDurationMinutes!.ceil()} min',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: TriCoraTheme.navy,
          ),
        ),
      ],
    );
  }

  Widget _buildFareGuideSection() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('fare_guides')
          .where('isActive', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _panelMessage(
            'Fare information is currently unavailable.',
            Icons.info_outline,
          );
        }

        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: LinearProgressIndicator(
              color: TriCoraTheme.red,
            ),
          );
        }

        if (_pickupController.text.isEmpty ||
            _destinationController.text.isEmpty) {
          return _panelMessage(
            'Select your locations to check the suggested fare.',
            Icons.payments_outlined,
          );
        }

        final matchingFare = _findMatchingFareGuide(
          snapshot.data?.docs ?? [],
        );

        if (matchingFare == null) {
          return _panelMessage(
            'No active fare guide matches this exact route. '
            'Please confirm the fare with your driver.',
            Icons.info_outline,
          );
        }

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.green.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.price_check,
                    color: Colors.green,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Suggested Fare Range',
                    style: TextStyle(
                      color: TriCoraTheme.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '₱${_formatFare(matchingFare['minimumFare'])}'
                ' – '
                '₱${_formatFare(matchingFare['maximumFare'])}',
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Suggested fare set by TriCora Admin. '
                'Confirm the final fare with your driver.',
                style: TextStyle(
                  fontSize: 11,
                  color: TriCoraTheme.muted,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _panelMessage(String message, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: TriCoraTheme.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: TriCoraTheme.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverSelection() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _rideService.getAvailableDrivers(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _panelMessage(
            'Unable to load available drivers.',
            Icons.error_outline,
          );
        }

        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const LinearProgressIndicator(
            color: TriCoraTheme.red,
          );
        }

        final drivers = snapshot.data?.docs ?? [];

        if (drivers.isEmpty) {
          return _panelMessage(
            'No available drivers at the moment. Please try again later.',
            Icons.electric_rickshaw,
          );
        }

        if (_selectedDriverId != null &&
            !drivers.any(
              (driver) => driver.id == _selectedDriverId,
            )) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _selectedDriverId = null);
            }
          });
        }

        return RadioGroup<String>(
          groupValue: _selectedDriverId,
          onChanged: (value) {
            setState(() => _selectedDriverId = value);
          },
          child: Column(
            children: drivers.map((document) {
              final data = document.data();

              final name =
                  data['fullName']?.toString() ?? 'Driver';
              final vehicle =
                  data['vehicleType']?.toString() ?? 'Tricycle';
              final plate =
                  data['vehiclePlate']?.toString() ??
                      'Not provided';
              final avatarPath =
                  data['avatarStoragePath']?.toString() ?? '';

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: _selectedDriverId == document.id
                      ? const Color(0xFFFFF0F2)
                      : const Color(0xFFF7F8FA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _selectedDriverId == document.id
                        ? TriCoraTheme.red
                        : const Color(0xFFE8EAF0),
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    setState(() => _selectedDriverId = document.id);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        _DriverAvatar(
                          storagePath: avatarPath,
                          radius: 25,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: TriCoraTheme.navy,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$vehicle • $plate',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: TriCoraTheme.muted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Radio<String>(
                          value: document.id,
                          activeColor: TriCoraTheme.red,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildBottomPanel() {
    return DraggableScrollableSheet(
      controller: _sheetController,
      initialChildSize: 0.43,
      minChildSize: 0.34,
      maxChildSize: 0.82,
      snap: true,
      snapSizes: const [0.43, 0.82],
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(26),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 18,
                offset: Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    12,
                  ),
                  children: [
                    Center(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragUpdate: (details) {
                          if (!_sheetController.isAttached) return;

                          final screenHeight =
                              MediaQuery.sizeOf(context).height;
                          final newSize = (
                            _sheetController.size -
                            details.delta.dy / screenHeight
                          ).clamp(0.34, 0.82).toDouble();

                          _sheetController.jumpTo(newSize);
                        },
                        child: SizedBox(
                          width: 70,
                          height: 28,
                          child: Center(
                            child: Container(
                              width: 42,
                              height: 5,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Plan Your Ride',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: TriCoraTheme.navy,
                            ),
                          ),
                        ),
                        if (_routeDistanceKm != null)
                          const Text(
                            'ROUTE READY',
                            style: TextStyle(
                              color: Colors.green,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFFE8EAF0),
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          _locationCard(isPickup: true),
                          Row(
                            children: [
                              const SizedBox(width: 10),
                              Container(
                                width: 2,
                                height: 15,
                                color: Colors.grey.shade300,
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Swap locations',
                                onPressed: _swapLocations,
                                icon: const Icon(
                                  Icons.swap_vert_circle_outlined,
                                  color: TriCoraTheme.red,
                                ),
                              ),
                            ],
                          ),
                          _locationCard(isPickup: false),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    _buildTripSummary(),

                    const SizedBox(height: 18),
                    const Divider(),

                    const Text(
                      'Suggested Fare',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: TriCoraTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildFareGuideSection(),

                    const SizedBox(height: 20),
                    const Text(
                      'Available Tricycles',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: TriCoraTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildDriverSelection(),
                    const SizedBox(height: 15),
                  ],
                ),
              ),

              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    10,
                    20,
                    14,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSubmitting
                          ? null
                          : _submitBooking,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Book Tricycle',
                            ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TriCoraTheme.red,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final mapCenter = _pickupCoordinates ??
        _destinationCoordinates ??
        _defaultCenter;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: mapCenter,
                initialZoom: 14,
                onMapReady: () {
                  _mapReady = true;
                  _fitRouteOnMap();
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.tricora',
                ),

                if (_routePoints.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _routePoints,
                        strokeWidth: 7,
                        color: TriCoraTheme.navy,
                      ),
                      Polyline(
                        points: _routePoints,
                        strokeWidth: 3,
                        color: TriCoraTheme.red,
                      ),
                    ],
                  ),

                MarkerLayer(
                  markers: [
                    if (_pickupCoordinates != null)
                      Marker(
                        point: _pickupCoordinates!,
                        width: 45,
                        height: 55,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.green,
                          size: 48,
                        ),
                      ),
                    if (_destinationCoordinates != null)
                      Marker(
                        point: _destinationCoordinates!,
                        width: 45,
                        height: 55,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_pin,
                          color: TriCoraTheme.red,
                          size: 48,
                        ),
                      ),
                  ],
                ),

                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution(
                      '© OpenStreetMap contributors',
                    ),
                  ],
                ),
              ],
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Material(
                    color: Colors.white,
                    elevation: 5,
                    borderRadius: BorderRadius.circular(17),
                    child: TextField(
                      controller: _mapSearchController,
                      onChanged: _onMapSearchChanged,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search a location...',
                        hintStyle: const TextStyle(
                          color: TriCoraTheme.muted,
                          fontSize: 14,
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: TriCoraTheme.red,
                        ),
                        suffixIcon: _isMapSearching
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
                            : (_mapSearchController.text.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: () {
                                      _mapSearchController.clear();
                                      setState(() {
                                        _mapSearchSuggestions = [];
                                        _showMapSearchSuggestions = false;
                                      });
                                    },
                                    icon: const Icon(Icons.close),
                                  )
                                : null),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 17,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(17),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(17),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(17),
                          borderSide: const BorderSide(
                            color: TriCoraTheme.red,
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_showMapSearchSuggestions)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      constraints: const BoxConstraints(maxHeight: 260),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: _mapSearchSuggestions.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'No matching places found. Try another search.',
                                style: TextStyle(
                                  color: TriCoraTheme.muted,
                                  fontSize: 13,
                                ),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              itemCount: _mapSearchSuggestions.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final place = _mapSearchSuggestions[index];
                                return ListTile(
                                  dense: true,
                                  leading: const Icon(
                                    Icons.location_on_outlined,
                                    color: TriCoraTheme.red,
                                  ),
                                  title: Text(
                                    place.shortName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: TriCoraTheme.navy,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(
                                    place.displayName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  onTap: () => _selectMapSearchResult(place),
                                );
                              },
                            ),
                    ),
                ],
              ),
            ),
          ),

          Positioned(
            right: 18,
            bottom: MediaQuery.of(context).size.height * 0.46,
            child: Material(
              color: Colors.white,
              elevation: 5,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () {
                  final target = _pickupCoordinates ??
                      _destinationCoordinates ??
                      _defaultCenter;

                  _mapController.move(target, 15);
                },
                child: const SizedBox(
                  width: 50,
                  height: 50,
                  child: Icon(
                    Icons.my_location,
                    color: TriCoraTheme.navy,
                  ),
                ),
              ),
            ),
          ),

          _buildBottomPanel(),
        ],
      ),
    );
  }
}

class _DriverAvatar extends StatefulWidget {
  final String storagePath;
  final double radius;

  const _DriverAvatar({
    required this.storagePath,
    this.radius = 34,
  });

  @override
  State<_DriverAvatar> createState() => _DriverAvatarState();
}

class _DriverAvatarState extends State<_DriverAvatar> {
  Future<String>? _avatarUrlFuture;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
  }

  @override
  void didUpdateWidget(covariant _DriverAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.storagePath != widget.storagePath) {
      _loadAvatar();
    }
  }

  void _loadAvatar() {
    _avatarUrlFuture = widget.storagePath.trim().isEmpty
        ? null
        : DriverAvatarService().getAvatarUrl(widget.storagePath);
  }

  @override
  Widget build(BuildContext context) {
    if (_avatarUrlFuture == null) {
      return CircleAvatar(
        radius: widget.radius,
        backgroundColor: const Color(0xFFF0F2F6),
        child: Icon(
          Icons.person,
          size: widget.radius * 1.1,
          color: TriCoraTheme.navy,
        ),
      );
    }

    return FutureBuilder<String>(
      future: _avatarUrlFuture,
      builder: (context, snapshot) {
        final imageUrl = snapshot.data;

        if (snapshot.connectionState == ConnectionState.waiting) {
          return CircleAvatar(
            radius: widget.radius,
            backgroundColor: const Color(0xFFF0F2F6),
            child: SizedBox(
              width: widget.radius * 0.65,
              height: widget.radius * 0.65,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: TriCoraTheme.red,
              ),
            ),
          );
        }

        if (snapshot.hasError || imageUrl == null || imageUrl.isEmpty) {
          return CircleAvatar(
            radius: widget.radius,
            backgroundColor: const Color(0xFFF0F2F6),
            child: Icon(
              Icons.person,
              size: widget.radius * 1.1,
              color: TriCoraTheme.navy,
            ),
          );
        }

        return CircleAvatar(
          radius: widget.radius,
          backgroundColor: const Color(0xFFF0F2F6),
          backgroundImage: NetworkImage(imageUrl),
        );
      },
    );
  }
}


class _MapPlaceSuggestion {
  final String shortName;
  final String displayName;
  final double latitude;
  final double longitude;

  const _MapPlaceSuggestion({
    required this.shortName,
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  factory _MapPlaceSuggestion.fromJson(Map<String, dynamic> json) {
    final displayName =
        (json['display_name'] ?? 'Unknown location').toString();
    final name = (json['name'] ?? '').toString().trim();
    return _MapPlaceSuggestion(
      shortName: name.isNotEmpty
          ? name
          : displayName.split(',').first.trim(),
      displayName: displayName,
      latitude: double.parse(json['lat'].toString()),
      longitude: double.parse(json['lon'].toString()),
    );
  }
}

// PASSENGER RIDE STATUS PAGE

class RideStatusPage extends StatelessWidget {
  final String rideId;

  const RideStatusPage({
    super.key,
    required this.rideId,
  });


  Widget _buildDriverProfileCard(Map<String, dynamic> ride) {
    final driverId = ride['driverId']?.toString() ?? '';

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: driverId.isEmpty
          ? null
          : FirebaseFirestore.instance
              .collection('driver_public_profiles')
              .doc(driverId)
              .snapshots(),
      builder: (context, snapshot) {
        final driver = snapshot.data?.data() ?? {};

        final driverName =
            driver['fullName']?.toString() ??
            ride['driverName']?.toString() ??
            'Your Driver';

        final vehicleType =
            driver['vehicleType']?.toString() ??
            ride['vehicleType']?.toString() ??
            'Tricycle';

        final vehiclePlate =
            driver['vehiclePlate']?.toString() ??
            ride['vehiclePlate']?.toString() ??
            'Not provided';

        final verificationStatus =
            driver['verificationStatus']?.toString() ?? '';

        final bio = driver['driverBio']?.toString().trim() ?? '';
        final serviceArea =
            driver['serviceArea']?.toString().trim() ?? '';
        final experience = driver['yearsOfExperience'];
        final avatarPath =
            driver['avatarStoragePath']?.toString() ?? '';

        final experienceText = experience == null ||
                experience.toString().trim().isEmpty ||
                experience.toString() == '0'
            ? ''
            : '$experience years of experience';

        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 16),
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE9EDF3)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR DRIVER',
                  style: TextStyle(
                    color: TriCoraTheme.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _DriverAvatar(storagePath: avatarPath),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            driverName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: TriCoraTheme.navy,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 5),
                          if (verificationStatus == 'approved')
                            const Row(
                              children: [
                                Icon(
                                  Icons.verified,
                                  color: Colors.green,
                                  size: 16,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Verified Driver',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            )
                          else
                            const Text(
                              'TriCora Driver',
                              style: TextStyle(
                                color: TriCoraTheme.muted,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (bio.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    bio,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
                if (experienceText.isNotEmpty ||
                    serviceArea.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Divider(),
                  if (experienceText.isNotEmpty)
                    _driverInfoRow(
                      Icons.work_outline,
                      experienceText,
                    ),
                  if (serviceArea.isNotEmpty) ...[
                    if (experienceText.isNotEmpty)
                      const SizedBox(height: 9),
                    _driverInfoRow(
                      Icons.location_on_outlined,
                      serviceArea,
                    ),
                  ],
                ],
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 8),
                const Text(
                  'VEHICLE DETAILS',
                  style: TextStyle(
                    color: TriCoraTheme.navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 12),
                _driverInfoRow(
                  Icons.electric_rickshaw,
                  vehicleType,
                ),
                const SizedBox(height: 9),
                _driverInfoRow(
                  Icons.confirmation_number_outlined,
                  vehiclePlate,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _driverInfoRow(IconData icon, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: TriCoraTheme.red,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: TriCoraTheme.navy,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

Widget _buildLiveTrackingMap(
  Map<String, dynamic> ride,
) {
  final driverLocation = ride['driverLocation'];
  final destinationLocation =
      ride['destinationCoordinates'];

  final LatLng? driverCoordinates =
      driverLocation is GeoPoint
          ? LatLng(
              driverLocation.latitude,
              driverLocation.longitude,
            )
          : null;

  final LatLng? destinationCoordinates =
      destinationLocation is GeoPoint
          ? LatLng(
              destinationLocation.latitude,
              destinationLocation.longitude,
            )
          : null;

  if (driverCoordinates == null) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          CircularProgressIndicator(
            color: TriCoraTheme.red,
          ),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Waiting for your driver’s GPS location...',
              style: TextStyle(
                color: TriCoraTheme.navy,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Live Driver Location',
        style: TextStyle(
          color: TriCoraTheme.navy,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 10),

      ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 280,
          child: FlutterMap(
            options: MapOptions(
              initialCenter: driverCoordinates,
              initialZoom: 15,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.tricora',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: driverCoordinates,
                    width: 55,
                    height: 55,
                    child: const Icon(
                      Icons.electric_rickshaw,
                      color: TriCoraTheme.navy,
                      size: 42,
                    ),
                  ),
                  if (destinationCoordinates != null)
                    Marker(
                      point: destinationCoordinates,
                      width: 45,
                      height: 50,
                      child: const Icon(
                        Icons.location_pin,
                        color: TriCoraTheme.red,
                        size: 45,
                      ),
                    ),
                ],
              ),
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    '© OpenStreetMap contributors',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),

      const SizedBox(height: 8),
      const Row(
        children: [
          Icon(
            Icons.circle,
            color: TriCoraTheme.navy,
            size: 12,
          ),
          SizedBox(width: 6),
          Text(
            'Your driver',
            style: TextStyle(fontSize: 12),
          ),
          SizedBox(width: 18),
          Icon(
            Icons.location_on,
            color: TriCoraTheme.red,
            size: 16,
          ),
          SizedBox(width: 4),
          Text(
            'Destination',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    ],
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
     appBar: AppBar(
  backgroundColor: TriCoraTheme.red,
  foregroundColor: Colors.white,
  leading: IconButton(
    icon: const Icon(Icons.arrow_back, color: Colors.white),
    onPressed: () => Navigator.maybePop(context),
  ),
  title: const Text(
    'Ride Status',
    style: TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.bold,
    ),
  ),
),
      body: StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('rides')
            .doc(rideId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load ride details.'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('Ride request not found.'),
            );
          }

          final ride = snapshot.data!.data()!;
          final status = ride['status'] ?? 'pending';

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(
                Icons.electric_rickshaw,
                size: 70,
                color: TriCoraTheme.red,
              ),
              const SizedBox(height: 16),
              Text(
                _statusTitle(status.toString()),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: TriCoraTheme.navy,
                ),
              ),
              const SizedBox(height: 8),
             Text(
  _statusDescription(status.toString()),
  textAlign: TextAlign.center,
),

const SizedBox(height: 20),

if (status == 'accepted') ...[
  _buildLiveTrackingMap(ride),
  const SizedBox(height: 24),
],

const SizedBox(height: 8),
              const SizedBox(height: 28),
              _buildDriverProfileCard(ride),
              _detailCard(
                'Pickup',
                ride['pickupLocation'] ?? '',
              ),
              _detailCard(
                'Destination',
                ride['destination'] ?? '',
              ),
              const SizedBox(height: 24),

              if (status == 'accepted') ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RideChatPage(
                            rideId: rideId,
                            otherPartyName:
                                ride['driverName']?.toString() ?? 'Your driver',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const Text('Message Your Driver'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TriCoraTheme.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              if (status == 'pending')
                ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      await RideService().cancelRideRequest(
                        rideId,
                      );

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Ride request cancelled.',
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Unable to cancel ride: $e',
                            ),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.cancel),
                  label: const Text('Cancel Request'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TriCoraTheme.red,
                    foregroundColor: Colors.white,
                  ),
                ),

              if (status == 'completed')
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Your ride has been completed. Thank you '
                      'for using TriCora!',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static String _statusTitle(String status) {
    switch (status) {
      case 'pending':
        return 'Waiting for Driver';
      case 'accepted':
        return 'Driver Accepted Your Request';
      case 'completed':
        return 'Ride Completed';
      case 'declined':
        return 'Request Declined';
      case 'cancelled':
        return 'Request Cancelled';
      default:
        return 'Ride Status';
    }
  }

  static String _statusDescription(String status) {
    switch (status) {
      case 'pending':
        return 'Please wait while the driver reviews your request.';
      case 'accepted':
        return 'Your driver has accepted your ride request.';
      case 'completed':
        return 'You have reached your destination.';
      case 'declined':
        return 'The driver declined your request. '
            'Please book another available driver.';
      case 'cancelled':
        return 'This ride request has been cancelled.';
      default:
        return 'Your ride information is shown below.';
    }
  }

  Widget _detailCard(String label, String value) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(
          label,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 13,
          ),
        ),
        subtitle: Text(
          value.toString(),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}



