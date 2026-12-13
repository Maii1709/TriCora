
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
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

  // CREATE A RIDE REQUEST.
  // Coordinates are optional until the passenger map picker
  // is connected.
Future<String> createRideRequest({
  required String driverId,
  required String pickupLocation,
  required String destination,
  required GeoPoint pickupCoordinates,
  required GeoPoint destinationCoordinates,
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

    debugPrint('[RIDE DEBUG] Booking started.');
    debugPrint('[RIDE DEBUG] Passenger UID: $passengerId');
    debugPrint('[RIDE DEBUG] Selected driver ID: $driverId');

    try {
      return await _firestore.runTransaction((transaction) async {
      debugPrint('[RIDE DEBUG] Transaction callback started.');

      debugPrint('[RIDE DEBUG] Reading passenger profile...');
      final passengerSnapshot =
          await transaction.get(passengerRef);
      debugPrint(
        '[RIDE DEBUG] Passenger profile read. Exists: ${passengerSnapshot.exists}',
      );

      debugPrint('[RIDE DEBUG] Reading public driver profile...');
      final publicDriverSnapshot =
          await transaction.get(publicDriverRef);
      debugPrint(
        '[RIDE DEBUG] Public driver profile read. Exists: ${publicDriverSnapshot.exists}',
      );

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

      debugPrint('[RIDE DEBUG] Both profile reads succeeded.');
      debugPrint('[RIDE DEBUG] Preparing ride document: ${rideRef.id}');
      debugPrint(
        '[RIDE DEBUG] Passenger name: ${passenger['fullName'] ?? 'Passenger'}',
      );
      debugPrint(
        '[RIDE DEBUG] Passenger mobile present: ${(passenger['mobileNumber'] ?? '').toString().isNotEmpty}',
      );
      debugPrint('[RIDE DEBUG] Driver name: $driverName');
      debugPrint('[RIDE DEBUG] Vehicle type: $vehicleType');
      debugPrint('[RIDE DEBUG] Vehicle plate: $vehiclePlate');
      debugPrint('[RIDE DEBUG] Pickup and destination are present.');
      debugPrint(
        '[RIDE DEBUG] Pickup coordinates: ${pickupCoordinates.latitude}, ${pickupCoordinates.longitude}',
      );
      debugPrint(
        '[RIDE DEBUG] Destination coordinates: ${destinationCoordinates.latitude}, ${destinationCoordinates.longitude}',
      );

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

        // MAP COORDINATES
        'pickupCoordinates': pickupCoordinates,
        'destinationCoordinates': destinationCoordinates,
        'driverLocation': null,
        'lastLocationUpdatedAt': null,

        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

    
      // NOTIFY THE SELECTED DRIVER ABOUT THE NEW RIDE REQUEST.
      transaction.set(
        notificationRef,
        _notificationData(
          recipientId: driverId,
          recipientRole: 'driver',
          title: 'New Ride Request',
          message:
              '${passenger['fullName'] ?? 'A passenger'} sent you a ride request.',
          type: 'new_ride_request',
          rideId: rideRef.id,
        ),
      );


      debugPrint(
        '[RIDE DEBUG] Ride write added to transaction. Waiting for transaction commit.',
      );
      return rideRef.id;
      });
    } catch (error, stackTrace) {
      debugPrint('========== RIDE SERVICE TRANSACTION ERROR ==========');
      debugPrint('[RIDE DEBUG] Error type: ${error.runtimeType}');
      debugPrint('[RIDE DEBUG] Error: $error');
      debugPrint('[RIDE DEBUG] Stack trace: $stackTrace');
      debugPrint('====================================================');
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  // GET AVAILABLE DRIVERS FOR BOOKING.
  Stream<QuerySnapshot<Map<String, dynamic>>>
      getAvailableDrivers() {
    return _firestore
        .collection('driver_public_profiles')
        .where('verificationStatus', isEqualTo: 'approved')
        .where('availabilityStatus', isEqualTo: 'available')
        .snapshots();
  }

  // GET INCOMING REQUESTS FOR THE SIGNED-IN DRIVER.
  Stream<QuerySnapshot<Map<String, dynamic>>>
      getDriverRequests() {
    return _firestore
        .collection('rides')
        .where('driverId', isEqualTo: _uid)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // GET RIDE HISTORY AND CURRENT REQUESTS FOR PASSENGER.
  Stream<QuerySnapshot<Map<String, dynamic>>>
      getPassengerRides() {
    return _firestore
        .collection('rides')
        .where('passengerId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ACCEPT A RIDE REQUEST.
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

  // UPDATE DRIVER'S LIVE GPS LOCATION.
  Future<void> updateDriverLocation({
    required String rideId,
    required double latitude,
    required double longitude,
  }) async {
    final driverId = _uid;

    if (latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw Exception('Invalid GPS coordinates.');
    }

    final rideRef =
        _firestore.collection('rides').doc(rideId);

    await _firestore.runTransaction((transaction) async {
      final rideSnapshot = await transaction.get(rideRef);

      if (!rideSnapshot.exists) {
        throw Exception('Ride not found.');
      }

      final ride = rideSnapshot.data()!;

      if (ride['driverId'] != driverId ||
          ride['status'] != 'accepted') {
        throw Exception('You do not have an active ride.');
      }

      transaction.update(rideRef, {
        'driverLocation': GeoPoint(latitude, longitude),
        'lastLocationUpdatedAt':
            FieldValue.serverTimestamp(),
      });
    });
  }

  // COMPLETE AN ACCEPTED RIDE AND RECORD THE ACTUAL FARE.
  Future<void> completeRide(
    String rideId, {
    required double fareAmount,
  }) async {
    final driverId = _uid;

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

  // DECLINE A RIDE REQUEST.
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

  // CANCEL A PENDING PASSENGER REQUEST.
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

  // DELETE A RIDE RECORD OWNED BY THE SIGNED-IN PASSENGER.
  // The ownership check is performed immediately before deletion.
  Future<void> deletePassengerRide(String rideId) async {
    final passengerId = _uid;
    final rideRef = _firestore.collection('rides').doc(rideId);

    await _firestore.runTransaction((transaction) async {
      final rideSnapshot = await transaction.get(rideRef);

      if (!rideSnapshot.exists) {
        throw Exception('Ride record not found.');
      }

      final ride = rideSnapshot.data()!;

      if (ride['passengerId'] != passengerId) {
        throw Exception('You can only delete your own ride records.');
      }

      transaction.delete(rideRef);
    });
  }

}
