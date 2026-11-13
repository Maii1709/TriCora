
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DriverService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _driverId => _auth.currentUser?.uid;

  // Get the currently signed-in driver's private profile.
  Stream<DocumentSnapshot<Map<String, dynamic>>>
      getDriverProfile() {
    final driverId = _driverId;

    if (driverId == null) {
      throw Exception('No driver is currently signed in.');
    }

    return _firestore
        .collection('users')
        .doc(driverId)
        .snapshots();
  }

  // Update private and public availability together.
  Future<void> updateAvailability(String status) async {
    const allowedStatuses = [
      'available',
      'on_trip',
      'offline',
    ];

    if (!allowedStatuses.contains(status)) {
      throw Exception('Invalid availability status.');
    }

    final driverId = _driverId;

    if (driverId == null) {
      throw Exception('No driver is currently signed in.');
    }

    final userReference =
        _firestore.collection('users').doc(driverId);

    final publicReference =
        _firestore.collection('driver_public_profiles')
            .doc(driverId);

    await _firestore.runTransaction((transaction) async {
      // Complete all reads before writing.
      final snapshot = await transaction.get(userReference);
      final publicSnapshot =
          await transaction.get(publicReference);

      if (!snapshot.exists) {
        throw Exception('Driver profile not found.');
      }

      final data = snapshot.data()!;

      if (data['role'] != 'driver') {
        throw Exception('This account is not a driver.');
      }

      if (data['accountStatus'] != 'active') {
        throw Exception('Your account is not active.');
      }

      final isApproved =
          data['driverVerificationStatus'] == 'approved';

      if (status != 'offline' && !isApproved) {
        throw Exception(
          'Your driver account must be approved before going online.',
        );
      }

      transaction.update(userReference, {
        'availabilityStatus': status,
        'isAvailable': status == 'available',
      });

      // Only approved drivers can maintain public profiles.
      if (isApproved) {
        final publicData = <String, dynamic>{
          'uid': driverId,
          'fullName': data['fullName'],
          'vehicleType': data['vehicleType'],
          'vehiclePlate': data['vehiclePlate'],
          'verificationStatus': 'approved',
          'availabilityStatus': status,
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (publicSnapshot.exists) {
          transaction.update(publicReference, publicData);
        } else {
          transaction.set(publicReference, publicData);
        }
      }
    });
  }

  // Get the current driver's profile once.
  Future<Map<String, dynamic>> getDriverDetails() async {
    final driverId = _driverId;

    if (driverId == null) {
      throw Exception('No driver is currently signed in.');
    }

    final snapshot = await _firestore
        .collection('users')
        .doc(driverId)
        .get();

    if (!snapshot.exists) {
      throw Exception('Driver profile not found.');
    }

    return snapshot.data()!;
  }
}
