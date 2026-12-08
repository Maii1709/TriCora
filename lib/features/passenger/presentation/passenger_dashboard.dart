
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'passenger_map_preview.dart';
import '../../../core/theme/tricora_theme.dart';
import '../../auth/presentation/sign_in_page.dart';
import '../../auth/services/auth_service.dart';
import '../../notifications/presentation/notification_page.dart';
import '../../notifications/services/notification_service.dart';
import '../services/driver_service.dart';
import '../services/ride_service.dart';
import 'fare_complaint_page.dart';
import 'ride_booking_page.dart';

class PassengerDashboard extends StatelessWidget {
  PassengerDashboard({super.key});

  final DriverService _driverService = DriverService();
  final RideService _rideService = RideService();
  final NotificationService _notificationService = NotificationService();

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Are you sure you want to log out of your Passenger account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: TriCoraTheme.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await AuthService().signOut();

      if (!context.mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const SignInPage(),
        ),
        (route) => false,
      );
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to log out. Please try again.'),
        ),
      );
    }
  }

  void _openNotifications(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationPage(),
      ),
    );
  }

  Widget _notificationButton(BuildContext context) {
    return StreamBuilder<int>(
      stream: _notificationService.getUnreadCount(),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;

        return IconButton(
          tooltip: 'Notifications',
          onPressed: () => _openNotifications(context),
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none,
                color: TriCoraTheme.navy,
                size: 27,
              ),
              if (unreadCount > 0)
                Positioned(
                  right: -7,
                  top: -6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(
                      minWidth: 17,
                      minHeight: 17,
                    ),
                    decoration: const BoxDecoration(
                      color: TriCoraTheme.red,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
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
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'TRI',
                style: TextStyle(
                  color: TriCoraTheme.navy,
                  fontWeight: FontWeight.w900,
                ),
              ),
              TextSpan(
                text: 'CORA',
                style: TextStyle(
                  color: TriCoraTheme.red,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        actions: [
          _notificationButton(context),
          IconButton(
            tooltip: 'Log out',
            onPressed: () => _logout(context),
            icon: const Icon(
              Icons.logout,
              color: TriCoraTheme.red,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hello, Passenger!',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: TriCoraTheme.navy,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Where would you like to go today?',
                style: TextStyle(
                  color: TriCoraTheme.muted,
                ),
              ),

              const SizedBox(height: 22),

              // BOOKING SHORTCUT
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RideBookingPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.local_taxi),
                  label: const Text('Book TriCora!'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TriCoraTheme.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // OPENSTREETMAP PREVIEW
              const PassengerMapPreview(),

              const SizedBox(height: 28),

              // MY RIDE REQUESTS
              _sectionTitle(
                'My Ride Requests',
                'Track your bookings and their latest status.',
              ),
              const SizedBox(height: 12),

              _buildMyRides(),

              const SizedBox(height: 28),

              // AVAILABLE DRIVERS
              _sectionTitle(
                'Nearby Tricycles',
                'Approved drivers currently available.',
              ),
              const SizedBox(height: 12),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _driverService.getAvailableDrivers(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _messageCard(
                      Icons.error_outline,
                      'Unable to load available drivers.',
                    );
                  }

                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: TriCoraTheme.red,
                        ),
                      ),
                    );
                  }

                  final drivers = snapshot.data?.docs ?? [];

                  if (drivers.isEmpty) {
                    return _messageCard(
                      Icons.local_taxi_outlined,
                      'No available drivers right now. Please check again later.',
                    );
                  }

                  return Column(
                    children: drivers.map((document) {
                      final driver = document.data();

                      return _buildDriverCard(
                        name: driver['fullName']?.toString() ??
                            'Registered Driver',
                        vehicle: driver['vehicleType']?.toString() ??
                            'Tricycle',
                        plate: driver['vehiclePlate']?.toString() ??
                            'Not provided',
                      );
                    }).toList(),
                  );
                },
              ),

              const SizedBox(height: 30),

              const Center(
                child: Text(
                  'TriCora • Tawi-Tawi Transportation',
                  style: TextStyle(
                    fontSize: 11,
                    color: TriCoraTheme.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMyRides() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _rideService.getPassengerRides(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('PASSENGER RIDE ERROR: ${snapshot.error}');

          return _messageCard(
            Icons.error_outline,
            'Firestore Error: ${snapshot.error}',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(
                color: TriCoraTheme.red,
              ),
            ),
          );
        }

        final rides = snapshot.data?.docs ?? [];

        if (rides.isEmpty) {
          return _messageCard(
            Icons.receipt_long_outlined,
            'You have no ride requests yet. Book a tricycle to get started.',
          );
        }

        return Column(
          children: rides.map((document) {
            final ride = document.data();
            final status = ride['status']?.toString() ?? 'pending';

            return _buildRideCard(
              context: context,
              rideId: document.id,
              ride: ride,
              status: status,
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildRideCard({
    required BuildContext context,
    required String rideId,
    required Map<String, dynamic> ride,
    required String status,
  }) {
    final Color color = _statusColor(status);

    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RideStatusPage(rideId: rideId),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: TriCoraTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_taxi,
                  color: TriCoraTheme.red,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ride['driverName']?.toString() ?? 'Driver',
                    style: const TextStyle(
                      color: TriCoraTheme.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _rideLocation(
              Icons.my_location,
              'Pickup',
              ride['pickupLocation']?.toString() ?? '',
              Colors.green,
            ),
            const SizedBox(height: 10),
            _rideLocation(
              Icons.location_on_outlined,
              'Destination',
              ride['destination']?.toString() ?? '',
              TriCoraTheme.red,
            ),

            // REPORT FARE PROBLEM FOR COMPLETED RIDES
            if (status == 'completed') ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FareComplaintPage(
                          rideId: rideId,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.report_problem_outlined),
                  label: const Text('Report Fare Problem'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: TriCoraTheme.red,
                    side: const BorderSide(
                      color: TriCoraTheme.red,
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 10),
            const Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'View ride details',
                  style: TextStyle(
                    color: TriCoraTheme.red,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                SizedBox(width: 5),
                Icon(
                  Icons.arrow_forward,
                  color: TriCoraTheme.red,
                  size: 15,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _rideLocation(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: TriCoraTheme.muted,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value.isEmpty ? 'Not provided' : value,
                style: const TextStyle(
                  color: TriCoraTheme.navy,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'declined':
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'accepted':
        return 'ACCEPTED';
      case 'completed':
        return 'COMPLETED';
      case 'declined':
        return 'DECLINED';
      case 'cancelled':
        return 'CANCELLED';
      default:
        return 'PENDING';
    }
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: TriCoraTheme.navy,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: TriCoraTheme.muted,
          ),
        ),
      ],
    );
  }

  Widget _messageCard(IconData icon, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 38,
            color: TriCoraTheme.muted,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverCard({
    required String name,
    required String vehicle,
    required String plate,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE8E8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.directions_car,
              color: TriCoraTheme.red,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: TriCoraTheme.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  vehicle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: TriCoraTheme.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Plate: $plate',
                  style: const TextStyle(
                    fontSize: 11,
                    color: TriCoraTheme.muted,
                  ),
                ),
                const SizedBox(height: 5),
                const Row(
                  children: [
                    Icon(
                      Icons.circle,
                      color: Colors.green,
                      size: 9,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Available',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
