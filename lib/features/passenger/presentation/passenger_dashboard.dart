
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
import 'ride_chat_page.dart';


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
  final DraggableScrollableController _homeSheetController =
      DraggableScrollableController();

  int _selectedIndex = 0;

  @override
  void dispose() {
    _homeSheetController.dispose();
    super.dispose();
  }

  static const Color brandRed = Color(0xFFBE0021);
  static const Color background = Color(0xFFF7F8FA);

  final List<String> _titles = [
    'Home',
    'Book a Ride',
    'My Rides',
    'Messages',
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

  Future<void> _handleNotificationNavigation(
    Map<String, dynamic> data,
  ) async {
    final type = data['type']?.toString() ?? '';
    final rideId = data['rideId']?.toString() ?? '';
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    if (rideId.isEmpty || uid.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ride information is unavailable.'),
        ),
      );
      return;
    }

    try {
      final rideDoc = await FirebaseFirestore.instance
          .collection('rides')
          .doc(rideId)
          .get();

      if (!mounted) return;

      if (!rideDoc.exists ||
          rideDoc.data()?['passengerId']?.toString() != uid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This ride is no longer available to your account.'),
          ),
        );
        return;
      }

      final ride = rideDoc.data()!;

      if (type == 'chat_message') {
        if (ride['status']?.toString() != 'accepted') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('This conversation is no longer active.'),
            ),
          );
          return;
        }

        final driverName = ride['driverName']?.toString() ?? 'Driver';

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RideChatPage(
              rideId: rideId,
              otherPartyName: driverName,
            ),
          ),
        );
        return;
      }

      if ([
        'ride_accepted',
        'ride_declined',
        'ride_cancelled',
        'ride_completed',
      ].contains(type)) {
        setState(() => _selectedIndex = 2);

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RideStatusPage(rideId: rideId),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open this notification.'),
        ),
      );
    }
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
        return _buildMessagesPage();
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
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NotificationPage(
                      onOpenNotification: _handleNotificationNavigation,
                    ),
                  ),
                );
              },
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
          icon: Icon(Icons.electric_rickshaw),
          selectedIcon: Icon(
            Icons.electric_rickshaw,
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
          icon: Icon(Icons.chat_bubble_outline_rounded),
          selectedIcon: Icon(
            Icons.chat_bubble_rounded,
            color: TriCoraTheme.red,
          ),
          label: 'Messages',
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
    return Stack(
      children: [
        // Live Bongao map fills the complete Home area.
        const Positioned.fill(
          child: PassengerMapPreview(fullScreen: true),
        ),

        // TriCora's signature red welcome header floats above the map.
        Positioned(
          top: 12,
          left: 16,
          right: 16,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFBE0021), Color(0xFFD92748)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: brandRed.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Hello, Passenger!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Where would you like to go today?',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                Icon(Icons.electric_rickshaw, color: Colors.white, size: 31),
              ],
            ),
          ),
          ),
        ),

        // Expandable ride panel: the list and its scroll controller are
        // connected so dragging the panel and scrolling its content cooperate.
        DraggableScrollableSheet(
          initialChildSize: 0.38,
          minChildSize: 0.23,
          maxChildSize: 0.86,
          snap: true,
          snapSizes: const [0.38, 0.62, 0.86],
          controller: _homeSheetController,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFC),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(17, 10, 17, 26),
                children: [
                  Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragUpdate: (details) {
                        final screenHeight = MediaQuery.of(context).size.height;
                        final nextSize = (_homeSheetController.size -
                                details.delta.dy / screenHeight)
                            .clamp(0.23, 0.86);
                        _homeSheetController.jumpTo(nextSize);
                      },
                      child: SizedBox(
                        width: 90,
                        height: 24,
                        child: Center(
                          child: Container(
                            width: 42,
                            height: 5,
                            decoration: BoxDecoration(
                              color: const Color(0xFFD5D9E0),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Plan your ride',
                              style: TextStyle(
                                color: TriCoraTheme.navy,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Safe, simple rides around your community.',
                              style: TextStyle(
                                color: TriCoraTheme.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE8EC),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.route_rounded,
                          color: brandRed,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () => _selectPage(1),
                      child: const Text(
                        'Book a Tricycle',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandRed,
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nearby Tricycles',
                              style: TextStyle(
                                color: TriCoraTheme.navy,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Approved drivers currently available',
                              style: TextStyle(
                                color: TriCoraTheme.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _selectPage(1),
                        style: TextButton.styleFrom(
                          foregroundColor: brandRed,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text(
                          'Book now',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildAvailableDrivers(),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF3FA),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: TriCoraTheme.navy, size: 19),
                        SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Driver availability updates automatically. Choose Book to set your pickup and destination.',
                            style: TextStyle(
                              color: TriCoraTheme.navy,
                              fontSize: 11,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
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

  // RIDE-LINKED MESSAGES INBOX
  Widget _buildMessagesPage() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      return const Center(child: Text('Please sign in again to view messages.'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('rides')
          .where('passengerId', isEqualTo: uid)
          .where('status', isEqualTo: 'accepted')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Unable to load conversations.'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: brandRed));
        }
        final rides = snapshot.data?.docs ?? [];
        if (rides.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.chat_bubble_outline_rounded, size: 52, color: Colors.grey.shade400),
                const SizedBox(height: 12),
                const Text('No active conversations', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('Messages with your assigned driver will appear here after a ride is accepted.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600)),
              ]),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: rides.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final doc = rides[index];
            final ride = doc.data();
            final driverName = ride['driverName']?.toString() ?? 'Your driver';
            return Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.grey.shade200)),
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFFFE8EC), child: Icon(Icons.person, color: brandRed)),
                title: Text(driverName, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${ride['pickupLocation'] ?? 'Pickup'} → ${ride['destination'] ?? 'Destination'}', maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right, color: brandRed),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RideChatPage(rideId: doc.id, otherPartyName: driverName))),
              ),
            );
          },
        );
      },
    );
  }

  // MY RIDES PAGE
  Widget _buildRidesPage() {
    return Container(
      color: const Color(0xFFF1F3F7),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 19),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFBE0021), Color(0xFFD92748)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: brandRed.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Ride Requests',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Track your bookings and their latest status.',
                    style: TextStyle(
                      color: Color(0xFFFFE8ED),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildMyRides(),
          ],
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
          border: Border.all(color: const Color(0xFFE1E5EC)),
          boxShadow: [
            BoxShadow(
              color: TriCoraTheme.navy.withValues(alpha: 0.055),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.electric_rickshaw,
                  color: brandRed,
                  size: 25,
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

            const SizedBox(height: 14),
            _farePaidRow(ride),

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
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => _confirmDeleteRide(rideId),
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Delete record'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                ),
                const Spacer(),
                const Row(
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
              ],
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

  Widget _farePaidRow(Map<String, dynamic> ride) {
    final rawFare = ride['fareAmount'];
    final fare = rawFare is num ? rawFare.toDouble() : null;
    final currency = ride['fareCurrency']?.toString() ?? 'PHP';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFDCE3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.payments_outlined,
            color: brandRed,
            size: 19,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Fare Paid',
              style: TextStyle(
                color: TriCoraTheme.navy,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            fare == null
                ? 'Not recorded'
                : '${currency == 'PHP' ? '₱' : '$currency '}${fare.toStringAsFixed(2)}',
            style: const TextStyle(
              color: brandRed,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteRide(String rideId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete ride record?'),
        content: const Text(
          'This will permanently delete this ride record from your ride history. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep record'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _rideService.deletePassengerRide(rideId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ride record deleted.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete ride record: $error'),
        ),
      );
    }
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
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE7EAF0)),
      boxShadow: [
        BoxShadow(
          color: TriCoraTheme.navy.withValues(alpha: 0.035),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFFFE1E7),
          ),
          child: ClipOval(
            child: SizedBox(
              height: 58,
              width: 58,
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
                          errorBuilder: (context, error, stackTrace) =>
                              _driverAvatarFallback(),
                        );
                      },
                    ),
            ),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: TriCoraTheme.navy,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.electric_rickshaw, size: 14, color: brandRed),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      vehicle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: TriCoraTheme.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Plate: $plate',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: TriCoraTheme.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF8EF),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.circle, color: Color(0xFF20A35A), size: 7),
              SizedBox(width: 5),
              Text(
                'Available',
                style: TextStyle(
                  fontSize: 10,
                  color: Color(0xFF16834A),
                  fontWeight: FontWeight.w800,
                ),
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
      color: const Color(0xFFFFE8EC),
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_rounded,
        color: brandRed,
        size: 34,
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
