
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState
    extends State<NotificationsScreen> {

  final CollectionReference<Map<String, dynamic>> notifications =
      FirebaseFirestore.instance.collection('notifications');

  final Color background = const Color(0xFF080808);
  final Color cardColor = const Color(0xFF181818);

  // SHOW MESSAGE
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // MARK AS READ
  Future<void> markAsRead(String id) async {
    try {
      await notifications.doc(id).update({
        'isRead': true,
      });
    } catch (e) {
      showMessage('Unable to update notification: $e');
    }
  }

  // MARK AS UNREAD
  Future<void> markAsUnread(String id) async {
    try {
      await notifications.doc(id).update({
        'isRead': false,
      });
    } catch (e) {
      showMessage('Unable to update notification: $e');
    }
  }

  // DELETE NOTIFICATION
  Future<void> deleteNotification(String id) async {
    try {
      await notifications.doc(id).delete();
      showMessage('Notification deleted successfully');
    } catch (e) {
      showMessage('Delete failed: $e');
    }
  }

  // DELETE CONFIRMATION
  Future<void> confirmDelete(String id) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Delete Notification?',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Are you sure you want to delete this notification?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        );
      },
    );

    if (result == true && mounted) {
      await deleteNotification(id);
    }
  }

  // OPEN NOTIFICATION DETAILS
  Future<void> openNotification(
    String id,
    Map<String, dynamic> data,
  ) async {
    final title = (data['title'] ?? 'Notification').toString();

    final message =
        (data['message'] ?? data['body'] ?? 'No details available')
            .toString();

    final isRead = data['isRead'] == true;

    if (!isRead) {
      await markAsRead(id);
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.notifications_active,
                color: Colors.redAccent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  // NOTIFICATION CARD
  Widget notificationCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final title =
        (data['title'] ?? 'Notification').toString();

    final message =
        (data['message'] ?? data['body'] ?? '').toString();

    final isRead = data['isRead'] == true;

    final timestamp = data['createdAt'];

    String dateText = 'Date unavailable';

    if (timestamp is Timestamp) {
      final date = timestamp.toDate();

      dateText =
          '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    return Card(
      color: cardColor,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isRead ? Colors.white12 : Colors.redAccent,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => openNotification(doc.id, data),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // ICON
              CircleAvatar(
                backgroundColor: isRead
                    ? Colors.blue.withValues(alpha: 0.15)
                    : Colors.red.withValues(alpha: 0.15),
                child: Icon(
                  Icons.notifications,
                  color: isRead
                      ? Colors.blueAccent
                      : Colors.redAccent,
                ),
              ),

              const SizedBox(width: 12),

              // DETAILS
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: isRead
                                  ? FontWeight.normal
                                  : FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (!isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.redAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 5),

                    Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 7),

                    Text(
                      dateText,
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              // ACTIONS
              PopupMenuButton<String>(
                color: cardColor,
                icon: const Icon(
                  Icons.more_vert,
                  color: Colors.white70,
                ),
                onSelected: (value) {
                  if (value == 'delete') {
                    confirmDelete(doc.id);
                  } else if (value == 'read') {
                    markAsRead(doc.id);
                  } else if (value == 'unread') {
                    markAsUnread(doc.id);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: isRead ? 'unread' : 'read',
                    child: Text(
                      isRead ? 'Mark as Unread' : 'Mark as Read',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Delete',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: background,
        foregroundColor: Colors.white,
      ),

      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: notifications.snapshots(),

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Firebase Error:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Colors.redAccent,
              ),
            );
          }

          final docs = snapshot.data?.docs.toList() ?? [];

          // SORT NEWEST FIRST
          docs.sort((a, b) {
            final aTime = a.data()['createdAt'];
            final bTime = b.data()['createdAt'];

            final aDate = aTime is Timestamp
                ? aTime.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);

            final bDate = bTime is Timestamp
                ? bTime.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);

            return bDate.compareTo(aDate);
          });

          final unreadCount = docs.where((doc) {
            return doc.data()['isRead'] != true;
          }).length;

          return Column(
            children: [
              // SUMMARY
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF241010),
                      Color(0xFF151B2B),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceAround,
                  children: [
                    summaryItem(
                      'Total',
                      docs.length.toString(),
                      Icons.notifications,
                    ),
                    summaryItem(
                      'Unread',
                      unreadCount.toString(),
                      Icons.mark_email_unread,
                    ),
                    summaryItem(
                      'Read',
                      (docs.length - unreadCount).toString(),
                      Icons.mark_email_read,
                    ),
                  ],
                ),
              ),

              // HEADING
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'All Notifications',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '$unreadCount Unread',
                      style: const TextStyle(
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // NOTIFICATION LIST
              Expanded(
                child: docs.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.notifications_off,
                              color: Colors.white38,
                              size: 65,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No Notifications Yet',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          return notificationCard(docs[index]);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // SUMMARY ITEM
  Widget summaryItem(
    String title,
    String count,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 25),
        const SizedBox(height: 8),
        Text(
          count,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
