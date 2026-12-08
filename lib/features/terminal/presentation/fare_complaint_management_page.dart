
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/tricora_theme.dart';

class FareComplaintManagementPage extends StatefulWidget {
  const FareComplaintManagementPage({super.key});

  @override
  State<FareComplaintManagementPage> createState() =>
      _FareComplaintManagementPageState();
}

class _FareComplaintManagementPageState
    extends State<FareComplaintManagementPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final Set<String> _processingComplaints = {};

  Stream<QuerySnapshot<Map<String, dynamic>>> get _complaintsStream =>
      _firestore
          .collection('fare_complaints')
          .orderBy('createdAt', descending: true)
          .snapshots();

  Future<void> _updateComplaint({
    required String complaintId,
    required String status,
    required String note,
  }) async {
    final admin = _auth.currentUser;

    if (admin == null) {
      _showMessage('Please sign in again.');
      return;
    }

    if (_processingComplaints.contains(complaintId)) return;

    setState(() {
      _processingComplaints.add(complaintId);
    });

    try {
      await _firestore
          .collection('fare_complaints')
          .doc(complaintId)
          .update({
        'status': status,
        'adminReviewedAt': FieldValue.serverTimestamp(),
        'adminReviewedBy': admin.uid,
        if (note.trim().isNotEmpty) 'adminNote': note.trim(),
      });

      if (!mounted) return;

      _showMessage(
        status == 'resolved'
            ? 'Complaint marked as resolved.'
            : 'Complaint marked as reviewed.',
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'Unable to update complaint: ${error.toString().replaceFirst('Exception: ', '')}',
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingComplaints.remove(complaintId);
        });
      }
    }
  }

  Future<void> _showReviewDialog({
    required String complaintId,
    required String status,
  }) async {
    final noteController = TextEditingController();

    final newStatus = status == 'pending' ? 'reviewed' : 'resolved';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          newStatus == 'reviewed'
              ? 'Mark Complaint as Reviewed'
              : 'Resolve Complaint',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              newStatus == 'reviewed'
                  ? 'Confirm that you have reviewed this fare complaint.'
                  : 'Confirm that this fare complaint has been resolved.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: noteController,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Admin Note (Optional)',
                hintText: 'Enter your review or resolution notes...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
          ],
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
            child: Text(
              newStatus == 'reviewed' ? 'Confirm Review' : 'Resolve',
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _updateComplaint(
        complaintId: complaintId,
        status: newStatus,
        note: noteController.text,
      );
    }

    noteController.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(
          'Fare Complaints',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: TriCoraTheme.navy,
        elevation: 0,
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _complaintsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _messageCard(
                Icons.error_outline,
                'Unable to load complaints. Check Firestore permissions.',
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: TriCoraTheme.red,
                ),
              );
            }

            final complaints = snapshot.data?.docs ?? [];

            if (complaints.isEmpty) {
              return _messageCard(
                Icons.check_circle_outline,
                'No fare complaints have been submitted yet.',
              );
            }

            final pendingCount = complaints
                .where((doc) => doc.data()['status'] == 'pending')
                .length;

            final reviewedCount = complaints
                .where((doc) => doc.data()['status'] == 'reviewed')
                .length;

            final resolvedCount = complaints
                .where((doc) => doc.data()['status'] == 'resolved')
                .length;

            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'Complaint Overview',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: TriCoraTheme.navy,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Review and manage fare complaints submitted by passengers.',
                  style: TextStyle(
                    color: TriCoraTheme.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _summaryCard(
                        'Pending',
                        pendingCount,
                        Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _summaryCard(
                        'Reviewed',
                        reviewedCount,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _summaryCard(
                        'Resolved',
                        resolvedCount,
                        Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Submitted Complaints',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: TriCoraTheme.navy,
                  ),
                ),
                const SizedBox(height: 14),
                ...complaints.map((document) {
                  return _complaintCard(
                    complaintId: document.id,
                    data: document.data(),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _summaryCard(String title, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _complaintCard({
    required String complaintId,
    required Map<String, dynamic> data,
  }) {
    final status = (data['status'] ?? 'pending').toString();
    final isProcessing = _processingComplaints.contains(complaintId);

    final Color statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(17),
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
                Icons.report_problem_outlined,
                color: TriCoraTheme.red,
                size: 23,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Fare Complaint',
                  style: TextStyle(
                    color: TriCoraTheme.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              _statusBadge(status, statusColor),
            ],
          ),
          const Divider(height: 25),
          _detailRow(
            Icons.person_outline,
            'Passenger',
            data['passengerName'] ?? 'Not provided',
          ),
          _detailRow(
            Icons.directions_car_outlined,
            'Driver',
            data['driverName'] ?? 'Not provided',
          ),
          _detailRow(
            Icons.trip_origin,
            'Pickup',
            data['pickupLocation'] ?? 'Not provided',
          ),
          _detailRow(
            Icons.location_on_outlined,
            'Destination',
            data['destination'] ?? 'Not provided',
          ),
          _detailRow(
            Icons.payments_outlined,
            'Actual Fare Paid',
            '₱${data['actualFare'] ?? 0}',
          ),
          _detailRow(
            Icons.category_outlined,
            'Category',
            data['category'] ?? 'Not specified',
          ),
          const SizedBox(height: 10),
          const Text(
            'Passenger Explanation',
            style: TextStyle(
              color: TriCoraTheme.navy,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F8FA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              (data['description'] ?? 'No description provided').toString(),
              style: const TextStyle(
                color: TriCoraTheme.navy,
                height: 1.5,
                fontSize: 13,
              ),
            ),
          ),
          if ((data['adminNote'] ?? '').toString().trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Admin Note',
              style: TextStyle(
                color: TriCoraTheme.navy,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              data['adminNote'].toString(),
              style: const TextStyle(
                color: TriCoraTheme.muted,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (isProcessing)
            const Center(
              child: CircularProgressIndicator(
                color: TriCoraTheme.red,
              ),
            )
          else if (status == 'pending' || status == 'reviewed')
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showReviewDialog(
                  complaintId: complaintId,
                  status: status,
                ),
                icon: Icon(
                  status == 'pending'
                      ? Icons.fact_check_outlined
                      : Icons.check_circle_outline,
                ),
                label: Text(
                  status == 'pending'
                      ? 'Mark as Reviewed'
                      : 'Mark as Resolved',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: status == 'pending'
                      ? TriCoraTheme.navy
                      : Colors.green.shade700,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(46),
                ),
              ),
            )
          else
            const Row(
              children: [
                Icon(
                  Icons.verified,
                  color: Colors.green,
                  size: 18,
                ),
                SizedBox(width: 7),
                Text(
                  'Complaint resolved',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 17,
            color: TriCoraTheme.muted,
          ),
          const SizedBox(width: 9),
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                color: TriCoraTheme.muted,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.toString(),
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

  Color _statusColor(String status) {
    switch (status) {
      case 'reviewed':
        return Colors.blue;
      case 'resolved':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  Widget _messageCard(IconData icon, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: TriCoraTheme.muted,
            ),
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
      ),
    );
  }
}
