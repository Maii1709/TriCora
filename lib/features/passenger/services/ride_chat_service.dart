import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Handles one-to-one messaging between a passenger and the driver
/// assigned to a ride. Chat is available only after the ride is accepted.
class RideChatService {
  RideChatService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to use ride messages.');
    }
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _rideRef(String rideId) {
    if (rideId.trim().isEmpty) {
      throw Exception('A valid ride is required.');
    }
    return _firestore.collection('rides').doc(rideId);
  }

  CollectionReference<Map<String, dynamic>> _messagesRef(String rideId) {
    return _rideRef(rideId).collection('messages');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessages(String rideId) {
    return _messagesRef(rideId)
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  Future<void> sendMessage({
    required String rideId,
    required String message,
  }) async {
    final senderId = _uid;
    final text = message.trim();

    if (text.isEmpty) throw Exception('Please enter a message.');
    if (text.length > 1000) {
      throw Exception('Messages cannot exceed 1,000 characters.');
    }

    final rideSnapshot = await _rideRef(rideId).get();
    if (!rideSnapshot.exists) throw Exception('Ride not found.');

    final ride = rideSnapshot.data()!;
    final passengerId = ride['passengerId']?.toString();
    final driverId = ride['driverId']?.toString();
    final status = ride['status']?.toString();

    final String senderRole;
    final String recipientId;
    final String recipientRole;
    final String recipientName;

    if (senderId == passengerId) {
      senderRole = 'passenger';
      recipientId = driverId ?? '';
      recipientRole = 'driver';
      recipientName = 'Your driver';
    } else if (senderId == driverId) {
      senderRole = 'driver';
      recipientId = passengerId ?? '';
      recipientRole = 'passenger';
      recipientName = 'A passenger';
    } else {
      throw Exception('You are not a participant in this ride.');
    }

    if (recipientId.isEmpty) {
      throw Exception('The other ride participant could not be found.');
    }

    if (status != 'accepted') {
      throw Exception('Messaging is available while the ride is active.');
    }

    // Save the message and its notification together. If either write fails,
    // Firestore rejects the batch so the two records do not get out of sync.
    final messageRef = _messagesRef(rideId).doc();
    final notificationRef = _firestore.collection('notifications').doc();
    final batch = _firestore.batch();

    batch.set(messageRef, {
      'senderId': senderId,
      'senderRole': senderRole,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.set(notificationRef, {
      'recipientId': recipientId,
      'recipientRole': recipientRole,
      'senderId': senderId,
      'title': 'New Message',
      'message': '$recipientName sent you a message.',
      'type': 'chat_message',
      'rideId': rideId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}
