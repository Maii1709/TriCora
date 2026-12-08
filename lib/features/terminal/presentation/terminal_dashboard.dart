
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/tricora_theme.dart';
import '../../auth/presentation/sign_in_page.dart';
import '../../auth/services/auth_service.dart';
import '../services/terminal_service.dart';
import 'fare_management_page.dart';
import 'fare_complaint_management_page.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final TerminalService _terminalService = TerminalService();
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final Set<String> _processingDrivers = {};
  final Set<String> _processingUsers = {};

  final TextEditingController _searchController =
      TextEditingController();

  String _userFilter = 'all';

  Stream<QuerySnapshot<Map<String, dynamic>>> get _driversStream =>
      _firestore
          .collection('users')
          .where('role', isEqualTo: 'driver')
          .snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> get _usersStream =>
      _firestore.collection('users').snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> get _ridesStream =>
      _firestore
          .collection('rides')
          .orderBy('createdAt', descending: true)
          .snapshots();

  Future<void> _reviewApplication({
    required String driverId,
    required String decision,
  }) async {
    if (_processingDrivers.contains(driverId)) return;

    setState(() {
      _processingDrivers.add(driverId);
    });

    try {
      await _terminalService.reviewDriverApplication(
        driverId: driverId,
        decision: decision,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            decision == 'approved'
                ? 'Driver application approved.'
                : 'Driver application rejected.',
          ),
          backgroundColor:
              decision == 'approved' ? Colors.green : TriCoraTheme.red,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: TriCoraTheme.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingDrivers.remove(driverId);
        });
      }
    }
  }

  Future<void> _changeAccountStatus({
    required String userId,
    required String userName,
    required String newStatus,
  }) async {
    if (_processingUsers.contains(userId)) return;

    final isDisabling = newStatus == 'disabled';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isDisabling ? 'Deactivate Account?' : 'Activate Account?',
        ),
        content: Text(
          isDisabling
              ? 'Are you sure you want to deactivate $userName? This account will no longer be able to use TriCora services.'
              : 'Are you sure you want to activate $userName?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isDisabling ? TriCoraTheme.red : Colors.green.shade700,
              foregroundColor: Colors.white,
            ),
            child: Text(isDisabling ? 'Deactivate' : 'Activate'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _processingUsers.add(userId);
    });

    try {
      await _firestore.collection('users').doc(userId).update({
        'accountStatus': newStatus,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isDisabling
                ? '$userName has been deactivated.'
                : '$userName has been activated.',
          ),
          backgroundColor:
              isDisabling ? TriCoraTheme.red : Colors.green.shade700,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update account: $error'),
          backgroundColor: TriCoraTheme.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingUsers.remove(userId);
        });
      }
    }
  }

  Future<void> _signOut() async {
    await _authService.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const SignInPage(),
      ),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'TriCora Admin',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Admin Dashboard',
                  style: TextStyle(
                    color: TriCoraTheme.navy,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Monitor TriCora operations and manage registered accounts.',
                  style: TextStyle(
                    color: TriCoraTheme.muted,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 28),

                // DRIVER STATISTICS
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _driversStream,
                  builder: (context, snapshot) {
                    final drivers = snapshot.data?.docs ?? [];

                    final pending = drivers.where((doc) {
                      return doc.data()['driverVerificationStatus'] ==
                          'pending';
                    }).length;

                    final approved = drivers.where((doc) {
                      return doc.data()['driverVerificationStatus'] ==
                          'approved';
                    }).length;

                    final available = drivers.where((doc) {
                      return doc.data()['availabilityStatus'] ==
                          'available';
                    }).length;

                    if (snapshot.hasError) {
                      return _messageCard(
                        'Unable to load driver statistics.',
                        Icons.error_outline,
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Driver Overview'),
                        const SizedBox(height: 14),
                        GridView.count(
                          crossAxisCount:
                              MediaQuery.of(context).size.width > 650
                                  ? 4
                                  : 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.45,
                          children: [
                            _statCard(
                              'Total Drivers',
                              '${drivers.length}',
                              Icons.people_outline,
                              Colors.blue,
                            ),
                            _statCard(
                              'Approved',
                              '$approved',
                              Icons.verified_outlined,
                              Colors.green,
                            ),
                            _statCard(
                              'Pending',
                              '$pending',
                              Icons.pending_actions,
                              Colors.orange,
                            ),
                            _statCard(
                              'Available',
                              '$available',
                              Icons.directions_car_outlined,
                              Colors.teal,
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 30),

                // RIDE STATISTICS AND MONITORING
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _ridesStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _messageCard(
                        'Unable to load ride records. Check Firestore permissions.',
                        Icons.error_outline,
                      );
                    }

                    final rides = snapshot.data?.docs ?? [];

                    final countStatus = (String status) =>
                        rides.where((doc) =>
                            doc.data()['status'] == status).length;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Ride Overview'),
                        const SizedBox(height: 14),
                        GridView.count(
                          crossAxisCount:
                              MediaQuery.of(context).size.width > 650
                                  ? 3
                                  : 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.5,
                          children: [
                            _statCard(
                              'Total Rides',
                              '${rides.length}',
                              Icons.receipt_long_outlined,
                              Colors.blue,
                            ),
                            _statCard(
                              'Pending',
                              '${countStatus('pending')}',
                              Icons.hourglass_empty,
                              Colors.orange,
                            ),
                            _statCard(
                              'Active',
                              '${countStatus('accepted')}',
                              Icons.route_outlined,
                              Colors.teal,
                            ),
                            _statCard(
                              'Completed',
                              '${countStatus('completed')}',
                              Icons.check_circle_outline,
                              Colors.green,
                            ),
                            _statCard(
                              'Declined',
                              '${countStatus('declined')}',
                              Icons.cancel_outlined,
                              Colors.red,
                            ),
                            _statCard(
                              'Cancelled',
                              '${countStatus('cancelled')}',
                              Icons.block_outlined,
                              Colors.grey,
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        _sectionTitle('Ride Monitoring'),
                        const SizedBox(height: 14),
                        if (snapshot.connectionState ==
                                ConnectionState.waiting &&
                            rides.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(30),
                              child: CircularProgressIndicator(
                                color: TriCoraTheme.red,
                              ),
                            ),
                          )
                        else if (rides.isEmpty)
                          _messageCard(
                            'No ride records yet. Passenger bookings will appear here.',
                            Icons.directions_car_outlined,
                          )
                        else
                          ...rides.map((doc) => _rideCard(doc.data())),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 30),

                // DRIVER APPLICATIONS
                StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: _terminalService.getPendingDriverApplications(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _messageCard(
                        'Unable to load driver applications. Check your connection and permissions.',
                        Icons.error_outline,
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(30),
                          child: CircularProgressIndicator(
                            color: TriCoraTheme.red,
                          ),
                        ),
                      );
                    }

                    final applications = snapshot.data?.docs ?? [];

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _sectionTitle('Driver Applications'),
                            ),
                            _countBadge('${applications.length} Pending'),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (applications.isEmpty)
                          _messageCard(
                            'No pending driver applications.',
                            Icons.verified_user_outlined,
                          )
                        else
                          ...applications.map((document) {
                            return _driverCard(
                              driverId: document.id,
                              data: document.data(),
                            );
                          }),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 32),

                // FARE MANAGEMENT
                _sectionTitle('Fare Management'),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: TriCoraTheme.border),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    leading: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: TriCoraTheme.red.withAlpha(20),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.payments_outlined,
                        color: TriCoraTheme.red,
                      ),
                    ),
                    title: const Text(
                      'Manage Fare Guides',
                      style: TextStyle(
                        color: TriCoraTheme.navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: const Text(
                      'Add, edit, activate, or deactivate route fare ranges.',
                      style: TextStyle(
                        color: TriCoraTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      size: 17,
                      color: TriCoraTheme.muted,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FareManagementPage(),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 32),

                // FARE COMPLAINT MANAGEMENT
                _sectionTitle('Passenger Complaints'),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: TriCoraTheme.border),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    leading: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.orange.withAlpha(20),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.report_problem_outlined,
                        color: Colors.orange,
                      ),
                    ),
                    title: const Text(
                      'Manage Fare Complaints',
                      style: TextStyle(
                        color: TriCoraTheme.navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: const Text(
                      'Review passenger reports and resolve fare disputes.',
                      style: TextStyle(
                        color: TriCoraTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      size: 17,
                      color: TriCoraTheme.muted,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const FareComplaintManagementPage(),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 32),

                // USER MANAGEMENT
                _sectionTitle('User Management'),
                const SizedBox(height: 8),
                const Text(
                  'Search registered passengers and drivers. You can activate or deactivate their accounts.',
                  style: TextStyle(
                    color: TriCoraTheme.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search name, email, or mobile number',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),

                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  value: _userFilter,
                  decoration: const InputDecoration(
                    labelText: 'Filter accounts',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text('All Passengers and Drivers'),
                    ),
                    DropdownMenuItem(
                      value: 'passenger',
                      child: Text('Passengers'),
                    ),
                    DropdownMenuItem(
                      value: 'driver',
                      child: Text('Drivers'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _userFilter = value;
                    });
                  },
                ),

                const SizedBox(height: 16),

                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _usersStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _messageCard(
                        'Unable to load user accounts: ${snapshot.error}',
                        Icons.error_outline,
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(28),
                          child: CircularProgressIndicator(
                            color: TriCoraTheme.red,
                          ),
                        ),
                      );
                    }

                    final search =
                        _searchController.text.trim().toLowerCase();

                    final users = (snapshot.data?.docs ?? []).where((doc) {
                      final data = doc.data();
                      final role = data['role']?.toString() ?? '';

                      if (role != 'passenger' && role != 'driver') {
                        return false;
                      }

                      if (_userFilter != 'all' && role != _userFilter) {
                        return false;
                      }

                      final name =
                          (data['fullName'] ?? '').toString().toLowerCase();
                      final email =
                          (data['email'] ?? '').toString().toLowerCase();
                      final mobile =
                          (data['mobileNumber'] ?? '').toString().toLowerCase();

                      return search.isEmpty ||
                          name.contains(search) ||
                          email.contains(search) ||
                          mobile.contains(search);
                    }).toList();

                    users.sort((a, b) {
                      final aName =
                          (a.data()['fullName'] ?? '').toString();
                      final bName =
                          (b.data()['fullName'] ?? '').toString();
                      return aName.toLowerCase().compareTo(
                            bName.toLowerCase(),
                          );
                    });

                    if (users.isEmpty) {
                      return _messageCard(
                        'No matching passenger or driver accounts found.',
                        Icons.person_search_outlined,
                      );
                    }

                    return Column(
                      children: users.map((doc) {
                        return _userCard(
                          userId: doc.id,
                          data: doc.data(),
                        );
                      }).toList(),
                    );
                  },
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: TriCoraTheme.navy,
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 25),
          Text(
            value,
            style: const TextStyle(
              color: TriCoraTheme.navy,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _rideCard(Map<String, dynamic> data) {
    final status = (data['status'] ?? 'unknown').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
                Icons.receipt_long_outlined,
                color: TriCoraTheme.red,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  (data['passengerName'] ?? 'Passenger').toString(),
                  style: const TextStyle(
                    color: TriCoraTheme.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _statusBadge(status, _statusColor(status)),
            ],
          ),
          const SizedBox(height: 14),
          _detailRow(
            Icons.person_outline,
            'Driver',
            (data['driverName'] ?? 'Not assigned').toString(),
          ),
          _detailRow(
            Icons.phone_outlined,
            'Passenger Contact',
            (data['passengerMobile'] ?? 'Not provided').toString(),
          ),
          _detailRow(
            Icons.trip_origin,
            'Pickup',
            (data['pickupLocation'] ?? 'Not provided').toString(),
          ),
          _detailRow(
            Icons.location_on_outlined,
            'Destination',
            (data['destination'] ?? 'Not provided').toString(),
          ),
          _detailRow(
            Icons.directions_car_outlined,
            'Vehicle',
            '${data['vehicleType'] ?? 'Not provided'} / ${data['vehiclePlate'] ?? 'Not provided'}',
          ),
        ],
      ),
    );
  }

  Widget _driverCard({
    required String driverId,
    required Map<String, dynamic> data,
  }) {
    final fullName = data['fullName'] ?? 'Unnamed Driver';
    final email = data['email'] ?? 'No email provided';
    final mobile = data['mobileNumber'] ?? 'No mobile number';
    final vehicleType = data['vehicleType'] ?? 'Not provided';
    final vehiclePlate = data['vehiclePlate'] ?? 'Not provided';

    final isProcessing = _processingDrivers.contains(driverId);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFFFE8EC),
                child: Icon(
                  Icons.person_outline,
                  color: TriCoraTheme.red,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName.toString(),
                      style: const TextStyle(
                        color: TriCoraTheme.navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      email.toString(),
                      style: const TextStyle(
                        color: TriCoraTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _statusBadge('pending', Colors.orange),
            ],
          ),
          const SizedBox(height: 16),
          _detailRow(Icons.phone_outlined, 'Mobile', mobile.toString()),
          _detailRow(
            Icons.directions_car_outlined,
            'Vehicle',
            vehicleType.toString(),
          ),
          _detailRow(
            Icons.confirmation_number_outlined,
            'Plate Number',
            vehiclePlate.toString(),
          ),
          const SizedBox(height: 14),
          if (isProcessing)
            const Center(
              child: CircularProgressIndicator(
                color: TriCoraTheme.red,
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _confirmDecision(
                      driverId: driverId,
                      decision: 'rejected',
                      driverName: fullName.toString(),
                    ),
                    icon: const Icon(Icons.close),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: TriCoraTheme.red,
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _confirmDecision(
                      driverId: driverId,
                      decision: 'approved',
                      driverName: fullName.toString(),
                    ),
                    icon: const Icon(Icons.check),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _userCard({
    required String userId,
    required Map<String, dynamic> data,
  }) {
    final name = (data['fullName'] ?? 'Unnamed User').toString();
    final email = (data['email'] ?? 'No email').toString();
    final mobile = (data['mobileNumber'] ?? 'No mobile number').toString();
    final role = (data['role'] ?? 'unknown').toString();
    final accountStatus =
        (data['accountStatus'] ?? 'unknown').toString();

    final isActive = accountStatus == 'active';
    final isProcessing = _processingUsers.contains(userId);

    final verificationStatus =
        (data['driverVerificationStatus'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              CircleAvatar(
                backgroundColor: role == 'driver'
                    ? Colors.blue.withAlpha(20)
                    : Colors.orange.withAlpha(20),
                child: Icon(
                  role == 'driver'
                      ? Icons.directions_car_outlined
                      : Icons.person_outline,
                  color: role == 'driver'
                      ? Colors.blue
                      : Colors.orange,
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
                        color: TriCoraTheme.navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      role.toUpperCase(),
                      style: const TextStyle(
                        color: TriCoraTheme.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              _statusBadge(
                isActive ? 'active' : accountStatus,
                isActive ? Colors.green : Colors.red,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _detailRow(Icons.email_outlined, 'Email', email),
          _detailRow(Icons.phone_outlined, 'Mobile', mobile),
          if (role == 'driver') ...[
            _detailRow(
              Icons.verified_user_outlined,
              'Verification',
              verificationStatus.isEmpty
                  ? 'Not provided'
                  : verificationStatus,
            ),
            _detailRow(
              Icons.directions_car_outlined,
              'Availability',
              (data['availabilityStatus'] ?? 'offline').toString(),
            ),
          ],
          const SizedBox(height: 12),
          if (isProcessing)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(
                  color: TriCoraTheme.red,
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _changeAccountStatus(
                  userId: userId,
                  userName: name,
                  newStatus: isActive ? 'disabled' : 'active',
                ),
                icon: Icon(
                  isActive
                      ? Icons.block_outlined
                      : Icons.check_circle_outline,
                ),
                label: Text(
                  isActive ? 'Deactivate Account' : 'Activate Account',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                      isActive ? TriCoraTheme.red : Colors.green.shade700,
                  minimumSize: const Size.fromHeight(44),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmDecision({
    required String driverId,
    required String decision,
    required String driverName,
  }) async {
    final isApproval = decision == 'approved';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            isApproval ? 'Approve Driver?' : 'Reject Application?',
          ),
          content: Text(
            isApproval
                ? 'Are you sure you want to approve $driverName?'
                : 'Are you sure you want to reject $driverName?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isApproval ? Colors.green.shade700 : TriCoraTheme.red,
              ),
              child: Text(
                isApproval ? 'Confirm Approval' : 'Confirm Rejection',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await _reviewApplication(
        driverId: driverId,
        decision: decision,
      );
    }
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: TriCoraTheme.muted, size: 18),
          const SizedBox(width: 10),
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
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: TriCoraTheme.navy,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _countBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: TriCoraTheme.red.withAlpha(20),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: TriCoraTheme.red,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'accepted':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'declined':
        return Colors.red;
      case 'cancelled':
        return Colors.grey;
      default:
        return TriCoraTheme.muted;
    }
  }

  Widget _messageCard(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: TriCoraTheme.muted, size: 36),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
