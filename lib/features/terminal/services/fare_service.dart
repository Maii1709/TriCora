
import 'package:cloud_firestore/cloud_firestore.dart';

class FareService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _fareCollection =>
      _firestore.collection('fare_guides');

  Stream<QuerySnapshot<Map<String, dynamic>>> getFareGuides() {
    return _fareCollection
        .orderBy('origin')
        .snapshots();
  }

  Future<void> addFareGuide({
    required String origin,
    required String destination,
    required double minimumFare,
    required double maximumFare,
  }) async {
    _validateFare(origin, destination, minimumFare, maximumFare);

    await _fareCollection.add({
      'origin': origin.trim(),
      'destination': destination.trim(),
      'minimumFare': minimumFare,
      'maximumFare': maximumFare,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateFareGuide({
    required String fareId,
    required String origin,
    required String destination,
    required double minimumFare,
    required double maximumFare,
  }) async {
    _validateFare(origin, destination, minimumFare, maximumFare);

    await _fareCollection.doc(fareId).update({
      'origin': origin.trim(),
      'destination': destination.trim(),
      'minimumFare': minimumFare,
      'maximumFare': maximumFare,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setFareGuideStatus({
    required String fareId,
    required bool isActive,
  }) async {
    await _fareCollection.doc(fareId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteFareGuide(String fareId) async {
    await _fareCollection.doc(fareId).delete();
  }

  void _validateFare(
    String origin,
    String destination,
    double minimumFare,
    double maximumFare,
  ) {
    if (origin.trim().isEmpty || destination.trim().isEmpty) {
      throw Exception('Please enter both origin and destination.');
    }

    if (origin.trim().toLowerCase() ==
        destination.trim().toLowerCase()) {
      throw Exception('Origin and destination must be different.');
    }

    if (minimumFare <= 0 || maximumFare <= 0) {
      throw Exception('Fare amounts must be greater than zero.');
    }

    if (maximumFare < minimumFare) {
      throw Exception(
        'Maximum fare cannot be lower than minimum fare.',
      );
    }
  }
}
