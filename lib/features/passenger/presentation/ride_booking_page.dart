
import 'package:flutter/material.dart';

import '../../../core/theme/tricora_theme.dart';

class RideBookingPage extends StatefulWidget {
  const RideBookingPage({super.key});

  @override
  State<RideBookingPage> createState() => _RideBookingPageState();
}

class _RideBookingPageState extends State<RideBookingPage> {
  final _formKey = GlobalKey<FormState>();

  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();

 final bool _isLoading = false;

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  void _swapLocations() {
    final pickup = _pickupController.text;
    final destination = _destinationController.text;

    setState(() {
      _pickupController.text = destination;
      _destinationController.text = pickup;
    });
  }

  void _continueBooking() {
    if (!_formKey.currentState!.validate()) return;

    final pickup = _pickupController.text.trim();
    final destination = _destinationController.text.trim();

    if (pickup.toLowerCase() == destination.toLowerCase()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pickup and destination cannot be the same.',
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RideDetailsPage(
          pickupLocation: pickup,
          destination: destination,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TriCoraTheme.page,
      appBar: AppBar(
        title: const Text(
          'Book a Tricycle',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Where are you going?',
                  style: TextStyle(
                    color: TriCoraTheme.navy,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter your pickup location and destination in Bongao, Tawi-Tawi.',
                  style: TextStyle(
                    color: TriCoraTheme.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),

                // LOCATION FORM
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: TriCoraTheme.border,
                    ),
                  ),
                  child: Column(
                    children: [
                      _locationField(
                        controller: _pickupController,
                        label: 'Pickup Location',
                        hint: 'Enter pickup address or landmark',
                        icon: Icons.my_location,
                        iconColor: Colors.green,
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Divider(
                                color: TriCoraTheme.border,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Swap locations',
                              onPressed: _swapLocations,
                              icon: const Icon(
                                Icons.swap_vert_circle_outlined,
                                color: TriCoraTheme.red,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Divider(
                                color: TriCoraTheme.border,
                              ),
                            ),
                          ],
                        ),
                      ),

                      _locationField(
                        controller: _destinationController,
                        label: 'Destination',
                        hint: 'Where do you want to go?',
                        icon: Icons.location_on,
                        iconColor: TriCoraTheme.red,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // LOCATION GUIDANCE
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2FF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Color(0xFF2563EB),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Please enter recognizable places, streets, barangays, or landmarks in Bongao, Tawi-Tawi.',
                          style: TextStyle(
                            color: Color(0xFF1E40AF),
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _continueBooking,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Continue'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TriCoraTheme.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                const Center(
                  child: Text(
                    'TriCora • Bongao, Tawi-Tawi',
                    style: TextStyle(
                      color: TriCoraTheme.muted,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _locationField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required Color iconColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: TriCoraTheme.navy,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(
              icon,
              color: iconColor,
            ),
            filled: true,
            fillColor: const Color(0xFFF7F9FC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: TriCoraTheme.border,
              ),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter your $label.';
            }

            if (value.trim().length < 3) {
              return 'Please enter a more specific location.';
            }

            return null;
          },
        ),
      ],
    );
  }
}

// RIDE DETAILS PAGE
class RideDetailsPage extends StatelessWidget {
  final String pickupLocation;
  final String destination;

  const RideDetailsPage({
    super.key,
    required this.pickupLocation,
    required this.destination,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TriCoraTheme.page,
      appBar: AppBar(
        title: const Text(
          'Review Ride Details',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Trip Information',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: TriCoraTheme.navy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please check your locations before proceeding.',
                style: TextStyle(
                  color: TriCoraTheme.muted,
                ),
              ),
              const SizedBox(height: 28),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: TriCoraTheme.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _detail(
                      icon: Icons.my_location,
                      color: Colors.green,
                      label: 'PICKUP LOCATION',
                      value: pickupLocation,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Divider(
                        color: TriCoraTheme.border,
                      ),
                    ),
                    _detail(
                      icon: Icons.location_on,
                      color: TriCoraTheme.red,
                      label: 'DESTINATION',
                      value: destination,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4DB),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Color(0xFF9A6700),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your locations are ready. Fare estimation and driver selection will be added in the next booking steps.',
                        style: TextStyle(
                          color: Color(0xFF805600),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Locations'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: TriCoraTheme.red,
                    side: const BorderSide(
                      color: TriCoraTheme.red,
                    ),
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

  Widget _detail({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 23),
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
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  color: TriCoraTheme.navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
