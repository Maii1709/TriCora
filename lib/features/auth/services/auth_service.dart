
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<UserCredential> registerUser({
    required String fullName,
    required String mobileNumber,
    required String email,
    required String password,
    required String role,
    String? vehicleType,
    String? vehiclePlate,
  }) async {
    if (role != 'passenger' && role != 'driver') {
      throw Exception('Invalid registration role.');
    }

    if (role == 'driver' &&
        ((vehicleType == null || vehicleType.trim().isEmpty) ||
            (vehiclePlate == null || vehiclePlate.trim().isEmpty))) {
      throw Exception('Vehicle type and plate number are required.');
    }

    UserCredential? credential;

    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Account creation failed.');
      }

      final Map<String, dynamic> userData = {
        'uid': user.uid,
        'fullName': fullName.trim(),
        'mobileNumber': mobileNumber.trim(),
        'email': email.trim(),
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
        'accountStatus': 'active',
      };

      if (role == 'driver') {
        userData.addAll({
          'vehicleType': vehicleType!.trim(),
          'vehiclePlate': vehiclePlate!.trim().toUpperCase(),
          'driverVerificationStatus': 'pending',
          'availabilityStatus': 'offline',
          'isAvailable': false,
          'latitude': null,
          'longitude': null,
        });
      }

      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(userData);

      return credential;
    } catch (error) {
      if (credential?.user != null) {
        try {
          await credential!.user!.delete();
        } catch (_) {
          // Account cleanup may require recent authentication.
        }
      }

      rethrow;
    }
  }

  Future<UserCredential> signInUser({
    required String email,
    required String password,
    required String expectedRole,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Unable to sign in.');
    }

    final document = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();

    if (!document.exists) {
      await _auth.signOut();
      throw Exception('User profile not found.');
    }

    final data = document.data()!;

    if (data['role'] != expectedRole) {
      await _auth.signOut();
      throw Exception(
        'Your account is not registered as $expectedRole.',
      );
    }

    if (data['accountStatus'] == 'disabled') {
      await _auth.signOut();
      throw Exception('This account has been disabled.');
    }

    return credential;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  User? get currentUser => _auth.currentUser;
}
