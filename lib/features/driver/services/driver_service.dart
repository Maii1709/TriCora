
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class DriverService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  StreamSubscription<Position>? _locationSubscription;

  String? get _driverId => _auth.currentUser?.uid;

  // TEMPORARY DESKTOP TEST MODE
  // Bongao, Tawi-Tawi coordinates.
  static const double _testLatitude = 5.0300;
  static const double _testLongitude = 119.7730;

  // Use test coordinates only when running in a Windows browser.
  bool get _isWindowsWebTest => kIsWeb;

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

  // Check and request GPS permission.
  Future<bool> _checkLocationPermission() async {
    final serviceEnabled =
        await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception(
        'Please enable your device location service.',
      );
    }

    LocationPermission permission =
        await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permission is required to share your driver location.',
      );
    }

    return true;
  }

  // Start sharing the driver's location.
  Future<void> startLocationTracking() async {
    final driverId = _driverId;

    if (driverId == null) {
      throw Exception('No driver is currently signed in.');
    }

    // Avoid creating duplicate GPS subscriptions.
    if (_locationSubscription != null) {
      return;
    }

    final profile = await _firestore
        .collection('users')
        .doc(driverId)
        .get();

    if (!profile.exists) {
      throw Exception('Driver profile not found.');
    }

    final data = profile.data()!;

    if (data['role'] != 'driver' ||
        data['accountStatus'] != 'active' ||
        data['driverVerificationStatus'] != 'approved') {
      throw Exception(
        'Only active and approved drivers can share their location.',
      );
    }

    final availability = data['availabilityStatus'];

    if (availability == 'offline') {
      return;
    }

    final publicProfile = _firestore
        .collection('driver_public_profiles')
        .doc(driverId);

    // DESKTOP TEST MODE:
    // Save Bongao coordinates instead of using inaccurate PC location.
    if (_isWindowsWebTest) {
      await _saveDriverCoordinates(
        publicProfile,
        _testLatitude,
        _testLongitude,
      );

      return;
    }

    // REAL DEVICE GPS:
    await _checkLocationPermission();

    final currentPosition =
        await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );

    await _saveDriverLocation(
      publicProfile,
      currentPosition,
    );

    // Continue updating the location as the driver moves.
    _locationSubscription =
        Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen(
      (position) {
        _saveDriverLocation(
          publicProfile,
          position,
        ).catchError((error) {
          // Prevent an unhandled Firestore update error.
        });
      },
      onError: (error) {
        // GPS stream errors should not crash the application.
      },
    );
  }

  // Save actual GPS coordinates.
  Future<void> _saveDriverLocation(
    DocumentReference<Map<String, dynamic>> reference,
    Position position,
  ) async {
    await _saveDriverCoordinates(
      reference,
      position.latitude,
      position.longitude,
    );
  }

  // Save coordinates in Firestore.
  Future<void> _saveDriverCoordinates(
    DocumentReference<Map<String, dynamic>> reference,
    double latitude,
    double longitude,
  ) async {
    await reference.update({
      'latitude': latitude,
      'longitude': longitude,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Stop sharing the driver's GPS location.
  Future<void> stopLocationTracking() async {
    await _locationSubscription?.cancel();
    _locationSubscription = null;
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

    // Start or stop location sharing based on availability.
    if (status == 'offline') {
      await stopLocationTracking();
    } else {
      await startLocationTracking();
    }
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
