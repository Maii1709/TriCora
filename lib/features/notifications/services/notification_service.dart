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

  // GET THE CURRENT USER'S NOTIFICATIONS.
  // No orderBy: avoids requiring a composite index.
  Stream<QuerySnapshot<Map<String, dynamic>>> getNotifications() {
    return _firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: _uid)
        .snapshots();
  }

  // GET UNREAD COUNT WITHOUT A COMPOSITE INDEX.
  Stream<int> getUnreadCount() {
    return _firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: _uid)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.where((doc) => doc.data()['isRead'] != true).length,
        );
  }

  // MARK ONE NOTIFICATION AS READ.
  Future<void> markAsRead(String notificationId) async {
    final notificationRef =
        _firestore.collection('notifications').doc(notificationId);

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

  // MARK ALL UNREAD NOTIFICATIONS AS READ.
  Future<void> markAllAsRead() async {
    final userNotifications = await _firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: _uid)
        .get();

    final unreadNotifications = userNotifications.docs
        .where((doc) => doc.data()['isRead'] != true)
        .toList();

    if (unreadNotifications.isEmpty) {
      return;
    }

    const batchLimit = 450;

    for (var i = 0; i < unreadNotifications.length; i += batchLimit) {
      final batch = _firestore.batch();

      final end = (i + batchLimit < unreadNotifications.length)
          ? i + batchLimit
          : unreadNotifications.length;

      for (var j = i; j < end; j++) {
        batch.update(
          unreadNotifications[j].reference,
          {'isRead': true},
        );
      }

      await batch.commit();
    }
  }
}
