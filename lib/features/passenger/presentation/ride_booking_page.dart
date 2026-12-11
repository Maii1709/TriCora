
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/tricora_theme.dart';
import '../services/ride_service.dart';

class RideBookingPage extends StatefulWidget {
  const RideBookingPage({super.key});

  @override
  State<RideBookingPage> createState() => _RideBookingPageState();
}

class _RideBookingPageState extends State<RideBookingPage> {
  final RideService _rideService = RideService();
  final TextEditingController _pickupController =
      TextEditingController();
  final TextEditingController _destinationController =
      TextEditingController();

  String? _selectedDriverId;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  void _swapLocations() {
    final pickup = _pickupController.text;
    final destination = _destinationController.text;

    setState(() {
      _pickupController.text = destination;
      _destinationController.text = pickup;
    });
  }

  String _normalizeLocation(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  }

  Map<String, dynamic>? _findMatchingFareGuide(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> fareGuides,
  ) {
    final pickup = _normalizeLocation(_pickupController.text);
    final destination =
        _normalizeLocation(_destinationController.text);

    if (pickup.isEmpty || destination.isEmpty) return null;

    for (final document in fareGuides) {
      final fare = document.data();

      final origin =
          _normalizeLocation((fare['origin'] ?? '').toString());
      final target =
          _normalizeLocation((fare['destination'] ?? '').toString());

      if (pickup == origin && destination == target) {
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

  Future<void> _submitBooking() async {
    final pickup = _pickupController.text.trim();
    final destination = _destinationController.text.trim();

    if (pickup.length < 3 || destination.length < 3) {
      _showMessage('Please enter your pickup and destination.');
      return;
    }

    if (pickup.toLowerCase() == destination.toLowerCase()) {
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
      );

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RideStatusPage(rideId: rideId),
        ),
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to book your ride: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildFareGuideSection() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('fare_guides')
          .where('isActive', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Fare information is currently unavailable. '
                'Please try again later.',
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Loading fare guides...'),
                  ),
                ],
              ),
            ),
          );
        }

        final fareGuides = snapshot.data?.docs ?? [];
        final matchingFare = _findMatchingFareGuide(fareGuides);

        if (_pickupController.text.trim().isEmpty ||
            _destinationController.text.trim().isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: TriCoraTheme.red,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Enter your pickup and destination to check '
                      'the suggested fare.',
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (matchingFare == null) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.orange,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No active fare guide matches this exact route. '
                      'Please confirm the fare with your driver before '
                      'starting the trip.',
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Card(
          color: Colors.green.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.price_check,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Suggested Fare Range',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            Colors.green.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Active Guide',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  "${matchingFare['origin']} → "
                  "${matchingFare['destination']}",
                  style: const TextStyle(
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '₱${_formatFare(matchingFare['minimumFare'])} – '
                  '₱${_formatFare(matchingFare['maximumFare'])}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'This is the suggested fare range set by the '
                  'TriCora Admin. Confirm the final fare with your '
                  'driver before the trip.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Removed the inner AppBar to avoid the duplicate
      // "Book a Ride" and "Book a Tricycle" headings.
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Where are you going?',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: TriCoraTheme.navy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter your pickup point and destination.',
              style: TextStyle(
                color: TriCoraTheme.muted,
              ),
            ),
            const SizedBox(height: 24),

            TextField(
              controller: _pickupController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Pickup Location',
                hintText: 'Enter your pickup landmark',
                prefixIcon: const Icon(
                  Icons.my_location,
                  color: Colors.green,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: _swapLocations,
                tooltip: 'Swap locations',
                icon: const Icon(Icons.swap_vert),
              ),
            ),

            TextField(
              controller: _destinationController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Destination',
                hintText: 'Enter your destination',
                prefixIcon: const Icon(
                  Icons.location_on,
                  color: Colors.red,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 16),

            _buildFareGuideSection(),

            const SizedBox(height: 28),

            const Text(
              'Available Drivers',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: TriCoraTheme.navy,
              ),
            ),

            const SizedBox(height: 12),

            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _rideService.getAvailableDrivers(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text(
                    'Unable to load available drivers.',
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final drivers = snapshot.data?.docs ?? [];

                if (drivers.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No available drivers at the moment. '
                        'Please try again later.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (_selectedDriverId != null &&
                    !drivers.any(
                      (driver) => driver.id == _selectedDriverId,
                    )) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() {
                        _selectedDriverId = null;
                      });
                    }
                  });
                }

                return RadioGroup<String>(
                  groupValue: _selectedDriverId,
                  onChanged: (value) {
                    setState(() {
                      _selectedDriverId = value;
                    });
                  },
                  child: Column(
                    children: drivers.map((document) {
                      final data = document.data();

                      final name = data['fullName'] ?? 'Driver';
                      final vehicleType =
                          data['vehicleType'] ?? 'Tricycle';
                      final plate =
                          data['vehiclePlate'] ?? 'Not provided';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: RadioListTile<String>(
                          value: document.id,
                          activeColor: TriCoraTheme.red,
                          title: Text(
                            name.toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            '$vehicleType • $plate',
                          ),
                          secondary: const CircleAvatar(
                            child: Icon(
                              Icons.electric_rickshaw,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed:
                    _isSubmitting ? null : _submitBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: TriCoraTheme.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSubmitting
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                      )
                    : const Text(
                        'Request a Tricycle',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// RIDE STATUS PAGE

class RideStatusPage extends StatelessWidget {
  final String rideId;

  const RideStatusPage({
    super.key,
    required this.rideId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride Status'),
        backgroundColor: TriCoraTheme.red,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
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
                ),
              ),

              const SizedBox(height: 8),

              Text(
                _statusDescription(status.toString()),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 28),

              _detailCard(
                'Driver',
                ride['driverName'] ?? 'Driver',
              ),
              _detailCard(
                'Vehicle',
                ride['vehicleType'] ?? 'Tricycle',
              ),
              _detailCard(
                'Plate Number',
                ride['vehiclePlate'] ?? 'Not provided',
              ),
              _detailCard(
                'Pickup',
                ride['pickupLocation'] ?? '',
              ),
              _detailCard(
                'Destination',
                ride['destination'] ?? '',
              ),

              const SizedBox(height: 24),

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
                    backgroundColor: Colors.red,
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
