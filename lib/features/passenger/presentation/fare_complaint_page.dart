
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/tricora_theme.dart';
import '../services/fare_complaint_service.dart';

class FareComplaintPage extends StatefulWidget {
  final String rideId;

  const FareComplaintPage({
    super.key,
    required this.rideId,
  });

  @override
  State<FareComplaintPage> createState() =>
      _FareComplaintPageState();
}

class _FareComplaintPageState extends State<FareComplaintPage> {
  final FareComplaintService _complaintService =
      FareComplaintService();

  final TextEditingController _fareController =
      TextEditingController();

  final TextEditingController _descriptionController =
      TextEditingController();

  String? _selectedCategory;
  bool _isSubmitting = false;
  bool _alreadyReported = false;
  bool _checkingReport = true;

  @override
  void initState() {
    super.initState();
    _checkExistingComplaint();
  }

  @override
  void dispose() {
    _fareController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _checkExistingComplaint() async {
    try {
      final reported =
          await _complaintService.hasReportedRide(widget.rideId);

      if (!mounted) return;

      setState(() {
        _alreadyReported = reported;
        _checkingReport = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _checkingReport = false;
      });
    }
  }

  Future<void> _submitComplaint() async {
    final actualFare =
        double.tryParse(_fareController.text.trim());

    if (actualFare == null || actualFare < 0) {
      _showMessage('Please enter a valid actual fare.');
      return;
    }

    if (_selectedCategory == null) {
      _showMessage('Please select a complaint category.');
      return;
    }

    if (_descriptionController.text.trim().length < 5) {
      _showMessage('Please provide a more detailed explanation.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await _complaintService.submitComplaint(
        rideId: widget.rideId,
        actualFare: actualFare,
        category: _selectedCategory!,
        description: _descriptionController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _alreadyReported = true;
      });

      _showMessage('Your fare complaint was submitted successfully.');

      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        _showMessage(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildRideDetails(Map<String, dynamic> ride) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Completed Ride Details',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            _detailRow(
              'Driver',
              ride['driverName'] ?? 'Driver',
            ),
            _detailRow(
              'Pickup',
              ride['pickupLocation'] ?? '',
            ),
            _detailRow(
              'Destination',
              ride['destination'] ?? '',
            ),
            _detailRow(
              'Ride ID',
              widget.rideId,
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value.toString(),
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComplaintForm(Map<String, dynamic> ride) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRideDetails(ride),
        const SizedBox(height: 20),
        const Text(
          'Report a Fare Problem',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Provide the actual fare you paid and explain '
          'the issue you experienced.',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 20),

        TextField(
          controller: _fareController,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
          ),
          decoration: InputDecoration(
            labelText: 'Actual Fare Paid',
            hintText: 'Enter amount in pesos',
            prefixText: '₱ ',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        const SizedBox(height: 18),

        DropdownButtonFormField<String>(
          initialValue: _selectedCategory,
          decoration: InputDecoration(
            labelText: 'Complaint Category',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          items: FareComplaintService.complaintCategories
              .map(
                (category) => DropdownMenuItem<String>(
                  value: category,
                  child: Text(category),
                ),
              )
              .toList(),
          onChanged: (value) {
            setState(() {
              _selectedCategory = value;
            });
          },
        ),

        const SizedBox(height: 18),

        TextField(
          controller: _descriptionController,
          maxLines: 5,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: 'Explain Your Complaint',
            hintText:
                'Describe what happened during your ride...',
            alignLabelWithHint: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        const SizedBox(height: 20),

        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _submitComplaint,
            style: ElevatedButton.styleFrom(
              backgroundColor: TriCoraTheme.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isSubmitting
                ? const CircularProgressIndicator(
                    color: Colors.white,
                  )
                : const Text(
                    'Submit Complaint',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fare Complaint'),
        backgroundColor: TriCoraTheme.red,
        foregroundColor: Colors.white,
      ),
      body: _checkingReport
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _alreadyReported
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 65,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Complaint Already Submitted',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'You have already submitted a fare '
                          'complaint for this ride.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : StreamBuilder<
                  DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('rides')
                      .doc(widget.rideId)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text(
                          'Unable to load ride information.',
                        ),
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    if (!snapshot.hasData ||
                        !snapshot.data!.exists) {
                      return const Center(
                        child: Text('Ride record not found.'),
                      );
                    }

                    final ride = snapshot.data!.data()!;

                    if (ride['status'] != 'completed') {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Only completed rides can be reported.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    return ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        _buildComplaintForm(ride),
                      ],
                    );
                  },
                ),
    );
  }
}
