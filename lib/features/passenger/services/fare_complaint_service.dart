
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FareComplaintService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const List<String> complaintCategories = [
    'Overcharged',
    'Fare Above Suggested Range',
    'Unexpected Additional Charge',
    'Other',
  ];

  Future<void> submitComplaint({
    required String rideId,
    required double actualFare,
    required String category,
    required String description,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in again.');
    }

    if (actualFare < 0 || !actualFare.isFinite) {
      throw Exception('Please enter a valid fare amount.');
    }

    if (!complaintCategories.contains(category)) {
      throw Exception('Please select a valid complaint category.');
    }

    final trimmedDescription = description.trim();

    if (trimmedDescription.length < 5 ||
        trimmedDescription.length > 1000) {
      throw Exception(
        'Description must contain 5 to 1000 characters.',
      );
    }

    final complaintsRef = _firestore.collection('fare_complaints');

    // Check for an existing complaint using a query.
    // This avoids directly reading a complaint document
    // that may not exist yet.
    final existingComplaint = await complaintsRef
        .where('passengerId', isEqualTo: user.uid)
        .where('rideId', isEqualTo: rideId)
        .limit(1)
        .get();

    if (existingComplaint.docs.isNotEmpty) {
      throw Exception(
        'A complaint has already been submitted for this ride.',
      );
    }

    // Generate a new document ID for the complaint.
    final complaintRef = complaintsRef.doc();

    final rideRef = _firestore.collection('rides').doc(rideId);
    final userRef = _firestore.collection('users').doc(user.uid);

    await _firestore.runTransaction((transaction) async {
      // Read the ride and passenger profile.
      // Both reads are permitted for their respective owners.
      final rideSnapshot = await transaction.get(rideRef);
      final userSnapshot = await transaction.get(userRef);

      if (!rideSnapshot.exists) {
        throw Exception('Ride record not found.');
      }

      if (!userSnapshot.exists) {
        throw Exception('Passenger profile not found.');
      }

      final ride = rideSnapshot.data()!;
      final passenger = userSnapshot.data()!;

      if (ride['passengerId'] != user.uid) {
        throw Exception(
          'You can only report your own rides.',
        );
      }

      if (ride['status'] != 'completed') {
        throw Exception(
          'Only completed rides can be reported.',
        );
      }

      if (passenger['role'] != 'passenger' ||
          passenger['accountStatus'] != 'active') {
        throw Exception(
          'Your passenger account is not active.',
        );
      }

      // Create the complaint.
      transaction.set(complaintRef, {
        'complaintId': complaintRef.id,
        'rideId': rideId,
        'passengerId': user.uid,
        'passengerName': ride['passengerName'],
        'driverId': ride['driverId'],
        'driverName': ride['driverName'],
        'pickupLocation': ride['pickupLocation'],
        'destination': ride['destination'],
        'actualFare': actualFare,
        'category': category,
        'description': trimmedDescription,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getPassengerComplaints() {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in again.');
    }

    return _firestore
        .collection('fare_complaints')
        .where('passengerId', isEqualTo: user.uid)
        .snapshots();
  }

  Future<bool> hasReportedRide(String rideId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in again.');
    }

    // Query only the signed-in passenger's complaints.
    final result = await _firestore
        .collection('fare_complaints')
        .where('passengerId', isEqualTo: user.uid)
        .where('rideId', isEqualTo: rideId)
        .limit(1)
        .get();

    return result.docs.isNotEmpty;
  }
}
