
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DriverEarningsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<List<Map<String, dynamic>>> getCompletedRides() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    // Query only this driver's rides, then filter and sort locally.
    // This avoids requiring a new composite Firestore index.
    return _firestore
        .collection('rides')
        .where('driverId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      final rides = snapshot.docs
          .where((doc) => doc.data()['status'] == 'completed')
          .map((doc) {
        return {
          ...doc.data(),
          'rideId': doc.id,
        };
      }).toList();

      rides.sort((a, b) {
        final aDate = a['completedAt'];
        final bDate = b['completedAt'];

        final aTime = aDate is Timestamp
            ? aDate.toDate()
            : DateTime.fromMillisecondsSinceEpoch(0);

        final bTime = bDate is Timestamp
            ? bDate.toDate()
            : DateTime.fromMillisecondsSinceEpoch(0);

        return bTime.compareTo(aTime);
      });

      return rides;
    });
  }

  Map<String, dynamic> calculateEarnings(
    List<Map<String, dynamic>> rides,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final startOfWeek = today.subtract(
      Duration(days: today.weekday - 1),
    );

    final startOfMonth = DateTime(now.year, now.month, 1);

    double daily = 0;
    double weekly = 0;
    double monthly = 0;
    double total = 0;

    for (final ride in rides) {
      final fare = ride['fareAmount'];
      final amount = fare is num ? fare.toDouble() : 0.0;

      final completedAt = ride['completedAt'];
      if (completedAt is! Timestamp) continue;

      final date = completedAt.toDate();

      total += amount;

      if (!date.isBefore(today)) {
        daily += amount;
      }

      if (!date.isBefore(startOfWeek)) {
        weekly += amount;
      }

      if (!date.isBefore(startOfMonth)) {
        monthly += amount;
      }
    }

    return {
      'dailyEarnings': daily,
      'weeklyEarnings': weekly,
      'monthlyEarnings': monthly,
      'totalEarnings': total,
      'completedTrips': rides.length,
    };
  }
}
