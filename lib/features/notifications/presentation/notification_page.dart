import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/notification_service.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final NotificationService _notificationService = NotificationService();

  bool _markingAllAsRead = false;

  Future<void> _markAllAsRead() async {
    setState(() => _markingAllAsRead = true);

    try {
      await _notificationService.markAllAsRead();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications marked as read.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update notifications: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _markingAllAsRead = false);
      }
    }
  }

  Future<void> _openNotification(
    String notificationId,
    Map<String, dynamic> data,
  ) async {
    try {
      if (data['isRead'] != true) {
        await _notificationService.markAsRead(notificationId);
      }

      if (!mounted) return;

      final message = data['message']?.toString() ?? '';

      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            data['title']?.toString() ?? 'Notification',
          ),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to open notification: $e'),
        ),
      );
    }
  }

  IconData _getNotificationIcon(String? type) {
    switch (type) {
      case 'new_ride_request':
        return Icons.local_taxi;
      case 'ride_accepted':
        return Icons.check_circle;
      case 'ride_declined':
        return Icons.cancel;
      case 'ride_completed':
        return Icons.flag_circle;
      case 'ride_cancelled':
        return Icons.warning_amber_rounded;
      default:
        return Icons.notifications;
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp is! Timestamp) {
      return 'Just now';
    }

    final date = timestamp.toDate();

    return '${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Removed the duplicate Notifications title.
        // Keep the back button and Mark all read action.
        title: const SizedBox.shrink(),
        actions: [
          TextButton(
            onPressed: _markingAllAsRead ? null : _markAllAsRead,
            child: _markingAllAsRead
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Mark all read'),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _notificationService.getNotifications(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load notifications.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final notifications = [...(snapshot.data?.docs ?? [])];

          notifications.sort((a, b) {
            final aTime = a.data()['createdAt'];
            final bTime = b.data()['createdAt'];

            if (aTime is! Timestamp) return 1;
            if (bTime is! Timestamp) return -1;

            return bTime.compareTo(aTime);
          });

          if (notifications.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No notifications yet.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              final data = notification.data();
              final isRead = data['isRead'] == true;
              final type = data['type']?.toString();

              return Card(
                elevation: isRead ? 0 : 2,
                color: isRead
                    ? Theme.of(context).cardColor
                    : Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.35),
                child: ListTile(
                  onTap: () => _openNotification(
                    notification.id,
                    data,
                  ),
                  leading: CircleAvatar(
                    child: Icon(
                      _getNotificationIcon(type),
                    ),
                  ),
                  title: Text(
                    data['title']?.toString() ?? 'Notification',
                    style: TextStyle(
                      fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        data['message']?.toString() ?? '',
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatDate(data['createdAt']),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  trailing: isRead
                      ? const Icon(
                          Icons.done_all,
                          color: Colors.grey,
                        )
                      : Icon(
                          Icons.circle,
                          size: 12,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
