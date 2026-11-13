
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TerminalService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Retrieve pending driver applications.
  Stream<QuerySnapshot<Map<String, dynamic>>>
      getPendingDriverApplications() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'driver')
        .where('driverVerificationStatus', isEqualTo: 'pending')
        .snapshots();
  }

  // Approve or reject a pending driver application.
  Future<void> reviewDriverApplication({
    required String driverId,
    required String decision,
  }) async {
    if (decision != 'approved' && decision != 'rejected') {
      throw Exception('Invalid verification decision.');
    }

    final operator = _auth.currentUser;

    if (operator == null) {
      throw Exception('You must sign in first.');
    }

    final driverRef = _firestore.collection('users').doc(driverId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(driverRef);

      if (!snapshot.exists) {
        throw Exception('Driver application not found.');
      }

      final data = snapshot.data()!;

      if (data['role'] != 'driver') {
        throw Exception('This account is not a driver.');
      }

      if (data['driverVerificationStatus'] != 'pending') {
        throw Exception('This application has already been reviewed.');
      }

      transaction.update(driverRef, {
        'driverVerificationStatus': decision,
        'verificationReviewedAt': FieldValue.serverTimestamp(),
        'verificationReviewedBy': operator.uid,
      });
    });
  }
}
