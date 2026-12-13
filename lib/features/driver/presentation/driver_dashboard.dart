import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'driver_profile_edit_page.dart';
import '../services/driver_earnings_service.dart';
import '../../../core/theme/tricora_theme.dart';
import '../../auth/presentation/sign_in_page.dart';
import '../../auth/services/auth_service.dart';
import '../../passenger/services/ride_service.dart';
import '../../notifications/presentation/notification_page.dart';
import '../../notifications/services/notification_service.dart';
import '../services/driver_service.dart';
import 'driver_earnings_page.dart';
import '../services/driver_avatar_service.dart';
import 'package:latlong2/latlong.dart';
import 'driver_navigation_page.dart';
import '../../passenger/presentation/ride_chat_page.dart';

class DriverDashboard extends StatefulWidget {
  const DriverDashboard({super.key});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  final DriverService _driverService = DriverService();
  final DriverAvatarService _avatarService =
    DriverAvatarService();
  final RideService _rideService = RideService();
  final NotificationService _notificationService =
      NotificationService();
  final DriverEarningsService _earningsService =
      DriverEarningsService();

  bool _isUpdating = false;
  int _selectedIndex = 0;

  final Set<String> _processingRequests = {};

  String get _driverId {
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }


Future<void> _openEditProfile() async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const DriverProfileEditPage(),
    ),
  );
}


  // NOTIFICATIONS


  void _openNotifications() {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => NotificationPage(
        onOpenNotification: _handleNotificationNavigation,
      ),
    ),
  );
}

Future<void> _handleNotificationNavigation(
  Map<String, dynamic> data,
) async {
  final type = data['type']?.toString() ?? '';
  final rideId = data['rideId']?.toString() ?? '';

  if (rideId.isEmpty) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ride information is unavailable.')),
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
        rideDoc.data()?['driverId']?.toString() != _driverId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This ride is no longer available to your account.'),
        ),
      );
      return;
    }

    final ride = rideDoc.data()!;

    if (type == 'new_ride_request') {
      setState(() => _selectedIndex = 1);
      return;
    }

    if (type == 'chat_message') {
      if (ride['status']?.toString() != 'accepted') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This conversation is no longer active.')),
        );
        return;
      }

      final passengerName =
          ride['passengerName']?.toString() ?? 'Passenger';

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RideChatPage(
            rideId: rideId,
            otherPartyName: passengerName,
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
    }
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unable to open this notification.')),
    );
  }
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
                color: Colors.white,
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

  // TRICYCLE BRAND ICON
  Widget _tricycleIcon({double size = 26}) {
    return Image.asset(
      'assets/images/logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }

  // AVAILABILITY HELPERS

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

  Widget _availabilityIcon(String status) {
    switch (status) {
      case 'available':
        return const Icon(Icons.check_circle_outline);
      case 'on_trip':
        return _tricycleIcon(size: 30);
      default:
        return const Icon(Icons.power_settings_new);
    }
  }

  // LOGOUT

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

  // CHANGE DRIVER AVAILABILITY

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
      } else if (message.contains('active passenger ride')) {
        message =
            'Complete your active passenger ride before changing availability.';
      } else if (message.contains('On Trip is updated automatically')) {
        message =
            'On Trip is set automatically when you accept a passenger request.';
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

  // ACCEPT OR DECLINE RIDE REQUEST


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

    // Automatically open My Trips after successful acceptance.
    if (accept) {
      setState(() {
        _selectedIndex = 2;
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          accept
              ? 'Ride request accepted. Opening My Trips...'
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


Future<void> _openRideNavigation({
  required String rideId,
  required Map<String, dynamic> ride,
}) async {
  final destinationCoordinates =
      ride['destinationCoordinates'];

  if (destinationCoordinates is! GeoPoint) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Destination coordinates are missing. '
          'Ask the passenger to submit a new map-based booking.',
        ),
      ),
    );
    return;
  }

  final destination = LatLng(
    destinationCoordinates.latitude,
    destinationCoordinates.longitude,
  );

  final destinationName =
      ride['destination']?.toString() ?? 'Passenger destination';

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => DriverNavigationPage(
        rideId: rideId,
        destination: destination,
        destinationName: destinationName,
      ),
    ),
  );
}

  // COMPLETE RIDE AND RECORD FARE

  Future<void> _handleCompleteRide(String rideId) async {
    if (_processingRequests.contains(rideId)) return;

    final fareController = TextEditingController();

    final fareAmount = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Record Ride Fare'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the actual fare paid by the passenger.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: fareController,
              keyboardType:
                  const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Fare Amount (₱)',
                prefixText: '₱ ',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount =
                  double.tryParse(fareController.text.trim());

              if (amount == null ||
                  !amount.isFinite ||
                  amount <= 0 ||
                  amount > 100000) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Enter a valid fare greater than ₱0.',
                    ),
                  ),
                );
                return;
              }

              Navigator.pop(dialogContext, amount);
            },
            child: const Text('Confirm Fare'),
          ),
        ],
      ),
    );

    fareController.dispose();

    if (fareAmount == null || !mounted) return;

    setState(() => _processingRequests.add(rideId));

    try {
      await _rideService.completeRide(
        rideId,
        fareAmount: fareAmount,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ride completed and fare recorded successfully.',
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

  // MAIN BUILD WITH BOTTOM NAVIGATION

  @override
  Widget build(BuildContext context) {
    const pageTitles = [
      'Home',
      'Requests',
      'My Trips',
      'Messages',
      'Earnings',
      'Profile',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFB5092B),
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF7E001B), Color(0xFFD20A32), Color(0xFFEF334F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            _tricycleIcon(size: 30),
            const SizedBox(width: 9),
            const Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'TRI',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  TextSpan(
                    text: 'CORA',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              style: TextStyle(fontSize: 19),
            ),
            const Spacer(),
            Text(
              pageTitles[_selectedIndex],
              style: const TextStyle(
                color: Color(0xFFFCE7EB),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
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
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 6),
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
                driverData['fullName']?.toString() ?? 'Driver';
                final String avatarStoragePath =
    driverData['avatarStoragePath']?.toString() ?? '';
            final String verificationStatus =
                driverData['driverVerificationStatus']
                        ?.toString() ??
                    'pending';
            final String availabilityStatus =
                driverData['availabilityStatus']?.toString() ??
                    'offline';
            final String accountStatus =
                driverData['accountStatus']?.toString() ??
                    'unknown';
            final String vehicleType =
                driverData['vehicleType']?.toString() ??
                    'Not provided';
            final String vehiclePlate =
                driverData['vehiclePlate']?.toString() ??
                    'Not provided';
            final String email =
                driverData['email']?.toString() ??
                    'Not provided';
            final String mobileNumber =
                driverData['mobileNumber']?.toString() ??
                    'Not provided';

            final bool isApproved =
                verificationStatus == 'approved';
            final bool isAccountActive =
                accountStatus == 'active';

            switch (_selectedIndex) {
              case 0:
                return _buildHomeTab(
                  driverName: driverName,
                  avatarStoragePath: avatarStoragePath,
                  vehicleType: vehicleType,
                  vehiclePlate: vehiclePlate,
                  verificationStatus: verificationStatus,
                  availabilityStatus: availabilityStatus,
                  isApproved: isApproved,
                  isAccountActive: isAccountActive,
                );

              case 1:
                return _buildRequestsTab(availabilityStatus);

              case 2:
                return _buildTripsTab();

              case 3:
                return _buildMessagesTab();

              case 4:
                return _buildEarningsTab();

              case 5:
                return _buildProfileTab(
                  driverName: driverName,
                  email: email,
                  mobileNumber: mobileNumber,
                  vehicleType: vehicleType,
                  vehiclePlate: vehiclePlate,
                  verificationStatus: verificationStatus,
                  avatarStoragePath: avatarStoragePath,
                );

              default:
                return const SizedBox.shrink();
            }
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        backgroundColor: Colors.white,
        indicatorColor:
            TriCoraTheme.red.withValues(alpha: 0.10),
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
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(
              Icons.inbox,
              color: TriCoraTheme.red,
            ),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(
              Icons.route,
              color: TriCoraTheme.red,
            ),
            label: 'My Trips',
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
            icon: Icon(
              Icons.account_balance_wallet_outlined,
            ),
            selectedIcon: Icon(
              Icons.account_balance_wallet,
              color: TriCoraTheme.red,
            ),
            label: 'Earnings',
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

  // RIDE-LINKED MESSAGES INBOX
  Widget _buildMessagesTab() {
    final uid = _driverId;
    if (uid.isEmpty) {
      return _requestMessage('Please sign in again to view messages.', Icons.lock_outline);
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('rides')
          .where('driverId', isEqualTo: uid)
          .where('status', isEqualTo: 'accepted')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _requestMessage('Unable to load conversations. Check Firestore permissions.', Icons.error_outline);
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: TriCoraTheme.red));
        }
        final rides = snapshot.data?.docs ?? [];
        if (rides.isEmpty) {
          return _requestMessage('No active conversations yet. Messages from your assigned passengers will appear here.', Icons.chat_bubble_outline);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: rides.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final doc = rides[index];
            final ride = doc.data();
            final passengerName = ride['passengerName']?.toString() ?? 'Passenger';
            return Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.grey.shade200)),
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFFFE8EC), child: Icon(Icons.person, color: TriCoraTheme.red)),
                title: Text(passengerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${ride['pickupLocation'] ?? 'Pickup'} → ${ride['destination'] ?? 'Destination'}', maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right, color: TriCoraTheme.red),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RideChatPage(rideId: doc.id, otherPartyName: passengerName))),
              ),
            );
          },
        );
      },
    );
  }

  // HOME TAB


  // HOME TAB
  Widget _buildHomeTab({
    required String driverName,
    required String avatarStoragePath,
    required String vehicleType,
    required String vehiclePlate,
    required String verificationStatus,
    required String availabilityStatus,
    required bool isApproved,
    required bool isAccountActive,
  }) {
    final firstName = driverName.trim().split(RegExp(r'\s+')).first;

    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF4A0010),
                  Color(0xFF790019),
                  Color(0xFFB5092B),
                  Color(0xFFE31B3B),
                ],
                stops: [0.0, 0.34, 0.70, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 330,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF790019), Color(0xFFB5092B), Color(0xFFE51B43)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(42),
                bottomRight: Radius.circular(42),
              ),
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  top: -65,
                  right: -35,
                  child: Container(
                    width: 210,
                    height: 210,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.075),
                    ),
                  ),
                ),
                Positioned(
                  top: 105,
                  right: 35,
                  child: Container(
                    width: 115,
                    height: 115,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                        width: 2,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 24,
                  bottom: 18,
                  child: Icon(
                    Icons.electric_rickshaw,
                    size: 100,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              ],
            ),
          ),
        ),
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // COMPACT WELCOME HEADER
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good day, $firstName',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ready for your next ride?',
                        style: TextStyle(
                          color: Color(0xFFFFE6EB),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
                  ),
                  child: const Icon(
                    Icons.electric_rickshaw,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // DRIVER PROFILE PREVIEW
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => setState(() => _selectedIndex = 5),
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFE8ED), Color(0xFFFFF7F8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFF5C7D0)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: ClipOval(
                          child: avatarStoragePath.isEmpty
                              ? const ColoredBox(
                                  color: Color(0xFFFFD5DE),
                                  child: Icon(Icons.person_rounded,
                                      color: TriCoraTheme.red, size: 28),
                                )
                              : FutureBuilder<String>(
                                  future: _avatarService.getAvatarUrl(avatarStoragePath),
                                  builder: (context, snapshot) {
                                    if (snapshot.hasData && !snapshot.hasError) {
                                      return Image.network(
                                        snapshot.data!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const ColoredBox(
                                          color: Color(0xFFFFD5DE),
                                          child: Icon(Icons.person_rounded,
                                              color: TriCoraTheme.red, size: 28),
                                        ),
                                      );
                                    }
                                    return const ColoredBox(
                                      color: Color(0xFFFFD5DE),
                                      child: Icon(Icons.person_rounded,
                                          color: TriCoraTheme.red, size: 28),
                                    );
                                  },
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('DRIVER PROFILE',
                              style: TextStyle(
                                color: TriCoraTheme.red,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1,
                              )),
                          const SizedBox(height: 3),
                          Text(
                            driverName.trim().isEmpty ? 'Driver' : driverName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: TriCoraTheme.navy,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${vehicleType == 'Not provided' ? 'Tricycle' : vehicleType}  •  ${vehiclePlate == 'Not provided' ? 'Plate not added' : vehiclePlate}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF747B89),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: TriCoraTheme.red),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            if (!isApproved || !isAccountActive) ...[
              _buildVerificationCard(verificationStatus),
              const SizedBox(height: 14),
            ],

            // AVAILABILITY FIRST: DRIVER CAN SEE AND CHANGE STATUS QUICKLY.
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFFFD3DC)),
                boxShadow: [
                  BoxShadow(
                    color: TriCoraTheme.navy.withValues(alpha: 0.045),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YOUR DRIVER STATUS',
                    style: TextStyle(
                      color: TriCoraTheme.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildAvailabilityControls(
                    availabilityStatus: availabilityStatus,
                    isApproved: isApproved,
                    isAccountActive: isAccountActive,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // MAP-FIRST HOME AREA
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Your service area',
                    style: TextStyle(
                      color: TriCoraTheme.navy,
                      fontSize: 17,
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
                    color: const Color(0xFFFFE8ED),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.map_outlined,
                        color: TriCoraTheme.red,
                        size: 13,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'LIVE MAP',
                        style: TextStyle(
                          color: Color(0xFF3567B7),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildDriverHomeMap(),

            const SizedBox(height: 18),

            // TODAY'S PERFORMANCE
            Row(
              children: [
                const Expanded(
                  child: Text(
                    "Today's overview",
                    style: TextStyle(
                      color: TriCoraTheme.navy,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _selectedIndex = 4),
                  child: const Text(
                    'View earnings',
                    style: TextStyle(
                      color: TriCoraTheme.red,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: _earningsService.getCompletedRides(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _requestMessage(
                    'Unable to load earnings. Please check your connection.',
                    Icons.error_outline,
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(22),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: TriCoraTheme.red,
                      ),
                    ),
                  );
                }

                final rides = snapshot.data ?? [];
                final earnings = _earningsService.calculateEarnings(rides);
                String peso(dynamic value) {
                  final amount = value is num ? value.toDouble() : 0.0;
                  return '₱${amount.toStringAsFixed(2)}';
                }

                return Row(
                  children: [
                    Expanded(
                      child: _modernHomeStat(
                        title: 'Today',
                        value: peso(earnings['dailyEarnings']),
                        icon: Icons.account_balance_wallet_outlined,
                        accent: const Color(0xFF16845B),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _modernHomeStat(
                        title: 'Completed trips',
                        value: '${rides.length}',
                        icon: Icons.route_outlined,
                        accent: const Color(0xFF3567B7),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 18),

            // QUICK ACTIONS
            const Text(
              'Quick actions',
              style: TextStyle(
                color: TriCoraTheme.navy,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _modernQuickAction(
                    icon: Icons.inbox_outlined,
                    label: 'Requests',
                    onTap: () => setState(() => _selectedIndex = 1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _modernQuickAction(
                    icon: Icons.route_outlined,
                    label: 'My trips',
                    onTap: () => setState(() => _selectedIndex = 2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _modernQuickAction(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Messages',
                    onTap: () => setState(() => _selectedIndex = 3),
                  ),
                ),
              ],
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
    );
  }

  Widget _buildDriverHomeMap() {
    const bongao = LatLng(5.0292, 119.7731);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('rides')
          .where('driverId', isEqualTo: _driverId)
          .where('status', isEqualTo: 'accepted')
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        LatLng mapCenter = bongao;
        final markers = <Marker>[];

        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          final ride = snapshot.data!.docs.first.data();
          final location = ride['driverLocation'];
          if (location is GeoPoint) {
            mapCenter = LatLng(location.latitude, location.longitude);
            markers.add(
              Marker(
                point: mapCenter,
                width: 48,
                height: 48,
                child: Container(
                  decoration: BoxDecoration(
                    color: TriCoraTheme.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.electric_rickshaw,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
              ),
            );
          }
        }

        return Container(
          height: 278,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFFE9EEF4),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE1E6ED)),
          ),
          child: Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter: mapCenter,
                  initialZoom: 14,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.tricora',
                  ),
                  if (markers.isNotEmpty) MarkerLayer(markers: markers),
                ],
              ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Positioned(
                  top: 12,
                  right: 12,
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: TriCoraTheme.red,
                    ),
                  ),
                ),
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on,
                        color: TriCoraTheme.red,
                        size: 15,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Bongao, Tawi-Tawi',
                        style: TextStyle(
                          color: TriCoraTheme.navy,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 7,
                bottom: 5,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                  color: Colors.white.withValues(alpha: 0.85),
                  child: const Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 9, color: Colors.black87),
                  ),
                ),
              ),
              if (snapshot.hasError)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Live driver location is temporarily unavailable.',
                      style: TextStyle(
                        color: TriCoraTheme.muted,
                        fontSize: 11,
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

  Widget _modernHomeStat({
    required String title,
    required String value,
    required IconData icon,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7EAF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TriCoraTheme.navy,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _modernQuickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE7EAF0)),
          ),
          child: Column(
            children: [
              Icon(icon, color: TriCoraTheme.red, size: 22),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  color: TriCoraTheme.navy,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // AVAILABILITY CONTROLS

  Widget _buildAvailabilityControls({
    required String availabilityStatus,
    required bool isApproved,
    required bool isAccountActive,
  }) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('rides')
          .where('driverId', isEqualTo: _driverId)
          .where('status', isEqualTo: 'accepted')
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        final isLoading =
            snapshot.connectionState == ConnectionState.waiting;

        // If the query fails, lock availability changes for safety.
        final hasActiveRide = snapshot.hasError ||
            (snapshot.data?.docs.isNotEmpty ?? false);

        final canChangeAvailability =
            !isLoading && !hasActiveRide && isAccountActive;

        final displayedStatus =
            hasActiveRide ? 'on_trip' : availabilityStatus;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCurrentStatusCard(displayedStatus),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _availabilityButton(
                    label: 'Available',
                    status: 'available',
                    currentStatus: displayedStatus,
                    color: Colors.green,
                    icon: const Icon(Icons.check_circle_outline),
                    enabled: canChangeAvailability && isApproved,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _availabilityButton(
                    label: 'On Trip',
                    status: 'on_trip',
                    currentStatus: displayedStatus,
                    color: Colors.orange,
                    icon: _tricycleIcon(size: 22),
                    enabled: false,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _availabilityButton(
                    label: 'Offline',
                    status: 'offline',
                    currentStatus: displayedStatus,
                    color: Colors.grey,
                    icon: const Icon(Icons.power_settings_new),
                    enabled: canChangeAvailability,
                  ),
                ),
              ],
            ),
            if (snapshot.hasError) ...[
              const SizedBox(height: 12),
              const Text(
                'Unable to verify your active rides. Please check your connection and try again.',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
            ] else if (hasActiveRide) ...[
              const SizedBox(height: 12),
              const Text(
                'Complete your active passenger ride before changing your availability.',
                style: TextStyle(
                  color: Colors.orange,
                  fontSize: 12,
                ),
              ),
            ] else if (isLoading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(
                color: TriCoraTheme.red,
              ),
            ] else if (availabilityStatus == 'on_trip') ...[
              const SizedBox(height: 12),
              const Text(
                'No active ride was found. You can now switch to Available or Offline.',
                style: TextStyle(
                  color: Colors.green,
                  fontSize: 12,
                ),
              ),
            ],
            if (!isApproved) ...[
              const SizedBox(height: 12),
              const Text(
                'You can become available after your driver account is approved.',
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
          ],
        );
      },
    );
  }

  // REQUESTS TAB

  Widget _buildRequestsTab(String availabilityStatus) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: _featurePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle(
              'Passenger Requests',
              'Review and respond to incoming ride requests.',
            ),
            const SizedBox(height: 18),
            _buildPassengerRequests(availabilityStatus),
          ],
        ),
      ),
    );
  }

  // MY TRIPS TAB

  Widget _buildTripsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _featurePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionTitle(
                  'My Trips',
                  'Manage your accepted passenger ride.',
                ),
                const SizedBox(height: 18),
                _buildActiveRide(),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _featurePanel(
            child: _quickAccessCard(
              icon: Icons.history,
              title: 'Completed Ride History',
              subtitle: 'View previous trips and recorded fares.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DriverEarningsPage(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // EARNINGS TAB

  Widget _buildEarningsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: _featurePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle(
              'Earnings & Reports',
              'Monitor your income and completed rides.',
            ),
            const SizedBox(height: 18),
            _quickAccessCard(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Open Earnings & Reports',
              subtitle: 'Daily, weekly, monthly income and ride history.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DriverEarningsPage(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // PROFILE TAB

  Widget _buildProfileTab({
    required String driverName,
    required String email,
    required String mobileNumber,
    required String vehicleType,
    required String vehiclePlate,
    required String verificationStatus,
    required String avatarStoragePath,
  }) {
    final bool isApproved = verificationStatus == 'approved';
    final bool isRejected = verificationStatus == 'rejected';
    final Color verificationColor = isApproved
        ? Colors.green
        : isRejected
            ? Colors.red
            : Colors.orange;
    final String verificationLabel = isApproved
        ? 'Verified Driver'
        : isRejected
            ? 'Verification Rejected'
            : 'Verification Pending';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          _featurePanel(
            child: _quickAccessCard(
              icon: Icons.edit_outlined,
              title: 'Edit Profile',
              subtitle: 'Update your personal details and driver introduction.',
              onTap: _openEditProfile,
            ),
          ),
          const SizedBox(height: 16),

          // DRIVER IDENTITY HEADER
          _featurePanel(
            child: Column(
              children: [
                
SizedBox(
  width: 88,
  height: 88,
  child: ClipOval(
    child: avatarStoragePath.isEmpty
        ? Container(
            color: const Color(0xFFFFE8EC),
            child: const Icon(
              Icons.person_rounded,
              color: TriCoraTheme.red,
              size: 48,
            ),
          )
        : FutureBuilder<String>(
            future: _avatarService.getAvatarUrl(
              avatarStoragePath,
            ),
            builder: (context, snapshot) {
              if (snapshot.hasData && !snapshot.hasError) {
                return Image.network(
                  snapshot.data!,
                  width: 88,
                  height: 88,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const ColoredBox(
                      color: Color(0xFFFFE8EC),
                      child: Icon(
                        Icons.person_rounded,
                        color: TriCoraTheme.red,
                        size: 48,
                      ),
                    );
                  },
                );
              }

              if (snapshot.hasError) {
                return const ColoredBox(
                  color: Color(0xFFFFE8EC),
                  child: Icon(
                    Icons.person_rounded,
                    color: TriCoraTheme.red,
                    size: 48,
                  ),
                );
              }

              return const ColoredBox(
                color: Color(0xFFFFE8EC),
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: TriCoraTheme.red,
                  ),
                ),
              );
            },
          ),
  ),
),

                const SizedBox(height: 14),
                Text(
                  driverName.trim().isEmpty ? 'Driver' : driverName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TriCoraTheme.navy,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  mobileNumber.trim().isEmpty
                      ? 'Mobile number not provided'
                      : mobileNumber,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TriCoraTheme.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: verificationColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isApproved
                            ? Icons.verified_rounded
                            : Icons.info_outline_rounded,
                        color: verificationColor,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        verificationLabel,
                        style: TextStyle(
                          color: verificationColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // PERSONAL INFORMATION
          _featurePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionTitle(
                  'Personal Information',
                  'Your registered contact details.',
                ),
                const SizedBox(height: 18),
                _ProfileRow(
                  icon: Icons.person_outline,
                  label: 'Full Name',
                  value: driverName,
                ),
                const Divider(height: 24),
                _ProfileRow(
                  icon: Icons.phone_outlined,
                  label: 'Mobile Number',
                  value: mobileNumber,
                ),
                const Divider(height: 24),
                _ProfileRow(
                  icon: Icons.email_outlined,
                  label: 'Email Address',
                  value: email,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // VEHICLE INFORMATION
          _featurePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionTitle(
                  'Vehicle Information',
                  'Your registered tricycle details.',
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE8EC),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: _tricycleIcon(size: 30),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vehicleType.trim().isEmpty
                                ? 'Tricycle'
                                : vehicleType,
                            style: const TextStyle(
                              color: TriCoraTheme.navy,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Registered vehicle',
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
                const Divider(height: 24),
                _ProfileRow(
                  icon: Icons.confirmation_number_outlined,
                  label: 'Plate Number',
                  value: vehiclePlate,
                ),
                const Divider(height: 24),
                _ProfileRow(
                  icon: Icons.verified_user_outlined,
                  label: 'Verification',
                  value: isApproved
                      ? 'Approved'
                      : isRejected
                          ? 'Rejected'
                          : 'Pending',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ACCOUNT ACTIONS
          _featurePanel(
            child: Column(
              children: [
                _quickAccessCard(
                  icon: Icons.notifications_outlined,
                  title: 'Notifications',
                  subtitle: 'View your latest ride updates.',
                  onTap: _openNotifications,
                ),
                const SizedBox(height: 12),
                _quickAccessCard(
                  icon: Icons.logout,
                  title: 'Logout',
                  subtitle: 'Sign out of your driver account.',
                  onTap: _logout,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // SHARED FEATURE PANEL

  Widget _featurePanel({required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8EAF0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF172033).withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }

  // REUSABLE QUICK ACCESS CARD

  Widget _quickAccessCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFFFAF8F9),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: TriCoraTheme.red.withValues(alpha: 0.10),
        highlightColor: TriCoraTheme.red.withValues(alpha: 0.04),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEDE7E9)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFFBE9ED),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: TriCoraTheme.red, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: TriCoraTheme.navy,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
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
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: TriCoraTheme.red,
                size: 23,
              ),
            ],
          ),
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

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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

        if (snapshot.connectionState == ConnectionState.waiting) {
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
            Icons.info_outline,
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
                  _tricycleIcon(size: 28),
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
                      color:
                          Colors.orange.withValues(alpha: 0.1),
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
                ride['passengerName']?.toString() ??
                    'Passenger',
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

              const SizedBox(height: 16),

SizedBox(
  width: double.infinity,
  child: ElevatedButton.icon(
    onPressed: () {
      _openRideNavigation(
        rideId: rideId,
        ride: ride,
      );
    },
    icon: const Icon(Icons.navigation),
    label: const Text('Open Live Navigation'),
    style: ElevatedButton.styleFrom(
      backgroundColor: TriCoraTheme.navy,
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

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RideChatPage(
                          rideId: rideId,
                          otherPartyName:
                              ride['passengerName']?.toString() ?? 'Passenger',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Message Passenger'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: TriCoraTheme.red,
                    side: const BorderSide(color: TriCoraTheme.red),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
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
                    icon: const Icon(
                      Icons.check_circle_outline,
                    ),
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

  // PASSENGER REQUEST LIST

  Widget _buildPassengerRequests(String availabilityStatus) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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

        if (snapshot.connectionState == ConnectionState.waiting) {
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

  // INDIVIDUAL REQUEST CARD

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
        border: Border.all(color: const Color(0xFFE8EAF0)),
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
                      side: const BorderSide(
                        color: Colors.red,
                      ),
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

  // LOCATION INFORMATION ROW

  Widget _requestLocationRow(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: color,
          size: 20,
        ),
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

  // EMPTY OR ERROR MESSAGE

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
          Icon(
            icon,
            size: 42,
            color: Colors.grey,
          ),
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

  // DRIVER PROFILE ERROR STATE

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
              onPressed: () => setState(() {}),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // SECTION TITLE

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

  // DRIVER VERIFICATION CARD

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

  // CURRENT AVAILABILITY CARD

  Widget _buildCurrentStatusCard(String status) {
    final color = _availabilityColor(status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE8EAF0),
        ),
      ),
      child: Row(
        children: [
          _availabilityIcon(status),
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

  // AVAILABILITY BUTTON

  Widget _availabilityButton({
    required String label,
    required String status,
    required String currentStatus,
    required Color color,
    required Widget icon,
    required bool enabled,
  }) {
    final bool isSelected = currentStatus == status;
    // Offline uses TriCora red when selected; Available stays green.
    final Color activeColor =
        status == 'offline' ? TriCoraTheme.red : color;

    return OutlinedButton(
      onPressed: !enabled || _isUpdating || isSelected
          ? null
          : () => _changeAvailability(status),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          vertical: 13,
          horizontal: 4,
        ),
        backgroundColor: isSelected
            ? activeColor.withValues(alpha: 0.10)
            : Colors.white,
        foregroundColor: activeColor,
        side: BorderSide(
          color: isSelected
              ? activeColor
              : Colors.grey.shade300,
          width: isSelected ? 1.5 : 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        elevation: isSelected ? 1 : 0,
      ),
      child: Column(
        children: [
          icon,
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

  // STATISTICS CARD

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 124),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9EBF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFFBE9ED),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: TriCoraTheme.red, size: 21),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: TriCoraTheme.navy,
                fontWeight: FontWeight.w900,
                fontSize: 21,
              ),
            ),
          ),
          const SizedBox(height: 5),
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


}

// PROFILE ROW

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