
import 'package:flutter/material.dart';
import 'ride_booking_page.dart';
import '../../../core/theme/tricora_theme.dart';
import '../../auth/presentation/sign_in_page.dart';
import '../../auth/services/auth_service.dart';

class PassengerDashboard extends StatelessWidget {
  const PassengerDashboard({super.key});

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
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to log out. Please try again.'),
        ),
      );
    }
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
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {},
            icon: const Icon(
              Icons.notifications_none,
              color: TriCoraTheme.navy,
            ),
          ),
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

              // LOCATION SEARCH
              TextField(
                decoration: InputDecoration(
                  hintText: 'Search your destination',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // MAP PLACEHOLDER
              Container(
                height: 250,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5EAF0),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Stack(
                  children: [
                    const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.map_outlined,
                            size: 55,
                            color: TriCoraTheme.navy,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Bongao, Tawi-Tawi',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: TriCoraTheme.navy,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Google Maps integration coming next',
                            style: TextStyle(
                              fontSize: 12,
                              color: TriCoraTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 14,
                      bottom: 14,
                      child: FloatingActionButton.small(
                        heroTag: 'my_location',
                        backgroundColor: Colors.white,
                        foregroundColor: TriCoraTheme.red,
                        onPressed: () {},
                        child: const Icon(Icons.my_location),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // NEARBY DRIVERS
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Nearby Tricycles',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: TriCoraTheme.navy,
                    ),
                  ),
                  TextButton(
                    onPressed: () {},
                    child: const Text('See all'),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              _buildDriverCard(
                name: 'Driver Sample 1',
                vehicle: 'Tricycle • Sample ID: TRI-001',
                distance: '0.5 km away',
                rating: '4.9',
              ),

              _buildDriverCard(
                name: 'Driver Sample 2',
                vehicle: 'Tricycle • Sample ID: TRI-002',
                distance: '0.8 km away',
                rating: '4.8',
              ),

              _buildDriverCard(
                name: 'Driver Sample 3',
                vehicle: 'Tricycle • Sample ID: TRI-003',
                distance: '1.2 km away',
                rating: '4.7',
              ),

              const SizedBox(height: 24),

              // RESERVATION BUTTON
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
                  label: const Text('Reserve a Tricycle'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TriCoraTheme.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDriverCard({
    required String name,
    required String vehicle,
    required String distance,
    required String rating,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAECEF)),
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
                    fontSize: 11,
                    color: TriCoraTheme.muted,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  distance,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              const Icon(
                Icons.star,
                color: Colors.amber,
                size: 17,
              ),
              Text(
                rating,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
