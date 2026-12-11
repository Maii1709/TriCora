
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/tricora_theme.dart';
import '../services/driver_earnings_service.dart';

class DriverEarningsPage extends StatelessWidget {
  const DriverEarningsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final earningsService = DriverEarningsService();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(
          'Earnings & Reports',
          style: TextStyle(
            color: TriCoraTheme.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: TriCoraTheme.navy),
        elevation: 0,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: earningsService.getCompletedRides(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load earnings. Please try again.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: TriCoraTheme.red,
              ),
            );
          }

          final rides = snapshot.data ?? [];
          final totals = earningsService.calculateEarnings(rides);

          String peso(dynamic value) {
            final amount = value is num ? value.toDouble() : 0.0;
            return '₱${amount.toStringAsFixed(2)}';
          }

          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Text(
                'YOUR EARNINGS SUMMARY',
                style: TextStyle(
                  color: TriCoraTheme.red,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 14),

              _summaryCard(
                title: 'Total Earnings',
                amount: peso(totals['totalEarnings']),
                icon: Icons.account_balance_wallet_outlined,
                color: TriCoraTheme.navy,
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _smallSummaryCard(
                      'Today',
                      peso(totals['dailyEarnings']),
                      Icons.today_outlined,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _smallSummaryCard(
                      'This Week',
                      peso(totals['weeklyEarnings']),
                      Icons.calendar_view_week,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              _smallSummaryCard(
                'This Month',
                peso(totals['monthlyEarnings']),
                Icons.calendar_month_outlined,
              ),

              const SizedBox(height: 14),

              _smallSummaryCard(
                'Completed Trips',
                '${totals['completedTrips'] ?? rides.length}',
                Icons.route_outlined,
              ),

              const SizedBox(height: 28),

              const Text(
                'COMPLETED RIDE HISTORY',
                style: TextStyle(
                  color: TriCoraTheme.navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),

              if (rides.isEmpty)
                _emptyHistory()
              else
                ...rides.map((ride) => _rideCard(ride, peso)),

              const SizedBox(height: 24),
              const Text(
                'Earnings are based on fares recorded when rides are completed.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: TriCoraTheme.muted,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summaryCard({
    required String title,
    required String amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 34),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  amount,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallSummaryCard(
    String title,
    String amount,
    IconData icon,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: TriCoraTheme.red, size: 22),
          const SizedBox(height: 10),
          Text(
            amount,
            style: const TextStyle(
              color: TriCoraTheme.navy,
              fontSize: 19,
              fontWeight: FontWeight.w900,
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

  Widget _rideCard(
    Map<String, dynamic> ride,
    String Function(dynamic) peso,
  ) {
    final pickup = ride['pickupLocation']?.toString() ?? 'Not provided';
    final destination =
        ride['destination']?.toString() ?? 'Not provided';

    final fare = ride['fareAmount'];
    final fareText = fare is num ? peso(fare) : 'Not recorded';

    final completedAt = ride['completedAt'];
    String dateText = 'Date not available';

    if (completedAt is Timestamp) {
      final date = completedAt.toDate();
      dateText =
          '${_monthName(date.month)} ${date.day}, ${date.year} • '
          '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 19,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Completed Ride',
                  style: TextStyle(
                    color: TriCoraTheme.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                fareText,
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            dateText,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 11,
            ),
          ),
          const Divider(height: 24),
          _locationRow(Icons.my_location, 'Pickup', pickup),
          const SizedBox(height: 12),
          _locationRow(
            Icons.location_on_outlined,
            'Destination',
            destination,
          ),
          if (fare is! num) ...[
            const SizedBox(height: 10),
            const Text(
              'This older ride has no recorded fare.',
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

  Widget _locationRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: TriCoraTheme.red, size: 19),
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
                value,
                style: const TextStyle(
                  color: TriCoraTheme.navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _emptyHistory() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 45,
            color: Colors.grey,
          ),
          SizedBox(height: 12),
          Text(
            'No completed rides yet.',
            style: TextStyle(
              color: TriCoraTheme.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Your completed rides and earnings will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  String _monthName(int month) {
    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December',
    ];
    return months[month - 1];
  }
}
