
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../passenger/services/ride_service.dart';

class DriverNavigationPage extends StatefulWidget {
  final String rideId;
  final LatLng destination;
  final String destinationName;

  const DriverNavigationPage({
    super.key,
    required this.rideId,
    required this.destination,
    required this.destinationName,
  });

  @override
  State<DriverNavigationPage> createState() =>
      _DriverNavigationPageState();
}

class _DriverNavigationPageState
    extends State<DriverNavigationPage> {
  final MapController _mapController = MapController();
  final RideService _rideService = RideService();

  LatLng? _currentLocation;
  List<LatLng> _routePoints = [];

  StreamSubscription<Position>? _positionSubscription;

  bool _isLoading = true;
  bool _hasArrived = false;
  bool _isSavingLocation = false;

  String? _errorMessage;
  double? _distanceKm;

  static const double _arrivalRadiusMeters = 50;

  @override
  void initState() {
    super.initState();
    _startLocationTracking();
  }

  Future<void> _startLocationTracking() async {
    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception(
          'Please enable your device location.',
        );
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permission is required.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      final initialLocation = LatLng(
        position.latitude,
        position.longitude,
      );

      setState(() {
        _currentLocation = initialLocation;
        _isLoading = false;
      });

      await _saveDriverLocation(initialLocation);
      await _getRoute();

      if (!mounted) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _mapController.move(initialLocation, 16);
        }
      });

      _positionSubscription =
          Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen(
        (position) {
          if (!mounted) return;

          final location = LatLng(
            position.latitude,
            position.longitude,
          );

          setState(() {
            _currentLocation = location;
          });

          _checkArrival(location);

          _saveDriverLocation(location);

          _mapController.move(location, 16);
        },
        onError: (error) {
          if (!mounted) return;

          setState(() {
            _errorMessage =
                'GPS tracking error: $error';
          });
        },
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _saveDriverLocation(
    LatLng location,
  ) async {
    if (_isSavingLocation) return;

    _isSavingLocation = true;

    try {
      await _rideService.updateDriverLocation(
        rideId: widget.rideId,
        latitude: location.latitude,
        longitude: location.longitude,
      );
    } catch (e) {
      debugPrint('Location update failed: $e');
    } finally {
      _isSavingLocation = false;
    }
  }

  Future<void> _getRoute() async {
    final current = _currentLocation;

    if (current == null) return;

    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${current.longitude},${current.latitude};'
        '${widget.destination.longitude},'
        '${widget.destination.latitude}'
        '?overview=full&geometries=geojson',
      );

      final response = await http.get(url);

      if (response.statusCode != 200) {
        throw Exception(
          'Unable to retrieve route.',
        );
      }

      final data = jsonDecode(response.body);

      if (data['code'] != 'Ok' ||
          (data['routes'] as List).isEmpty) {
        throw Exception('No route found.');
      }

      final route = data['routes'][0];

      final coordinates =
          route['geometry']['coordinates'] as List;

      final points = coordinates.map((point) {
        return LatLng(
          (point[1] as num).toDouble(),
          (point[0] as num).toDouble(),
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _routePoints = points;
        _distanceKm =
            (route['distance'] as num).toDouble() / 1000;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Route error: $e';
      });
    }
  }

  void _checkArrival(LatLng location) {
    final distance = Geolocator.distanceBetween(
      location.latitude,
      location.longitude,
      widget.destination.latitude,
      widget.destination.longitude,
    );

    final arrived = distance <= _arrivalRadiusMeters;

    if (arrived != _hasArrived && mounted) {
      setState(() {
        _hasArrived = arrived;
      });

      if (arrived) {
        debugPrint(
          'Driver has reached the destination.',
        );
      }
    }
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Ride Navigation'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.destination,
              initialZoom: 14,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.tricora',
              ),

              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 5,
                      color: Colors.blue,
                    ),
                  ],
                ),

              MarkerLayer(
                markers: [
                  if (_currentLocation != null)
                    Marker(
                      point: _currentLocation!,
                      width: 50,
                      height: 50,
                      child: const Icon(
                        Icons.navigation,
                        color: Colors.blue,
                        size: 36,
                      ),
                    ),

                  Marker(
                    point: widget.destination,
                    width: 50,
                    height: 50,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                ],
              ),
            ],
          ),

          Positioned(
            left: 16,
            right: 16,
            top: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Destination: ${widget.destinationName}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    if (_distanceKm != null)
                      Text(
                        'Route distance: '
                        '${_distanceKm!.toStringAsFixed(2)} km',
                      ),

                    if (_isLoading)
                      const LinearProgressIndicator(),

                    if (_hasArrived)
                      const Text(
                        'You have reached the destination!',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                    if (_errorMessage != null)
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: Colors.red,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            right: 16,
            bottom: 24,
            child: FloatingActionButton(
              onPressed: () {
                if (_currentLocation != null) {
                  _mapController.move(
                    _currentLocation!,
                    16,
                  );
                }
              },
              child: const Icon(Icons.my_location),
            ),
          ),
        ],
      ),
    );
  }
}
