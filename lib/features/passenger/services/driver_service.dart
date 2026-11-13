
import 'package:cloud_firestore/cloud_firestore.dart';

class DriverService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getAvailableDrivers() {
    return _firestore
        .collection('driver_public_profiles')
        .where('verificationStatus', isEqualTo: 'approved')
        .where('availabilityStatus', isEqualTo: 'available')
        .snapshots();
  }
}
