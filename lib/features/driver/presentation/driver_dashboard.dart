
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/tricora_theme.dart';
import '../../auth/presentation/sign_in_page.dart';
import '../../auth/services/auth_service.dart';
import '../../passenger/services/ride_service.dart';
import '../../notifications/presentation/notification_page.dart';
import '../../notifications/services/notification_service.dart';
import '../services/driver_service.dart';

class DriverDashboard extends StatefulWidget {
  const DriverDashboard({super.key});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  final DriverService _driverService = DriverService();
  final RideService _rideService = RideService();
  final NotificationService _notificationService = NotificationService();

  bool _isUpdating = false;
  final Set<String> _processingRequests = {};

  String get _driverId {
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationPage(),
      ),
    );
  }

  Widget _notificationButton() {
    return StreamBuilder<int>(
      stream: _notificationService.getUnreadCount(),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;

        return IconButton(
          tooltip: 'Notifications',
          onPressed: _openNotifications,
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

  String _availabilityLabel(String status) {
    switch (status) {
      case 'available':
        return 'Available';
      case 'on_trip':
        return 'On Trip';
      default:
        return 'Offline';
    }
  }

  Color _availabilityColor(String status) {
    switch (status) {
      case 'available':
        return Colors.green;
      case 'on_trip':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _availabilityIcon(String status) {
    switch (status) {
      case 'available':
        return Icons.check_circle_outline;
      case 'on_trip':
        return Icons.directions_car;
      default:
        return Icons.power_settings_new;
    }
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text(
          'Are you sure you want to log out of your Driver account?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: TriCoraTheme.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;

    try {
      await AuthService().signOut();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const SignInPage(),
        ),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to log out. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _changeAvailability(String newStatus) async {
    if (_isUpdating) return;

    setState(() => _isUpdating = true);

    try {
      await _driverService.updateAvailability(newStatus);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Availability updated to ${_availabilityLabel(newStatus)}.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      String message = error.toString();

      if (message.contains('must be approved')) {
        message =
            'Your driver account is still pending verification.';
      } else if (message.contains('not active')) {
        message = 'Your account is not active.';
      } else {
        message =
            'Unable to update availability. Please try again.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  Future<void> _handleRideRequest({
    required String rideId,
    required bool accept,
  }) async {
    if (_processingRequests.contains(rideId)) return;

    setState(() => _processingRequests.add(rideId));

    try {
      if (accept) {
        await _rideService.acceptRideRequest(rideId);
      } else {
        await _rideService.declineRideRequest(rideId);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'Ride request accepted. You are now on trip.'
                : 'Ride request declined.',
          ),
          backgroundColor:
              accept ? Colors.green : Colors.orange,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processingRequests.remove(rideId));
      }
    }
  }

  // COMPLETE AN ACTIVE RIDE
  Future<void> _handleCompleteRide(String rideId) async {
    if (_processingRequests.contains(rideId)) return;

    final shouldComplete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Complete Ride'),
        content: const Text(
          'Are you sure the passenger has reached the destination '
          'and the ride is complete?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Not Yet'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Complete Ride'),
          ),
        ],
      ),
    );

    if (shouldComplete != true || !mounted) return;

    setState(() => _processingRequests.add(rideId));

    try {
      await _rideService.completeRide(rideId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ride completed successfully. You are now available again.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processingRequests.remove(rideId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Row(
          children: [
            Icon(
              Icons.directions_car_filled_outlined,
              color: TriCoraTheme.red,
              size: 27,
            ),
            SizedBox(width: 10),
            Text.rich(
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
              style: TextStyle(fontSize: 20),
            ),
          ],
        ),
        actions: [
          _notificationButton(),
          IconButton(
            onPressed: _logout,
            tooltip: 'Logout',
            icon: const Icon(
              Icons.logout,
              color: TriCoraTheme.red,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder(
          stream: _driverService.getDriverProfile(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _buildErrorState();
            }

            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: TriCoraTheme.red,
                ),
              );
            }

            if (!snapshot.hasData || !snapshot.data!.exists) {
              return _buildErrorState();
            }

            final driverData = snapshot.data!.data()!;

            final String driverName =
                driverData['fullName'] ?? 'Driver';
            final String verificationStatus =
                driverData['driverVerificationStatus'] ?? 'pending';
            final String availabilityStatus =
                driverData['availabilityStatus'] ?? 'offline';
            final String accountStatus =
                driverData['accountStatus'] ?? 'unknown';
            final String vehicleType =
                driverData['vehicleType'] ?? 'Not provided';
            final String vehiclePlate =
                driverData['vehiclePlate'] ?? 'Not provided';

            final bool isApproved =
                verificationStatus == 'approved';
            final bool isAccountActive =
                accountStatus == 'active';

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DRIVER DASHBOARD',
                    style: TextStyle(
                      color: TriCoraTheme.red,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Welcome, $driverName!',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: TriCoraTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Manage your availability and monitor your trips.',
                    style: TextStyle(
                      color: TriCoraTheme.muted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),

                  _buildVerificationCard(verificationStatus),
                  const SizedBox(height: 20),

                  _buildSectionTitle(
                    'Driver Availability',
                    'Choose your current status.',
                  ),
                  const SizedBox(height: 14),

                  _buildCurrentStatusCard(availabilityStatus),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: _availabilityButton(
                          label: 'Available',
                          status: 'available',
                          currentStatus: availabilityStatus,
                          color: Colors.green,
                          icon: Icons.check_circle_outline,
                          enabled: isApproved &&
                              isAccountActive &&
                              availabilityStatus != 'on_trip',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _availabilityButton(
                          label: 'On Trip',
                          status: 'on_trip',
                          currentStatus: availabilityStatus,
                          color: Colors.orange,
                          icon: Icons.directions_car,
                          enabled: isApproved &&
                              isAccountActive,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _availabilityButton(
                          label: 'Offline',
                          status: 'offline',
                          currentStatus: availabilityStatus,
                          color: Colors.grey,
                          icon: Icons.power_settings_new,
                          enabled: isAccountActive &&
                              availabilityStatus != 'on_trip',
                        ),
                      ),
                    ],
                  ),

                  if (!isApproved) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'You can become available after your driver account is approved.',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],

                  if (availabilityStatus == 'on_trip') ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Complete your active ride before changing your availability.',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                      ),
                    ),
                  ],

                  if (_isUpdating) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(
                      color: TriCoraTheme.red,
                    ),
                  ],

                  const SizedBox(height: 28),

                  // ACTIVE RIDE SECTION
                  _buildSectionTitle(
                    'Active Ride',
                    'Manage your currently accepted passenger ride.',
                  ),
                  const SizedBox(height: 14),
                  _buildActiveRide(),

                  const SizedBox(height: 28),

                  _buildSectionTitle(
                    "Today's Performance",
                    'Your driving activity summary.',
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          title: 'Daily Earnings',
                          value: '₱0.00',
                          icon: Icons.payments_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _statCard(
                          title: 'Trips Completed',
                          value: '0',
                          icon: Icons.route_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Trip and earnings statistics will be available once trip tracking is connected.',
                    style: TextStyle(
                      fontSize: 11,
                      color: TriCoraTheme.muted,
                    ),
                  ),

                  const SizedBox(height: 28),

                  _buildSectionTitle(
                    'Passenger Requests',
                    'Review incoming ride requests.',
                  ),
                  const SizedBox(height: 14),

                  _buildPassengerRequests(availabilityStatus),

                  const SizedBox(height: 28),

                  _buildSectionTitle(
                    'Driver Profile',
                    'Your registered account information.',
                  ),
                  const SizedBox(height: 14),

                  _buildProfileCard(
                    driverName: driverName,
                    email: driverData['email'] ?? 'Not provided',
                    mobileNumber:
                        driverData['mobileNumber'] ?? 'Not provided',
                    vehicleType: vehicleType,
                    vehiclePlate: vehiclePlate,
                    verificationStatus: verificationStatus,
                  ),

                  const SizedBox(height: 30),
                  Center(
                    child: Text(
                      'TriCora • Tawi-Tawi Transportation',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // DISPLAY THE DRIVER'S ACCEPTED RIDE
  Widget _buildActiveRide() {
    if (_driverId.isEmpty) {
      return _requestMessage(
        'Please sign in again to view your active ride.',
        Icons.lock_outline,
      );
    }

    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('rides')
          .where('driverId', isEqualTo: _driverId)
          .where('status', isEqualTo: 'accepted')
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _requestMessage(
            'Unable to load your active ride. Check Firestore permissions.',
            Icons.error_outline,
          );
        }

        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: TriCoraTheme.red,
            ),
          );
        }

        final rides = snapshot.data?.docs ?? [];

        if (rides.isEmpty) {
          return _requestMessage(
            'You have no active rides. Accepted rides will appear here.',
            Icons.directions_car_outlined,
          );
        }

        final document = rides.first;
        final ride = document.data();
        final rideId = document.id;

        final isProcessing =
            _processingRequests.contains(rideId);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.orange.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.directions_car,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'CURRENT PASSENGER RIDE',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: TriCoraTheme.navy,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'ACCEPTED',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 26),

              _requestLocationRow(
                Icons.person_outline,
                'Passenger',
                ride['passengerName']?.toString() ?? 'Passenger',
                TriCoraTheme.red,
              ),
              const SizedBox(height: 12),

              _requestLocationRow(
                Icons.phone_outlined,
                'Mobile Number',
                ride['passengerMobile']?.toString() ??
                    'Not provided',
                TriCoraTheme.navy,
              ),
              const SizedBox(height: 12),

              _requestLocationRow(
                Icons.my_location,
                'Pickup',
                ride['pickupLocation']?.toString() ??
                    'Not provided',
                Colors.green,
              ),
              const SizedBox(height: 12),

              _requestLocationRow(
                Icons.location_on_outlined,
                'Destination',
                ride['destination']?.toString() ??
                    'Not provided',
                TriCoraTheme.red,
              ),

              const SizedBox(height: 20),

              if (isProcessing)
                const Column(
                  children: [
                    LinearProgressIndicator(
                      color: Colors.green,
                    ),
                    SizedBox(height: 8),
                    Text('Completing ride...'),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _handleCompleteRide(rideId),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Complete Ride'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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

  Widget _buildPassengerRequests(String availabilityStatus) {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _rideService.getDriverRequests(),
      builder: (context, snapshot) {
      if (snapshot.hasError) {
  debugPrint(
    'PASSENGER REQUEST ERROR: ${snapshot.error}',
  );

  return _requestMessage(
    'Firestore Error: ${snapshot.error}',
    Icons.error_outline,
  );
}

        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(
                color: TriCoraTheme.red,
              ),
            ),
          );
        }

        final requests = snapshot.data?.docs ?? [];

        if (requests.isEmpty) {
          return _requestMessage(
            'No passenger requests yet. New ride requests will appear here.',
            Icons.inbox_outlined,
          );
        }

        return Column(
          children: requests.map((document) {
            final ride = document.data();
            final rideId = document.id;
            final isProcessing =
                _processingRequests.contains(rideId);

            return _requestCard(
              rideId: rideId,
              ride: ride,
              isProcessing: isProcessing,
              canAccept: availabilityStatus == 'available',
            );
          }).toList(),
        );
      },
    );
  }

  Widget _requestCard({
    required String rideId,
    required Map<String, dynamic> ride,
    required bool isProcessing,
    required bool canAccept,
  }) {
    final passengerName =
        ride['passengerName']?.toString() ?? 'Passenger';
    final passengerMobile =
        ride['passengerMobile']?.toString() ?? 'Not provided';
    final pickup =
        ride['pickupLocation']?.toString() ?? 'Not provided';
    final destination =
        ride['destination']?.toString() ?? 'Not provided';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFFFE8E8),
                child: Icon(
                  Icons.person_outline,
                  color: TriCoraTheme.red,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      passengerName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: TriCoraTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      passengerMobile,
                      style: const TextStyle(
                        fontSize: 12,
                        color: TriCoraTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'PENDING',
                  style: TextStyle(
                    color: Colors.orange,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 26),
          _requestLocationRow(
            Icons.my_location,
            'Pickup',
            pickup,
            Colors.green,
          ),
          const SizedBox(height: 12),
          _requestLocationRow(
            Icons.location_on_outlined,
            'Destination',
            destination,
            TriCoraTheme.red,
          ),
          const SizedBox(height: 18),

          if (isProcessing)
            const LinearProgressIndicator(
              color: TriCoraTheme.red,
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _handleRideRequest(
                      rideId: rideId,
                      accept: false,
                    ),
                    icon: const Icon(Icons.close),
                    label: const Text('Decline'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: canAccept
                        ? () => _handleRideRequest(
                              rideId: rideId,
                              accept: true,
                            )
                        : null,
                    icon: const Icon(Icons.check),
                    label: const Text('Accept'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),

          if (!canAccept && !isProcessing) ...[
            const SizedBox(height: 8),
            const Text(
              'Set your availability to Available before accepting a request.',
              style: TextStyle(
                color: Colors.orange,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _requestLocationRow(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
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
                value,
                style: const TextStyle(
                  color: TriCoraTheme.navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _requestMessage(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: Colors.grey),
          const SizedBox(height: 12),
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

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 48,
            ),
            const SizedBox(height: 12),
            const Text(
              'Unable to load driver profile.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please check your internet connection and Firestore permissions.',
              textAlign: TextAlign.center,
              style: TextStyle(color: TriCoraTheme.muted),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() {}),
              child: const Text('Retry'),
            ),
          ],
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
          style: const TextStyle(
            fontSize: 18,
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

  Widget _buildVerificationCard(String status) {
    final bool approved = status == 'approved';
    final Color statusColor = approved
        ? Colors.green
        : status == 'rejected'
            ? Colors.red
            : Colors.orange;

    final String label = status == 'approved'
        ? 'Verified Driver'
        : status == 'rejected'
            ? 'Verification Rejected'
            : 'Verification Pending';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            approved
                ? Icons.verified_outlined
                : Icons.info_outline,
            color: statusColor,
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  approved
                      ? 'Your driver account has been approved.'
                      : status == 'rejected'
                          ? 'Please contact the terminal operator for assistance.'
                          : 'Your driver application is awaiting approval.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: TriCoraTheme.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStatusCard(String status) {
    final color = _availabilityColor(status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(
            _availabilityIcon(status),
            color: color,
            size: 28,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Current Status',
              style: TextStyle(
                color: TriCoraTheme.navy,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _availabilityLabel(status),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _availabilityButton({
    required String label,
    required String status,
    required String currentStatus,
    required Color color,
    required IconData icon,
    required bool enabled,
  }) {
    final bool isSelected = currentStatus == status;

    return OutlinedButton(
      onPressed: !enabled || _isUpdating || isSelected
          ? null
          : () => _changeAvailability(status),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          vertical: 13,
          horizontal: 4,
        ),
        backgroundColor:
            isSelected ? color.withValues(alpha: 0.1) : Colors.white,
        foregroundColor: color,
        side: BorderSide(
          color: isSelected ? color : Colors.grey.shade300,
          width: isSelected ? 1.5 : 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: TriCoraTheme.red, size: 25),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: TriCoraTheme.navy,
              fontWeight: FontWeight.w900,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard({
    required String driverName,
    required String email,
    required String mobileNumber,
    required String vehicleType,
    required String vehiclePlate,
    required String verificationStatus,
  }) {
    final verificationLabel = verificationStatus == 'approved'
        ? 'Approved'
        : verificationStatus == 'rejected'
            ? 'Rejected'
            : 'Pending';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _ProfileRow(
            icon: Icons.person_outline,
            label: 'Driver Name',
            value: driverName,
          ),
          const Divider(height: 24),
          _ProfileRow(
            icon: Icons.email_outlined,
            label: 'Email',
            value: email,
          ),
          const Divider(height: 24),
          _ProfileRow(
            icon: Icons.phone_outlined,
            label: 'Mobile Number',
            value: mobileNumber,
          ),
          const Divider(height: 24),
          _ProfileRow(
            icon: Icons.two_wheeler_outlined,
            label: 'Vehicle Type',
            value: vehicleType,
          ),
          const Divider(height: 24),
          _ProfileRow(
            icon: Icons.confirmation_number_outlined,
            label: 'Vehicle Plate',
            value: vehiclePlate,
          ),
          const Divider(height: 24),
          _ProfileRow(
            icon: Icons.verified_user_outlined,
            label: 'Verification',
            value: verificationLabel,
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: TriCoraTheme.muted,
          size: 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: TriCoraTheme.navy,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
