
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

  // Bongao coordinates for desktop web testing.
  static const double _testLatitude = 5.0300;
  static const double _testLongitude = 119.7730;

  bool get _isWindowsWebTest => kIsWeb;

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

  // UPDATE DRIVER PERSONAL AND PUBLIC PROFILE INFORMATION.
  Future<void> updateDriverProfile({
    required String fullName,
    required String mobileNumber,
    required String driverBio,
    required int yearsOfExperience,
    required String serviceArea,
  }) async {
    final driverId = _driverId;

    if (driverId == null) {
      throw Exception('No driver is currently signed in.');
    }

    final cleanName = fullName.trim();
    final cleanMobile = mobileNumber.trim();
    final cleanBio = driverBio.trim();
    final cleanArea = serviceArea.trim();

    if (cleanName.length < 2 || cleanName.length > 100) {
      throw Exception(
        'Full name must be between 2 and 100 characters.',
      );
    }

    if (cleanMobile.length < 7 || cleanMobile.length > 20) {
      throw Exception('Enter a valid mobile number.');
    }

    if (cleanBio.length > 500) {
      throw Exception(
        'Your introduction cannot exceed 500 characters.',
      );
    }

    if (yearsOfExperience < 0 || yearsOfExperience > 60) {
      throw Exception(
        'Years of experience must be between 0 and 60.',
      );
    }

    if (cleanArea.length > 100) {
      throw Exception(
        'Service area cannot exceed 100 characters.',
      );
    }

    final userReference =
        _firestore.collection('users').doc(driverId);

    final publicReference =
        _firestore.collection('driver_public_profiles')
            .doc(driverId);

    await _firestore.runTransaction((transaction) async {
      final userSnapshot =
          await transaction.get(userReference);

      if (!userSnapshot.exists) {
        throw Exception('Driver profile not found.');
      }

      final userData = userSnapshot.data()!;

      if (userData['role'] != 'driver') {
        throw Exception('This account is not a driver.');
      }

      if (userData['accountStatus'] != 'active') {
        throw Exception('Your account is not active.');
      }

      final isApproved =
          userData['driverVerificationStatus'] == 'approved';

      DocumentSnapshot<Map<String, dynamic>>? publicSnapshot;

      if (isApproved) {
        publicSnapshot =
            await transaction.get(publicReference);
      }

      final profileData = <String, dynamic>{
        'fullName': cleanName,
        'mobileNumber': cleanMobile,
        'driverBio': cleanBio,
        'yearsOfExperience': yearsOfExperience,
        'serviceArea': cleanArea,
        'profileUpdatedAt': FieldValue.serverTimestamp(),
      };

      transaction.update(userReference, profileData);

      // Publish only passenger-safe information for approved drivers.
      if (isApproved) {
        final publicData = <String, dynamic>{
          'uid': driverId,
          'fullName': cleanName,
          'vehicleType': userData['vehicleType'] ?? 'Tricycle',
          'vehiclePlate': userData['vehiclePlate'] ?? '',
          'verificationStatus': 'approved',
          'availabilityStatus':
              userData['availabilityStatus'] ?? 'offline',
          'driverBio': cleanBio,
          'yearsOfExperience': yearsOfExperience,
         'serviceArea': cleanArea,
if (userData['avatarStoragePath'] != null)
  'avatarStoragePath': userData['avatarStoragePath'],
'updatedAt': FieldValue.serverTimestamp(),
        };

        if (publicSnapshot!.exists) {
          transaction.update(publicReference, publicData);
        } else {
          transaction.set(publicReference, publicData);
        }
      }
    });
  }


  // SAVE DRIVER AVATAR PATH TO PRIVATE AND PUBLIC PROFILES.
  Future<void> updateDriverAvatar(String avatarStoragePath) async {
    final driverId = _driverId;

    if (driverId == null) {
      throw Exception('No driver is currently signed in.');
    }

    if (avatarStoragePath.trim().isEmpty) {
      throw Exception('Invalid driver avatar path.');
    }

    final userReference =
        _firestore.collection('users').doc(driverId);

    final publicReference =
        _firestore.collection('driver_public_profiles').doc(driverId);

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userReference);

      if (!userSnapshot.exists) {
        throw Exception('Driver profile not found.');
      }

      final userData = userSnapshot.data()!;

      if (userData['role'] != 'driver') {
        throw Exception('This account is not a driver.');
      }

      if (userData['accountStatus'] != 'active') {
        throw Exception('Your account is not active.');
      }

      final isApproved =
          userData['driverVerificationStatus'] == 'approved';

      final avatarData = {
        'avatarStoragePath': avatarStoragePath,
        'profileUpdatedAt': FieldValue.serverTimestamp(),
      };

      DocumentSnapshot<Map<String, dynamic>>? publicSnapshot;

      if (isApproved) {
        publicSnapshot = await transaction.get(publicReference);
      }

      transaction.update(userReference, avatarData);

      if (isApproved) {
        final publicData = {
          'uid': driverId,
          'avatarStoragePath': avatarStoragePath,
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (publicSnapshot!.exists) {
          transaction.update(publicReference, publicData);
        } else {
          transaction.set(publicReference, publicData);
        }
      }
    });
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

    if (data['availabilityStatus'] == 'offline') {
      return;
    }

    final publicProfile = _firestore
        .collection('driver_public_profiles')
        .doc(driverId);

    // Desktop web test mode: use Bongao coordinates.
    if (_isWindowsWebTest) {
      await _saveDriverCoordinates(
        publicProfile,
        _testLatitude,
        _testLongitude,
      );
      return;
    }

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
        ).catchError((error) {});
      },
      onError: (error) {},
    );
  }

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

  Future<void> stopLocationTracking() async {
    await _locationSubscription?.cancel();
    _locationSubscription = null;
  }

  // Check whether the driver still has an accepted ride.
  Future<bool> hasActiveRide() async {
    final driverId = _driverId;

    if (driverId == null) {
      throw Exception('No driver is currently signed in.');
    }

    final activeRides = await _firestore
        .collection('rides')
        .where('driverId', isEqualTo: driverId)
        .where('status', isEqualTo: 'accepted')
        .limit(1)
        .get();

    return activeRides.docs.isNotEmpty;
  }

  // Update private and public availability together.
  // On Trip is controlled by accepting a ride, not manually.
  Future<void> updateAvailability(String status) async {
    if (status != 'available' && status != 'offline') {
      throw Exception(
        'On Trip is updated automatically when you accept a ride.',
      );
    }

    final driverId = _driverId;

    if (driverId == null) {
      throw Exception('No driver is currently signed in.');
    }

    final activeRideExists = await hasActiveRide();

    if (activeRideExists) {
      throw Exception(
        'You have an active passenger ride. Complete it before changing availability.',
      );
    }

    final userReference =
        _firestore.collection('users').doc(driverId);

    final publicReference =
        _firestore.collection('driver_public_profiles')
            .doc(driverId);

    await _firestore.runTransaction((transaction) async {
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

      if (status == 'available' && !isApproved) {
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
          'driverBio': data['driverBio'] ?? '',
          'yearsOfExperience':
              data['yearsOfExperience'] ?? 0,
          'serviceArea': data['serviceArea'] ?? '',
          if (data['avatarStoragePath'] != null)
  'avatarStoragePath': data['avatarStoragePath'],
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (publicSnapshot.exists) {
          transaction.update(publicReference, publicData);
        } else {
          transaction.set(publicReference, publicData);
        }
      }
    });

    if (status == 'offline') {
      await stopLocationTracking();
    } else {
      await startLocationTracking();
    }
  }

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
