import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class NotificationPage extends StatefulWidget {
  final VoidCallback? onOpenRideRequest;
  final Future<void> Function(Map<String, dynamic> data)? onOpenNotification;

  const NotificationPage({
    super.key,
    this.onOpenRideRequest,
    this.onOpenNotification,
  });

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final NotificationService _notificationService = NotificationService();

  bool _markingAllAsRead = false;

  static const Color brandRed = Color(0xFFBE0021);
  static const Color brandNavy = Color(0xFF17243A);
  static const Color pageBackground = Color(0xFFF5F6F9);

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

      if (widget.onOpenNotification != null) {
        final callback = widget.onOpenNotification!;
        Navigator.of(context).pop();
        await callback(data);
        return;
      }

      if (data['type']?.toString() == 'new_ride_request' &&
          widget.onOpenRideRequest != null) {
        final callback = widget.onOpenRideRequest!;
        Navigator.of(context).pop();
        callback();
        return;
      }

      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            data['title']?.toString() ?? 'Notification',
            style: const TextStyle(
              color: brandNavy,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(data['message']?.toString() ?? ''),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Close',
                style: TextStyle(color: brandRed),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to open notification: $e'),
        ),
      );
    }
  }

  IconData _getNotificationIcon(String? type) {
    switch (type) {
      case 'new_ride_request':
        return Icons.local_taxi_rounded;
      case 'ride_accepted':
        return Icons.check_circle_rounded;
      case 'ride_declined':
        return Icons.cancel_rounded;
      case 'ride_completed':
        return Icons.flag_circle_rounded;
      case 'ride_cancelled':
        return Icons.warning_amber_rounded;
      case 'chat_message':
        return Icons.chat_bubble_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp is! Timestamp) return 'Just now';

    final date = timestamp.toDate();

    return '${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: null,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 20,
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: brandNavy,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _markingAllAsRead ? null : _markAllAsRead,
            child: _markingAllAsRead
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: brandRed,
                    ),
                  )
                : const Text(
                    'Mark all read',
                    style: TextStyle(
                      color: brandRed,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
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
              child: CircularProgressIndicator(color: brandRed),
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
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              final data = notification.data();
              final isRead = data['isRead'] == true;
              final type = data['type']?.toString();

              return Material(
                color: isRead ? Colors.white : const Color(0xFFFFF0F2),
                borderRadius: BorderRadius.circular(17),
                child: InkWell(
                  borderRadius: BorderRadius.circular(17),
                  onTap: () => _openNotification(
                    notification.id,
                    data,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: isRead
                            ? const Color(0xFFE8EAF0)
                            : const Color(0xFFFFD4DC),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: brandNavy.withValues(alpha: 0.035),
                          blurRadius: 9,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 23,
                          backgroundColor: const Color(0xFFFFDDE4),
                          child: Icon(
                            _getNotificationIcon(type),
                            color: brandRed,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['title']?.toString() ?? 'Notification',
                                style: TextStyle(
                                  color: brandNavy,
                                  fontSize: 13,
                                  fontWeight: isRead
                                      ? FontWeight.w600
                                      : FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                data['message']?.toString() ?? '',
                                style: const TextStyle(
                                  color: Color(0xFF737B89),
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                _formatDate(data['createdAt']),
                                style: const TextStyle(
                                  color: Color(0xFF9299A5),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          isRead
                              ? Icons.done_all_rounded
                              : Icons.circle,
                          size: isRead ? 17 : 11,
                          color: isRead ? Colors.grey : brandRed,
                        ),
                      ],
                    ),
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
