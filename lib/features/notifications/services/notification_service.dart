
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    return user.uid;
  }

  // GET THE CURRENT USER'S NOTIFICATIONS
  Stream<QuerySnapshot<Map<String, dynamic>>> getNotifications() {
    return _firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // GET THE NUMBER OF UNREAD NOTIFICATIONS
  Stream<int> getUnreadCount() {
    return _firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: _uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // MARK ONE NOTIFICATION AS READ
  Future<void> markAsRead(String notificationId) async {
    final notificationRef = _firestore
        .collection('notifications')
        .doc(notificationId);

    final notification = await notificationRef.get();

    if (!notification.exists) {
      throw Exception('Notification not found.');
    }

    if (notification.data()?['recipientId'] != _uid) {
      throw Exception('You cannot update this notification.');
    }

    if (notification.data()?['isRead'] == true) {
      return;
    }

    await notificationRef.update({
      'isRead': true,
    });
  }

  // MARK ALL NOTIFICATIONS AS READ
  Future<void> markAllAsRead() async {
    final unreadNotifications = await _firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: _uid)
        .where('isRead', isEqualTo: false)
        .get();

    if (unreadNotifications.docs.isEmpty) {
      return;
    }

    // Firestore allows a maximum of 500 writes per batch.
    const batchLimit = 450;

    for (var i = 0;
        i < unreadNotifications.docs.length;
        i += batchLimit) {
      final batch = _firestore.batch();

      final end = (i + batchLimit < unreadNotifications.docs.length)
          ? i + batchLimit
          : unreadNotifications.docs.length;

      for (var j = i; j < end; j++) {
        batch.update(
          unreadNotifications.docs[j].reference,
          {'isRead': true},
        );
      }

      await batch.commit();
    }
  }
}
