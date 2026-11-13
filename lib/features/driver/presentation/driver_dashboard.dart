
import 'package:flutter/material.dart';

import '../../../core/theme/tricora_theme.dart';
import '../services/driver_service.dart';

enum DriverAvailability {
  available,
  onTrip,
  offline,
}

class DriverDashboard extends StatefulWidget {
  const DriverDashboard({super.key});

  @override
  State<DriverDashboard> createState() =>
      _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  final DriverService _driverService = DriverService();

  bool _isUpdating = false;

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

  Future<void> _changeAvailability(
    String newStatus,
  ) async {
    if (_isUpdating) return;

    setState(() {
      _isUpdating = true;
    });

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
      } else if (message.contains('permission-denied')) {
        message =
            'You are not authorized to change your availability.';
      } else {
        message = 'Unable to update availability. Please try again.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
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

            if (!snapshot.hasData ||
                !snapshot.data!.exists) {
              return _buildErrorState();
            }

            final driverData = snapshot.data!.data()!;

            final String driverName =
                driverData['fullName'] ?? 'Driver';

            final String verificationStatus =
                driverData['driverVerificationStatus'] ??
                    'pending';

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
                  // WELCOME SECTION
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

                  // VERIFICATION STATUS
                  _buildVerificationCard(
                    verificationStatus,
                  ),

                  const SizedBox(height: 20),

                  // AVAILABILITY SECTION
                  _buildSectionTitle(
                    'Driver Availability',
                    'Choose your current status.',
                  ),

                  const SizedBox(height: 14),

                  _buildCurrentStatusCard(
                    availabilityStatus,
                  ),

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
                          enabled:
                              isApproved && isAccountActive,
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
                          enabled:
                              isApproved && isAccountActive,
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
                          enabled: isAccountActive,
                        ),
                      ),
                    ],
                  ),

                  if (!isApproved) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Availability can only be set to Available or On Trip after your driver account is approved.',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        height: 1.5,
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

                  // PERFORMANCE SECTION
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
                    'Trip and earnings statistics will be available once trip management is connected.',
                    style: TextStyle(
                      fontSize: 11,
                      color: TriCoraTheme.muted,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // PASSENGER REQUESTS
                  _buildSectionTitle(
                    'Passenger Requests',
                    'Review incoming ride requests.',
                  ),

                  const SizedBox(height: 14),

                  _emptyRequests(),

                  const SizedBox(height: 28),

                  // DRIVER PROFILE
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
              style: TextStyle(
                color: TriCoraTheme.muted,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {});
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(
    String title,
    String subtitle,
  ) {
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
        border: Border.all(
          color: Colors.grey.shade200,
        ),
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
      onPressed: !enabled ||
              _isUpdating ||
              isSelected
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
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: TriCoraTheme.red,
            size: 25,
          ),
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

  Widget _emptyRequests() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 42,
            color: Colors.grey,
          ),
          SizedBox(height: 12),
          Text(
            'No passenger requests yet',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: TriCoraTheme.navy,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'New ride requests will appear here when the booking system is connected.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: TriCoraTheme.muted,
              height: 1.5,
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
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
            value: _availabilityLabel(
              verificationStatus == 'approved'
                  ? 'available'
                  : 'offline',
            ).replaceFirst(
              'Available',
              'Approved',
            ).replaceFirst(
              'Offline',
              verificationStatus == 'rejected'
                  ? 'Rejected'
                  : 'Pending',
            ),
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
