
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../driver/services/driver_avatar_service.dart';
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


class PassengerDashboard extends StatefulWidget {
  const PassengerDashboard({super.key});

  @override
  State<PassengerDashboard> createState() => _PassengerDashboardState();
}

class _PassengerDashboardState extends State<PassengerDashboard> {
  final DriverService _driverService = DriverService();
  final DriverAvatarService _avatarService = DriverAvatarService();
  final RideService _rideService = RideService();
  final NotificationService _notificationService = NotificationService();

  int _selectedIndex = 0;

  static const Color brandRed = Color(0xFFBE0021);
  static const Color background = Color(0xFFF7F8FA);

  final List<String> _titles = [
    'Home',
    'Book a Ride',
    'My Rides',
    'Notifications',
    'My Profile',
  ];

  Future<void> _logout() async {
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
              backgroundColor: brandRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await AuthService().signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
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
        ),
      );
    }
  }

  void _selectPage(int index) {
    setState(() => _selectedIndex = index);
  }

  Widget _buildPage() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomePage();
      case 1:
        return const RideBookingPage();
      case 2:
        return _buildRidesPage();
      case 3:
        return const NotificationPage();
      case 4:
        return _buildProfilePage();
      default:
        return _buildHomePage();
    }
  }


@override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: const Color(0xFFF3F5F8),

    // MATCH THE DRIVER DASHBOARD HEADER
    appBar: AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      centerTitle: false,
      titleSpacing: 16,
      title: Row(
        children: [
          Image.asset(
            'assets/images/logo.png',
            width: 30,
            height: 30,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 9),

          const Text.rich(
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
            style: TextStyle(
              fontSize: 19,
              letterSpacing: -0.5,
            ),
          ),

          const Spacer(),

          Text(
            _titles[_selectedIndex],
            style: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),

      actions: [
        // NOTIFICATIONS WITH UNREAD COUNT
        StreamBuilder<int>(
          stream: _notificationService.getUnreadCount(),
          builder: (context, snapshot) {
            final count = snapshot.data ?? 0;

            return IconButton(
              tooltip: 'Notifications',
              onPressed: () => _selectPage(3),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.notifications_none,
                    color: TriCoraTheme.navy,
                    size: 27,
                  ),

                  if (count > 0)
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
                            count > 99 ? '99+' : '$count',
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
        ),

        // LOGOUT
        IconButton(
          tooltip: 'Logout',
          onPressed: _logout,
          icon: const Icon(
            Icons.logout,
            color: TriCoraTheme.red,
            size: 23,
          ),
        ),

        const SizedBox(width: 6),
      ],
    ),

    // PAGE CONTENT
    body: SafeArea(
      child: _buildPage(),
    ),

    // PASSENGER BOTTOM NAVIGATION
    bottomNavigationBar: NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: _selectPage,
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFFFE8EC),
      elevation: 0,
      height: 68,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(
            Icons.home,
            color: TriCoraTheme.red,
          ),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.local_taxi_outlined),
          selectedIcon: Icon(
            Icons.local_taxi,
            color: TriCoraTheme.red,
          ),
          label: 'Book',
        ),
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(
            Icons.receipt_long,
            color: TriCoraTheme.red,
          ),
          label: 'My Rides',
        ),
        NavigationDestination(
          icon: Icon(Icons.notifications_none),
          selectedIcon: Icon(
            Icons.notifications,
            color: TriCoraTheme.red,
          ),
          label: 'Alerts',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(
            Icons.person,
            color: TriCoraTheme.red,
          ),
          label: 'Profile',
        ),
      ],
    ),
  );
}

  // HOME PAGE
 
  // HOME PAGE

  // HOME PAGE
  Widget _buildHomePage() {
    return SingleChildScrollView(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // WELCOME HEADER WITH SOFT GRADIENT
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 30),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFDDE4),
                  Color(0xFFFFEDF0),
                  Color(0xFFF3F5F8),
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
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
                const SizedBox(height: 7),
                const Text(
                  'Where would you like to go today?',
                  style: TextStyle(
                    color: TriCoraTheme.muted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          // DASHBOARD CONTENT
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // BOOKING SHORTCUT
                Material(
                  color: brandRed,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    onTap: () => _selectPage(1),
                    borderRadius: BorderRadius.circular(18),
                    child: const Padding(
                      padding: EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Need a ride?',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Book your TriCora tricycle now.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // YOUR LOCATION PANEL
                _featurePanel(
                  title: 'Your Location',
                  subtitle: 'Check the map before booking your ride.',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: const PassengerMapPreview(),
                  ),
                ),

                const SizedBox(height: 16),

                // NEARBY TRICYCLES PANEL
                _featurePanel(
                  title: 'Nearby Tricycles',
                  subtitle: 'Approved drivers currently available.',
                  child: _buildAvailableDrivers(),
                ),

                const SizedBox(height: 16),

                // QUICK ACCESS PANEL
                _featurePanel(
                  title: 'Quick Access',
                  subtitle: 'Manage your passenger account.',
                  child: Column(
                    children: [
                      _quickAction(
                        Icons.receipt_long_outlined,
                        'My Rides',
                        'View your ride requests and history.',
                        () => _selectPage(2),
                      ),
                      const SizedBox(height: 10),
                      _quickAction(
                        Icons.notifications_outlined,
                        'Notifications',
                        'Check your latest ride updates.',
                        () => _selectPage(3),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                const Center(
                  child: Text(
                    'TriCora • Tawi-Tawi Transportation',
                    style: TextStyle(
                      color: TriCoraTheme.muted,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildAvailableDrivers() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _driverService.getAvailableDrivers(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _messageCard(
            Icons.error_outline,
            'Unable to load available drivers.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(color: brandRed),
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
  name: driver['fullName']?.toString() ?? 'Registered Driver',
  vehicle: driver['vehicleType']?.toString() ?? 'Tricycle',
  plate: driver['vehiclePlate']?.toString() ?? 'Not provided',
  avatarStoragePath:
      driver['avatarStoragePath']?.toString() ?? '',
);
          }).toList(),
        );
      },
    );
  }

  // MY RIDES PAGE
  Widget _buildRidesPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _featurePanel(
            title: 'My Ride Requests',
            subtitle: 'Track your bookings and their latest status.',
            child: _buildMyRides(),
          ),
        ],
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
            'Unable to load your rides. Please try again.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(color: brandRed),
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
    required String rideId,
    required Map<String, dynamic> ride,
    required String status,
  }) {
    final color = _statusColor(status);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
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
        margin: const EdgeInsets.only(bottom: 13),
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
                const Icon(
                  Icons.local_taxi,
                  color: brandRed,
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
            const SizedBox(height: 12),
            _rideLocation(
              Icons.location_on_outlined,
              'Destination',
              ride['destination']?.toString() ?? '',
              brandRed,
            ),

            if (status == 'completed') ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FareComplaintPage(rideId: rideId),
                      ),
                    );
                  },
                  icon: const Icon(Icons.report_problem_outlined),
                  label: const Text('Report Fare Problem'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: brandRed,
                    side: const BorderSide(color: brandRed),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View ride details',
                    style: TextStyle(
                      color: brandRed,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  SizedBox(width: 5),
                  Icon(Icons.arrow_forward, color: brandRed, size: 15),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // PROFILE PAGE
  // PROFILE PAGE
  Widget _buildProfilePage() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Please sign in again to view your profile.'),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        final profile = snapshot.data?.data() ?? {};
        final fullName =
            profile['fullName']?.toString().trim().isNotEmpty == true
                ? profile['fullName'].toString().trim()
                : 'Passenger';
        final mobileNumber =
            profile['mobileNumber']?.toString().trim().isNotEmpty == true
                ? profile['mobileNumber'].toString().trim()
                : 'Not provided';
        final email = profile['email']?.toString().trim().isNotEmpty == true
            ? profile['email'].toString().trim()
            : (user.email ?? 'No email available');

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // PROFILE HEADER
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 24,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: TriCoraTheme.border),
                  boxShadow: [
                    BoxShadow(
                      color: TriCoraTheme.navy.withValues(alpha: 0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      height: 86,
                      width: 86,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFE8EC),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: brandRed,
                        size: 46,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      fullName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TriCoraTheme.navy,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      email,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TriCoraTheme.muted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'PASSENGER ACCOUNT',
                        style: TextStyle(
                          color: brandRed,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // PERSONAL INFORMATION
              _profilePanel(
                title: 'Personal Information',
                children: [
                  _profileInfoRow(
                    Icons.person_outline,
                    'Full Name',
                    fullName,
                  ),
                  _profileInfoRow(
                    Icons.phone_outlined,
                    'Mobile Number',
                    mobileNumber,
                  ),
                  _profileInfoRow(
                    Icons.mail_outline,
                    'Email Address',
                    email,
                    isLast: true,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ACCOUNT OPTIONS
              _profilePanel(
                title: 'Account',
                children: [
                  _profileOption(
                    Icons.receipt_long_outlined,
                    'My Ride History',
                    'View your previous bookings',
                    () => _selectPage(2),
                  ),
                  _profileOption(
                    Icons.notifications_outlined,
                    'Notifications',
                    'View your latest updates',
                    () => _selectPage(3),
                  ),
                  _profileOption(
                    Icons.help_outline,
                    'Help and Support',
                    'Contact support for assistance',
                    () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Help and Support will be available soon.',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: brandRed,
                    side: const BorderSide(color: brandRed),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              if (snapshot.hasError) ...[
                const SizedBox(height: 10),
                const Text(
                  'Some profile details could not be refreshed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: TriCoraTheme.muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _profilePanel({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TriCoraTheme.border),
        boxShadow: [
          BoxShadow(
            color: TriCoraTheme.navy.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: TriCoraTheme.navy,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _profileInfoRow(
    IconData icon,
    String label,
    String value, {
    bool isLast = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0F2),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  color: brandRed,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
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
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1),
      ],
    );
  }

  // REUSABLE FEATURE PANEL
  Widget _featurePanel({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TriCoraTheme.border),
        boxShadow: [
          BoxShadow(
            color: TriCoraTheme.navy.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: TriCoraTheme.navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 15),
          child,
        ],
      ),
    );
  }

  // REUSABLE COMPONENTS
  Widget _quickAction(
    IconData icon,
    String label,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Material(
      color: const Color(0xFFF9FAFC),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: TriCoraTheme.border),
          ),
          child: Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE8EC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: brandRed,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: TriCoraTheme.navy,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: TriCoraTheme.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: TriCoraTheme.muted,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _profileOption(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: TriCoraTheme.border),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: brandRed),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: TriCoraTheme.navy,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 11),
        ),
        trailing: const Icon(Icons.chevron_right),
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
          Icon(icon, size: 38, color: TriCoraTheme.muted),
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
  required String avatarStoragePath,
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
         ClipRRect(
  borderRadius: BorderRadius.circular(14),
  child: SizedBox(
    height: 48,
    width: 48,
    child: avatarStoragePath.isEmpty
        ? _driverAvatarFallback()
        : FutureBuilder<String>(
            future: _avatarService.getAvatarUrl(avatarStoragePath),
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done ||
                  snapshot.hasError ||
                  !snapshot.hasData) {
                return _driverAvatarFallback();
              }

              return Image.network(
                snapshot.data!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _driverAvatarFallback();
                },
              );
            },
          ),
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
                    Icon(Icons.circle, color: Colors.green, size: 9),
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

  Widget _driverAvatarFallback() {
  return Container(
    height: 48,
    width: 48,
    decoration: BoxDecoration(
      color: const Color(0xFFFFE8EC),
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Icon(
      Icons.local_taxi,
      color: brandRed,
      size: 26,
    ),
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
}
