import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/core/widgets/tripmate_scaffold.dart';
import 'package:tripmate/services/firestore_service.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final firestoreService = FirestoreService();

    return TripMateScaffold(
      title: 'Notifications',
      body: user == null
          ? const TripMateEmptyState(
              icon: Icons.notifications_off_outlined,
              title: 'Sign in to view notifications',
              message: 'Your in-app notifications will appear here once you sign in.',
            )
          : StreamBuilder<List<Map<String, dynamic>>>(
              stream: firestoreService.getNotifications(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return TripMateErrorState(
                    message: 'Unable to load notifications. Please try again.',
                    onRetry: () {},
                  );
                }

                final notifications = snapshot.data ?? [];

                if (notifications.isEmpty) {
                  return const TripMateEmptyState(
                    icon: Icons.notifications_none_rounded,
                    title: 'You are all caught up',
                    message:
                        'TripMate will display vendor application updates, trip reminders, '
                        'and important announcements here.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: notifications.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = notifications[index];
                    final id = item['id'] as String? ?? '';
                    final title = item['title'] as String? ?? 'Notification';
                    final message = item['message'] as String? ?? '';
                    final isRead = item['isRead'] as bool? ?? false;
                    final type = item['type'] as String? ?? 'general';

                    IconData icon = Icons.notifications_outlined;
                    Color iconColor = AppColors.primary;

                    if (type == 'vendor_approved') {
                      icon = Icons.verified_user_outlined;
                      iconColor = Colors.green;
                    } else if (type == 'vendor_rejected') {
                      icon = Icons.cancel_outlined;
                      iconColor = Colors.red;
                    } else if (type == 'trip_reminder') {
                      icon = Icons.alarm_outlined;
                      iconColor = AppColors.accent;
                    }

                    return Dismissible(
                      key: Key(id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                      ),
                      onDismissed: (_) {
                        firestoreService.deleteNotification(
                          userId: user.uid,
                          notificationId: id,
                        );
                      },
                      child: Card(
                        elevation: 0,
                        color: isRead
                            ? AppColors.surface
                            : AppColors.primaryLight.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isRead
                                ? AppColors.divider
                                : AppColors.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: iconColor.withValues(alpha: 0.15),
                            child: Icon(icon, color: iconColor),
                          ),
                          title: Text(
                            title,
                            style: TextStyle(
                              fontWeight: isRead
                                  ? FontWeight.normal
                                  : FontWeight.bold,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(message),
                            ],
                          ),
                          onTap: () {
                            if (!isRead) {
                              firestoreService.markNotificationAsRead(
                                userId: user.uid,
                                notificationId: id,
                              );
                            }
                          },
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
