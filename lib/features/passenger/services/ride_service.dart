
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RideService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('You must be signed in to continue.');
    }

    return user.uid;
  }

  // CREATE A RIDE REQUEST
  Future<String> createRideRequest({
    required String driverId,
    required String pickupLocation,
    required String destination,
  }) async {
    final passengerId = _uid;

    if (driverId.isEmpty ||
        pickupLocation.trim().isEmpty ||
        destination.trim().isEmpty) {
      throw Exception('Please complete all ride details.');
    }

    if (pickupLocation.trim().toLowerCase() ==
        destination.trim().toLowerCase()) {
      throw Exception(
        'Pickup and destination cannot be the same.',
      );
    }

    final passengerRef =
        _firestore.collection('users').doc(passengerId);

    final driverRef =
        _firestore.collection('users').doc(driverId);

    final publicDriverRef =
        _firestore.collection('driver_public_profiles').doc(driverId);

    final rideRef = _firestore.collection('rides').doc();

    return _firestore.runTransaction((transaction) async {
      final passengerSnapshot =
          await transaction.get(passengerRef);

      final driverSnapshot =
          await transaction.get(driverRef);

      final publicDriverSnapshot =
          await transaction.get(publicDriverRef);

      if (!passengerSnapshot.exists ||
          !driverSnapshot.exists ||
          !publicDriverSnapshot.exists) {
        throw Exception('Passenger or driver profile not found.');
      }

      final passenger = passengerSnapshot.data()!;
      final driver = driverSnapshot.data()!;

      if (passenger['role'] != 'passenger') {
        throw Exception('Only passengers can request rides.');
      }

      if (driver['role'] != 'driver' ||
          driver['accountStatus'] != 'active' ||
          driver['driverVerificationStatus'] != 'approved' ||
          driver['availabilityStatus'] != 'available') {
        throw Exception(
          'This driver is no longer available.',
        );
      }

      transaction.set(rideRef, {
        'rideId': rideRef.id,
        'passengerId': passengerId,
        'passengerName': passenger['fullName'] ?? 'Passenger',
        'passengerMobile': passenger['mobileNumber'] ?? '',
        'driverId': driverId,
        'driverName': driver['fullName'] ?? 'Driver',
        'vehicleType': driver['vehicleType'] ?? 'Tricycle',
        'vehiclePlate': driver['vehiclePlate'] ?? '',
        'pickupLocation': pickupLocation.trim(),
        'destination': destination.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return rideRef.id;
    });
  }

  // GET AVAILABLE DRIVERS FOR BOOKING
  Stream<QuerySnapshot<Map<String, dynamic>>>
      getAvailableDrivers() {
    return _firestore
        .collection('driver_public_profiles')
        .where('verificationStatus', isEqualTo: 'approved')
        .where('availabilityStatus', isEqualTo: 'available')
        .snapshots();
  }

  // GET INCOMING REQUESTS FOR THE SIGNED-IN DRIVER
  Stream<QuerySnapshot<Map<String, dynamic>>>
      getDriverRequests() {
    return _firestore
        .collection('rides')
        .where('driverId', isEqualTo: _uid)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // GET RIDE HISTORY AND CURRENT REQUESTS FOR PASSENGER
  Stream<QuerySnapshot<Map<String, dynamic>>>
      getPassengerRides() {
    return _firestore
        .collection('rides')
        .where('passengerId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ACCEPT A RIDE REQUEST
  Future<void> acceptRideRequest(String rideId) async {
    final driverId = _uid;

    final rideRef =
        _firestore.collection('rides').doc(rideId);

    final driverRef =
        _firestore.collection('users').doc(driverId);

    final publicDriverRef =
        _firestore.collection('driver_public_profiles').doc(driverId);

    await _firestore.runTransaction((transaction) async {
      final rideSnapshot = await transaction.get(rideRef);
      final driverSnapshot = await transaction.get(driverRef);
      final publicDriverSnapshot =
          await transaction.get(publicDriverRef);

      if (!rideSnapshot.exists ||
          !driverSnapshot.exists ||
          !publicDriverSnapshot.exists) {
        throw Exception('Ride or driver profile not found.');
      }

      final ride = rideSnapshot.data()!;
      final driver = driverSnapshot.data()!;

      if (ride['driverId'] != driverId ||
          ride['status'] != 'pending') {
        throw Exception(
          'This ride request is no longer available.',
        );
      }

      if (driver['role'] != 'driver' ||
          driver['accountStatus'] != 'active' ||
          driver['driverVerificationStatus'] != 'approved' ||
          driver['availabilityStatus'] != 'available') {
        throw Exception(
          'Your account is not currently available for a ride.',
        );
      }

      transaction.update(rideRef, {
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      transaction.update(driverRef, {
        'availabilityStatus': 'on_trip',
        'isAvailable': false,
      });

      transaction.update(publicDriverRef, {
        'availabilityStatus': 'on_trip',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // DECLINE A RIDE REQUEST
  Future<void> declineRideRequest(String rideId) async {
    final driverId = _uid;

    final rideRef =
        _firestore.collection('rides').doc(rideId);

    await _firestore.runTransaction((transaction) async {
      final rideSnapshot = await transaction.get(rideRef);

      if (!rideSnapshot.exists) {
        throw Exception('Ride request not found.');
      }

      final ride = rideSnapshot.data()!;

      if (ride['driverId'] != driverId ||
          ride['status'] != 'pending') {
        throw Exception(
          'This ride request can no longer be declined.',
        );
      }

      transaction.update(rideRef, {
        'status': 'declined',
        'declinedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // CANCEL A PENDING PASSENGER REQUEST
  Future<void> cancelRideRequest(String rideId) async {
    final passengerId = _uid;

    final rideRef =
        _firestore.collection('rides').doc(rideId);

    await _firestore.runTransaction((transaction) async {
      final rideSnapshot = await transaction.get(rideRef);

      if (!rideSnapshot.exists) {
        throw Exception('Ride request not found.');
      }

      final ride = rideSnapshot.data()!;

      if (ride['passengerId'] != passengerId ||
          ride['status'] != 'pending') {
        throw Exception(
          'Only your pending ride requests can be cancelled.',
        );
      }

      transaction.update(rideRef, {
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
