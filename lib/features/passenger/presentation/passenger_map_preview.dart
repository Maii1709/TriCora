
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/tricora_theme.dart';

class PassengerMapPreview extends StatefulWidget {
  final bool fullScreen;

  const PassengerMapPreview({
    super.key,
    this.fullScreen = false,
  });

  @override
  State<PassengerMapPreview> createState() =>
      _PassengerMapPreviewState();
}

class _PassengerMapPreviewState extends State<PassengerMapPreview> {
  static const LatLng bongaoCenter = LatLng(5.0300, 119.7730);

  final MapController _mapController = MapController();

  LatLng? _passengerLocation;
  bool _isLocating = false;

  final Stream<QuerySnapshot<Map<String, dynamic>>> _driversStream =
      FirebaseFirestore.instance
          .collection('driver_public_profiles')
          .where('verificationStatus', isEqualTo: 'approved')
          .where('availabilityStatus', isEqualTo: 'available')
          .snapshots();

  Future<void> _getPassengerLocation() async {
    if (_isLocating) return;

    setState(() {
      _isLocating = true;
    });

    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception(
          'Please enable your device location service.',
        );
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw Exception('Location permission was denied.');
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permission is permanently denied. '
          'Please allow it in your browser or device settings.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );

      if (!mounted) return;

      final currentLocation = LatLng(
        position.latitude,
        position.longitude,
      );

      setState(() {
        _passengerLocation = currentLocation;
      });

      _mapController.move(currentLocation, 16);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your current location was found!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: TriCoraTheme.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  List<Marker> _buildDriverMarkers(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    final markers = <Marker>[];

    for (final document in documents) {
      final driver = document.data();

      final latitude = driver['latitude'];
      final longitude = driver['longitude'];

      if (latitude is! num || longitude is! num) {
        continue;
      }

      if (latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        continue;
      }

      markers.add(
        Marker(
          point: LatLng(
            latitude.toDouble(),
            longitude.toDouble(),
          ),
          width: 48,
          height: 55,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.electric_rickshaw,
                color: TriCoraTheme.red,
                size: 35,
              ),
              Icon(
                Icons.circle,
                color: TriCoraTheme.red,
                size: 8,
              ),
            ],
          ),
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.fullScreen ? null : 260,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFE5EAF0),
        borderRadius: widget.fullScreen
            ? BorderRadius.zero
            : BorderRadius.circular(18),
        border: widget.fullScreen
            ? null
            : Border.all(color: TriCoraTheme.border),
      ),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: bongaoCenter,
              initialZoom: 13,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.tricora',
              ),

              // LIVE AVAILABLE DRIVER MARKERS
              StreamBuilder<
                  QuerySnapshot<Map<String, dynamic>>>(
                stream: _driversStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    debugPrint(
                      'DRIVER MAP ERROR: ${snapshot.error}',
                    );
                    return const MarkerLayer(markers: []);
                  }

                  final documents = snapshot.data?.docs ?? [];

                  return MarkerLayer(
                    markers: _buildDriverMarkers(documents),
                  );
                },
              ),

              // PASSENGER LOCATION MARKER
              // Only show after the user taps the Locate Me button
              // and the device location is successfully retrieved.
              if (_passengerLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _passengerLocation!,
                      width: 48,
                      height: 48,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Container(
                            width: 17,
                            height: 17,
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 5,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

              ExpandableAttributionLayer(
                alignment: Alignment.bottomRight,
                expandedBuilder: (context) {
                  return Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.black87,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          // LOCATION LABEL: hidden on the full-screen Home map because the
          // floating welcome banner occupies this top-left area.
          if (!widget.fullScreen)
          // LOCATION LABEL
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _passengerLocation == null
                          ? Icons.location_on
                          : Icons.my_location,
                      color: _passengerLocation == null
                          ? TriCoraTheme.red
                          : Colors.blue,
                      size: 17,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _passengerLocation == null
                          ? 'Bongao, Tawi-Tawi'
                          : 'Your current location',
                      style: const TextStyle(
                        color: TriCoraTheme.navy,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
  

          // LOCATE-ME BUTTON
          // Keep this below the floating welcome banner so it remains tappable.
          Positioned(
            right: 12,
            top: 108,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              elevation: 3,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _isLocating
                    ? null
                    : _getPassengerLocation,
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: Center(
                    child: _isLocating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            Icons.my_location,
                            color: TriCoraTheme.navy,
                            size: 23,
                          ),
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
