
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

  // CREATE A NOTIFICATION DOCUMENT.
  Map<String, dynamic> _notificationData({
    required String recipientId,
    required String recipientRole,
    required String title,
    required String message,
    required String type,
    required String rideId,
  }) {
    return {
      'recipientId': recipientId,
      'recipientRole': recipientRole,
      'senderId': _uid,
      'title': title,
      'message': message,
      'type': type,
      'rideId': rideId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    };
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

    final publicDriverRef = _firestore
        .collection('driver_public_profiles')
        .doc(driverId);

    final rideRef = _firestore.collection('rides').doc();

    final notificationRef =
        _firestore.collection('notifications').doc();

    return _firestore.runTransaction((transaction) async {
      final passengerSnapshot =
          await transaction.get(passengerRef);

      final publicDriverSnapshot =
          await transaction.get(publicDriverRef);

      if (!passengerSnapshot.exists) {
        throw Exception('Passenger profile not found.');
      }

      if (!publicDriverSnapshot.exists) {
        throw Exception('Driver profile not found.');
      }

      final passenger = passengerSnapshot.data()!;
      final driver = publicDriverSnapshot.data()!;

      if (passenger['role'] != 'passenger' ||
          passenger['accountStatus'] != 'active') {
        throw Exception(
          'Your passenger account is not active.',
        );
      }

      if (driver['verificationStatus'] != 'approved' ||
          driver['availabilityStatus'] != 'available') {
        throw Exception(
          'This driver is no longer available.',
        );
      }

      final driverName =
          driver['fullName']?.toString() ?? '';

      final vehicleType =
          driver['vehicleType']?.toString() ?? '';

      final vehiclePlate =
          driver['vehiclePlate']?.toString() ?? '';

      if (driverName.isEmpty ||
          vehicleType.isEmpty ||
          vehiclePlate.isEmpty) {
        throw Exception(
          'The selected driver profile is incomplete.',
        );
      }

      transaction.set(rideRef, {
        'rideId': rideRef.id,
        'passengerId': passengerId,
        'passengerName': passenger['fullName'] ?? 'Passenger',
        'passengerMobile': passenger['mobileNumber'] ?? '',
        'driverId': driverId,
        'driverName': driverName,
        'vehicleType': vehicleType,
        'vehiclePlate': vehiclePlate,
        'pickupLocation': pickupLocation.trim(),
        'destination': destination.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Notify the driver about the new ride request.
      transaction.set(
        notificationRef,
        _notificationData(
          recipientId: driverId,
          recipientRole: 'driver',
          title: 'New Ride Request',
          message:
              '${passenger['fullName'] ?? 'A passenger'} requested a ride from ${pickupLocation.trim()} to ${destination.trim()}.',
          type: 'new_ride_request',
          rideId: rideRef.id,
        ),
      );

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

    final publicDriverRef = _firestore
        .collection('driver_public_profiles')
        .doc(driverId);

    final notificationRef =
        _firestore.collection('notifications').doc();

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

      // Notify the passenger.
      transaction.set(
        notificationRef,
        _notificationData(
          recipientId: ride['passengerId'],
          recipientRole: 'passenger',
          title: 'Ride Accepted',
          message:
              '${ride['driverName']} accepted your ride request.',
          type: 'ride_accepted',
          rideId: rideId,
        ),
      );
    });
  }

  // COMPLETE AN ACCEPTED RIDE AND RECORD THE ACTUAL FARE.
  Future<void> completeRide(
    String rideId, {
    required double fareAmount,
  }) async {
    final driverId = _uid;

    // Validate the actual agreed fare.
    if (!fareAmount.isFinite ||
        fareAmount <= 0 ||
        fareAmount > 100000) {
      throw Exception('Please enter a valid fare amount.');
    }

    final rideRef =
        _firestore.collection('rides').doc(rideId);

    final driverRef =
        _firestore.collection('users').doc(driverId);

    final publicDriverRef = _firestore
        .collection('driver_public_profiles')
        .doc(driverId);

    final notificationRef =
        _firestore.collection('notifications').doc();

    await _firestore.runTransaction((transaction) async {
      final rideSnapshot = await transaction.get(rideRef);
      final driverSnapshot = await transaction.get(driverRef);
      final publicDriverSnapshot =
          await transaction.get(publicDriverRef);

      if (!rideSnapshot.exists ||
          !driverSnapshot.exists ||
          !publicDriverSnapshot.exists) {
        throw Exception(
          'Ride or driver profile not found.',
        );
      }

      final ride = rideSnapshot.data()!;
      final driver = driverSnapshot.data()!;

      if (ride['driverId'] != driverId ||
          ride['status'] != 'accepted') {
        throw Exception(
          'Only your accepted rides can be completed.',
        );
      }

      if (driver['role'] != 'driver' ||
          driver['accountStatus'] != 'active' ||
          driver['driverVerificationStatus'] != 'approved' ||
          driver['availabilityStatus'] != 'on_trip') {
        throw Exception(
          'Your driver account is not currently on an active trip.',
        );
      }

      // Save the actual agreed fare and complete the ride.
      transaction.update(rideRef, {
        'status': 'completed',
        'fareAmount': fareAmount,
        'fareCurrency': 'PHP',
        'fareRecordedAt': FieldValue.serverTimestamp(),
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Make the driver available for another ride.
      transaction.update(driverRef, {
        'availabilityStatus': 'available',
        'isAvailable': true,
      });

      transaction.update(publicDriverRef, {
        'availabilityStatus': 'available',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Notify the passenger.
      transaction.set(
        notificationRef,
        _notificationData(
          recipientId: ride['passengerId'],
          recipientRole: 'passenger',
          title: 'Ride Completed',
          message:
              'Your ride with ${ride['driverName']} has been completed.',
          type: 'ride_completed',
          rideId: rideId,
        ),
      );
    });
  }

  // DECLINE A RIDE REQUEST
  Future<void> declineRideRequest(String rideId) async {
    final driverId = _uid;

    final rideRef =
        _firestore.collection('rides').doc(rideId);

    final notificationRef =
        _firestore.collection('notifications').doc();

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

      // Notify the passenger.
      transaction.set(
        notificationRef,
        _notificationData(
          recipientId: ride['passengerId'],
          recipientRole: 'passenger',
          title: 'Ride Request Declined',
          message:
              '${ride['driverName']} declined your ride request.',
          type: 'ride_declined',
          rideId: rideId,
        ),
      );
    });
  }

  // CANCEL A PENDING PASSENGER REQUEST
  Future<void> cancelRideRequest(String rideId) async {
    final passengerId = _uid;

    final rideRef =
        _firestore.collection('rides').doc(rideId);

    final notificationRef =
        _firestore.collection('notifications').doc();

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

      // Notify the driver.
      transaction.set(
        notificationRef,
        _notificationData(
          recipientId: ride['driverId'],
          recipientRole: 'driver',
          title: 'Ride Request Cancelled',
          message:
              '${ride['passengerName']} cancelled the ride request.',
          type: 'ride_cancelled',
          rideId: rideId,
        ),
      );
    });
  }
}
