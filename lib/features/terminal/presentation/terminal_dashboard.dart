
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/tricora_theme.dart';
import '../../auth/presentation/sign_in_page.dart';
import '../../auth/services/auth_service.dart';
import '../services/terminal_service.dart';

class TerminalDashboard extends StatefulWidget {
  const TerminalDashboard({super.key});

  @override
  State<TerminalDashboard> createState() => _TerminalDashboardState();
}

class _TerminalDashboardState extends State<TerminalDashboard> {
  final TerminalService _terminalService = TerminalService();
  final AuthService _authService = AuthService();

  final Set<String> _processingDrivers = {};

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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'TriCora Terminal',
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
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Terminal Operator Dashboard',
                  style: TextStyle(
                    color: TriCoraTheme.navy,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Review and manage driver verification applications.',
                  style: TextStyle(
                    color: TriCoraTheme.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: _terminalService
                      .getPendingDriverApplications(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _messageCard(
                        icon: Icons.error_outline,
                        title: 'Unable to load applications',
                        message:
                            'Please check your connection and Firestore permissions.',
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: TriCoraTheme.red,
                          ),
                        ),
                      );
                    }

                    final applications =
                        snapshot.data?.docs ?? [];

                    return Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Pending Driver Applications',
                                style: TextStyle(
                                  color: TriCoraTheme.navy,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: TriCoraTheme.red.withAlpha(20),
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${applications.length} Pending',
                                style: const TextStyle(
                                  color: TriCoraTheme.red,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (applications.isEmpty)
                          _messageCard(
                            icon: Icons.verified_user_outlined,
                            title: 'No pending applications',
                            message:
                                'New driver registrations will appear here for verification.',
                          )
                        else
                          ...applications.map((document) {
                            final data = document.data();

                            return _driverCard(
                              driverId: document.id,
                              data: data,
                            );
                          }),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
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

    final isProcessing =
        _processingDrivers.contains(driverId);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TriCoraTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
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
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: TriCoraTheme.red.withAlpha(18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: TriCoraTheme.red,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName.toString(),
                      style: const TextStyle(
                        color: TriCoraTheme.navy,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4DB),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'PENDING',
                  style: TextStyle(
                    color: Color(0xFF9A6700),
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(color: TriCoraTheme.border),
          const SizedBox(height: 12),
          _detailRow(
            Icons.phone_outlined,
            'Mobile Number',
            mobile.toString(),
          ),
          _detailRow(
            Icons.directions_car_outlined,
            'Vehicle Type',
            vehicleType.toString(),
          ),
          _detailRow(
            Icons.confirmation_number_outlined,
            'Plate Number',
            vehiclePlate.toString(),
          ),
          const SizedBox(height: 18),
          if (isProcessing)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(
                  color: TriCoraTheme.red,
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _confirmDecision(
                        driverId: driverId,
                        decision: 'rejected',
                        driverName: fullName.toString(),
                      );
                    },
                    icon: const Icon(Icons.close),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: TriCoraTheme.red,
                      minimumSize: const Size.fromHeight(48),
                      side: const BorderSide(
                        color: TriCoraTheme.red,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _confirmDecision(
                        driverId: driverId,
                        decision: 'approved',
                        driverName: fullName.toString(),
                      );
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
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
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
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

  Widget _detailRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            icon,
            color: TriCoraTheme.muted,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: TriCoraTheme.muted,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: TriCoraTheme.navy,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageCard({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: TriCoraTheme.muted,
            size: 42,
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TriCoraTheme.navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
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
