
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

  int _selectedIndex = 0;
  String _userFilter = 'all';

  static const Color _red = Color(0xFFBE0021);
  static const Color _navy = Color(0xFF172033);
  static const Color _background = Color(0xFFF7F8FA);

  final List<_AdminDestination> _destinations = const [
    _AdminDestination('Overview', Icons.dashboard_outlined),
    _AdminDestination('Drivers', Icons.people_outline),
    _AdminDestination('Rides', Icons.local_taxi_outlined),
    _AdminDestination('Users', Icons.manage_accounts_outlined),
    _AdminDestination('Fares', Icons.payments_outlined),
    _AdminDestination('Complaints', Icons.report_problem_outlined),
    _AdminDestination('Profile', Icons.person_outline),
  ];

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

  void _selectPage(int index) {
    setState(() => _selectedIndex = index);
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

  Future<void> _reviewApplication({
    required String driverId,
    required String decision,
  }) async {
    if (_processingDrivers.contains(driverId)) return;

    setState(() => _processingDrivers.add(driverId));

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
              decision == 'approved' ? Colors.green : _red,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: _red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processingDrivers.remove(driverId));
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
              ? 'Are you sure you want to deactivate $userName?'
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
              backgroundColor: isDisabling ? _red : Colors.green,
              foregroundColor: Colors.white,
            ),
            child: Text(isDisabling ? 'Deactivate' : 'Activate'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processingUsers.add(userId));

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
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update account: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processingUsers.remove(userId));
      }
    }
  }

  Future<void> _confirmDecision({
    required String driverId,
    required String decision,
    required String driverName,
  }) async {
    final isApproval = decision == 'approved';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
              backgroundColor: isApproval ? Colors.green : _red,
              foregroundColor: Colors.white,
            ),
            child: Text(
              isApproval ? 'Confirm Approval' : 'Confirm Rejection',
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _reviewApplication(
        driverId: driverId,
        decision: decision,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 16,
        toolbarHeight: 64,
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/logo.png',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 36,
                    height: 36,
                    color: _red,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.local_taxi,
                      color: Colors.white,
                      size: 21,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            const Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'TRI',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextSpan(
                    text: 'CORA',
                    style: TextStyle(
                      color: _red,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextSpan(
                    text: '  TERMINAL',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              style: TextStyle(fontSize: 19, letterSpacing: -0.4),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signOut,
            icon: const Icon(Icons.logout, color: _navy),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            if (isDesktop) _buildSidebar(),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: _buildSelectedPage(),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar:
          isDesktop ? null : _buildBottomNavigation(),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 230,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'ADMIN MENU',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.builder(
              itemCount: _destinations.length,
              itemBuilder: (context, index) {
                return _navigationItem(index, compact: false);
              },
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: _red),
            title: const Text('Sign Out'),
            onTap: _signOut,
          ),
        ],
      ),
    );
  }

  Widget _navigationItem(
    int index, {
    required bool compact,
  }) {
    final destination = _destinations[index];
    final selected = _selectedIndex == index;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 0 : 4,
        vertical: 3,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _selectPage(index),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 4 : 12,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: selected
                ? _red.withValues(alpha: 0.09)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: compact
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      destination.icon,
                      size: 21,
                      color: selected ? _red : Colors.grey,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      destination.label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w500,
                        color: selected ? _red : Colors.grey,
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Icon(
                      destination.icon,
                      color: selected ? _red : Colors.grey,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        destination.label,
                        style: TextStyle(
                          color: selected ? _red : _navy,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    if (selected)
                      Container(
                        width: 5,
                        height: 24,
                        decoration: BoxDecoration(
                          color: _red,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE5E8ED)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(
            _destinations.length,
            (index) => Expanded(
              child: _navigationItem(index, compact: true),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedPage() {
    switch (_selectedIndex) {
      case 0:
        return _buildOverviewPage();
      case 1:
        return _buildDriversPage();
      case 2:
        return _buildRidesPage();
      case 3:
        return _buildUsersPage();
      case 4:
        return _buildFaresPage();
      case 5:
        return _buildComplaintsPage();
      case 6:
        return _buildProfilePage();
      default:
        return _buildOverviewPage();
    }
  }

  Widget _pageContent({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 30),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFDDE4),
                Color(0xFFFFEDF0),
                _background,
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                subtitle,
                style: const TextStyle(
                  color: TriCoraTheme.muted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: child,
        ),
      ],
    );
  }

  Widget _featurePanel({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TriCoraTheme.border),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildOverviewPage() {
    return _pageContent(
      title: 'Welcome to TriCora Terminal',
      subtitle: 'Monitor your transportation operations at a glance.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _featurePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle('Driver Overview'),
                const SizedBox(height: 14),
                _driverStatistics(),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _featurePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle('Ride Overview'),
                const SizedBox(height: 14),
                _rideStatistics(),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _featurePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle('Quick Access'),
                const SizedBox(height: 14),
                _quickAccessCard(
                  'Driver Applications',
                  'Review and approve new driver registrations.',
                  Icons.verified_user_outlined,
                  () => _selectPage(1),
                ),
                _quickAccessCard(
                  'Ride Monitoring',
                  'View passenger bookings and ride activity.',
                  Icons.route_outlined,
                  () => _selectPage(2),
                ),
                _quickAccessCard(
                  'User Management',
                  'Manage passenger and driver accounts.',
                  Icons.manage_accounts_outlined,
                  () => _selectPage(3),
                ),
                _quickAccessCard(
                  'Fare Management',
                  'Manage route fare guides.',
                  Icons.payments_outlined,
                  () => _selectPage(4),
                ),
                _quickAccessCard(
                  'Passenger Complaints',
                  'Review and resolve fare complaints.',
                  Icons.report_problem_outlined,
                  () => _selectPage(5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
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
    );
  }

  Widget _driverStatistics() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _driversStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _messageCard(
            'Unable to load driver statistics.',
            Icons.error_outline,
          );
        }

        final drivers = snapshot.data?.docs ?? [];

        final pending = drivers.where(
          (doc) =>
              doc.data()['driverVerificationStatus'] == 'pending',
        ).length;

        final approved = drivers.where(
          (doc) =>
              doc.data()['driverVerificationStatus'] == 'approved',
        ).length;

        final available = drivers.where(
          (doc) => doc.data()['availabilityStatus'] == 'available',
        ).length;

        return _statGrid([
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
            Icons.local_taxi_outlined,
            Colors.teal,
          ),
        ]);
      },
    );
  }

  Widget _rideStatistics() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _ridesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _messageCard(
            'Unable to load ride statistics.',
            Icons.error_outline,
          );
        }

        final rides = snapshot.data?.docs ?? [];

        int countStatus(String status) {
          return rides
              .where((doc) => doc.data()['status'] == status)
              .length;
        }

        return _statGrid([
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
        ]);
      },
    );
  }

  Widget _statGrid(List<Widget> cards) {
    final width = MediaQuery.of(context).size.width;

    return GridView.count(
      crossAxisCount: width > 900 ? 4 : width > 600 ? 3 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.45,
      children: cards,
    );
  }

  Widget _buildDriversPage() {
    return _pageContent(
      title: 'Driver Management',
      subtitle: 'Review applications and monitor registered drivers.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _featurePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle('Driver Statistics'),
                const SizedBox(height: 14),
                _driverStatistics(),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _featurePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          Row(
            children: [
              Expanded(child: _sectionTitle('Pending Applications')),
              StreamBuilder<
                  QuerySnapshot<Map<String, dynamic>>>(
                stream: _terminalService.getPendingDriverApplications(),
                builder: (context, snapshot) {
                  return _countBadge(
                    '${snapshot.data?.docs.length ?? 0} Pending',
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _terminalService.getPendingDriverApplications(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _messageCard(
                  'Unable to load driver applications: ${snapshot.error}',
                  Icons.error_outline,
                );
              }

              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: _red),
                );
              }

              final applications = snapshot.data?.docs ?? [];

              if (applications.isEmpty) {
                return _messageCard(
                  'No pending driver applications.',
                  Icons.verified_user_outlined,
                );
              }

              return Column(
                children: applications.map((document) {
                  return _driverCard(
                    driverId: document.id,
                    data: document.data(),
                  );
                }).toList(),
              );
            },
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRidesPage() {
    return _pageContent(
      title: 'Ride Monitoring',
      subtitle: 'Monitor passenger bookings and ride status updates.',
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _ridesStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _messageCard(
              'Unable to load ride records: ${snapshot.error}',
              Icons.error_outline,
            );
          }

          final rides = snapshot.data?.docs ?? [];

          int countStatus(String status) {
            return rides
                .where((doc) => doc.data()['status'] == status)
                .length;
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _featurePanel(
                child: _statGrid([
                _statCard(
                  'Total Rides',
                  '${rides.length}',
                  Icons.receipt_long,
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
                  Icons.route,
                  Colors.teal,
                ),
                _statCard(
                  'Completed',
                  '${countStatus('completed')}',
                  Icons.check_circle,
                  Colors.green,
                ),
                _statCard(
                  'Declined',
                  '${countStatus('declined')}',
                  Icons.cancel,
                  Colors.red,
                ),
                _statCard(
                  'Cancelled',
                  '${countStatus('cancelled')}',
                  Icons.block,
                  Colors.grey,
                ),
                ]),
              ),
              const SizedBox(height: 16),
              _featurePanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              _sectionTitle('All Ride Records'),
              const SizedBox(height: 14),
              if (snapshot.connectionState ==
                      ConnectionState.waiting &&
                  rides.isEmpty)
                const Center(
                  child: CircularProgressIndicator(color: _red),
                )
              else if (rides.isEmpty)
                _messageCard(
                  'No ride records yet.',
                  Icons.local_taxi_outlined,
                )
              else
                ...rides.map((doc) => _rideCard(doc.data())),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildUsersPage() {
    return _pageContent(
      title: 'User Management',
      subtitle:
          'Search registered passengers and drivers and manage account access.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _featurePanel(
            child: Column(
              children: [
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
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _userFilter,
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
              if (value != null) {
                setState(() => _userFilter = value);
              }
            },
          ),
              ],
            ),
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
                  child: CircularProgressIndicator(color: _red),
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
        ],
      ),
    );
  }

  Widget _buildFaresPage() {
    return _pageContent(
      title: 'Fare Management',
      subtitle: 'Manage route fare guides and suggested fare ranges.',
      child: _quickAccessCard(
        'Manage Fare Guides',
        'Add, edit, activate, deactivate, or delete fare ranges.',
        Icons.payments_outlined,
        () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const FareManagementPage(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildComplaintsPage() {
    return _pageContent(
      title: 'Passenger Complaints',
      subtitle: 'Review passenger reports and resolve fare disputes.',
      child: _quickAccessCard(
        'Manage Fare Complaints',
        'Review submitted complaints and update their status.',
        Icons.report_problem_outlined,
        () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  const FareComplaintManagementPage(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfilePage() {
    final user = _authService.currentUser;

    return _pageContent(
      title: 'Admin Profile',
      subtitle: 'Manage your administrator session.',
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: TriCoraTheme.border),
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 38,
                  backgroundColor: Color(0xFFFFE8EC),
                  child: Icon(
                    Icons.admin_panel_settings_outlined,
                    color: _red,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'TriCora Administrator',
                  style: TextStyle(
                    color: _navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  user?.email ?? 'Administrator account',
                  style: const TextStyle(
                    color: TriCoraTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _featurePanel(
            child: _quickAccessCard(
              'Sign Out',
              'Securely end your administrator session.',
              Icons.logout,
              _signOut,
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickAccessCard(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: TriCoraTheme.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _red.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _red),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: _navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: TriCoraTheme.muted,
            fontSize: 12,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: TriCoraTheme.muted,
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: _navy,
        fontSize: 18,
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
        color: const Color(0xFFF8F9FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: TriCoraTheme.lightRed,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _red, size: 21),
          ),
          Text(
            value,
            style: const TextStyle(
              color: _navy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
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
                color: _red,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  (data['passengerName'] ?? 'Passenger').toString(),
                  style: const TextStyle(
                    color: _navy,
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
            Icons.local_taxi_outlined,
            'Vehicle',
            '${data['vehicleType'] ?? 'Not provided'} / '
                '${data['vehiclePlate'] ?? 'Not provided'}',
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
                  color: _red,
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
                        color: _navy,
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
            Icons.local_taxi_outlined,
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
              child: CircularProgressIndicator(color: _red),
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
                      foregroundColor: _red,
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
                    ? Colors.blue.withValues(alpha: 0.10)
                    : Colors.orange.withValues(alpha: 0.10),
                child: Icon(
                  role == 'driver'
                      ? Icons.local_taxi_outlined
                      : Icons.person_outline,
                  color: role == 'driver' ? Colors.blue : Colors.orange,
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
                        color: _navy,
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
              Icons.local_taxi_outlined,
              'Availability',
              (data['availabilityStatus'] ?? 'offline').toString(),
            ),
          ],
          const SizedBox(height: 12),
          if (isProcessing)
            const Center(
              child: CircularProgressIndicator(color: _red),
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
                  foregroundColor: isActive ? _red : Colors.green.shade700,
                  minimumSize: const Size.fromHeight(44),
                ),
              ),
            ),
        ],
      ),
    );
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
                color: _navy,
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
        color: color.withValues(alpha: 0.10),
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
        color: _red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: _red,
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

class _AdminDestination {
  final String label;
  final IconData icon;

  const _AdminDestination(this.label, this.icon);
}
