import 'package:flutter/material.dart';

import '../models/choir_assignment.dart';
import '../models/user.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../utils/app_theme.dart';
import '../utils/datetime_utils.dart';
import '../widgets/app_logo_app_bar.dart';

class ChoirAssignmentsScreen extends StatefulWidget {
  const ChoirAssignmentsScreen({super.key});

  @override
  State<ChoirAssignmentsScreen> createState() => _ChoirAssignmentsScreenState();
}

class _ChoirAssignmentsScreenState extends State<ChoirAssignmentsScreen> {
  late Future<List<ChoirAssignment>> _assignmentsFuture;
  late Future<List<AppNotification>> _notificationsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final user = AppSession.instance.currentUser!;
    _assignmentsFuture = DatabaseService.instance.getChoirAssignmentsForUser(
      user,
    );
    _notificationsFuture = user.roleEnum == UserRole.choir
        ? DatabaseService.instance
              .markChoirAssignmentNotificationsRead(user.userId!)
              .then(
                (_) => DatabaseService.instance.getNotificationsForUser(
                  user.userId!,
                ),
              )
        : DatabaseService.instance.getNotificationsForUser(user.userId!);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _assignmentsFuture;
    await _notificationsFuture;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AppSession.instance.currentUser!;
    return Scaffold(
      appBar: buildLogoAppBar(title: 'Sunday Singers'),
      floatingActionButton: currentUser.roleEnum == UserRole.admin
          ? FloatingActionButton(
              onPressed: () async {
                await Navigator.of(context).pushNamed('/create_choir_assignment');
                if (!context.mounted) {
                  return;
                }
                _refresh();
              },
              child: const Icon(Icons.add),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (currentUser.roleEnum == UserRole.choir)
              FutureBuilder<List<AppNotification>>(
                future: _notificationsFuture,
                builder: (context, snapshot) {
                  final notifications = (snapshot.data ?? const [])
                      .where((item) => !item.isRead)
                      .toList();
                  if (notifications.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    children: [
                      for (final notification in notifications)
                        _NotificationCard(
                          notification: notification,
                          onTap: () async {
                            await DatabaseService.instance.markNotificationRead(
                              notification.notificationId!,
                            );
                            if (!context.mounted) {
                              return;
                            }
                            await Navigator.of(context).pushNamed(
                              '/choir_assignment_detail',
                              arguments: notification.targetId,
                            );
                            _refresh();
                          },
                        ),
                      const SizedBox(height: 8),
                    ],
                  );
                },
              ),
            FutureBuilder<List<ChoirAssignment>>(
              future: _assignmentsFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 120),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final assignments = snapshot.data!;
                if (assignments.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 120),
                    child: Center(
                      child: Text(
                        currentUser.roleEnum == UserRole.admin
                            ? 'No Sunday choir assignments yet.'
                            : 'No choir assignments for your account.',
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final assignment in assignments)
                      _AssignmentCard(
                        assignment: assignment,
                        isAdmin: currentUser.roleEnum == UserRole.admin,
                        onOpen: () => Navigator.of(context).pushNamed(
                          '/choir_assignment_detail',
                          arguments: assignment.assignmentId,
                        ),
                        onDelete: currentUser.roleEnum == UserRole.admin
                            ? () async {
                                await DatabaseService.instance
                                    .deleteChoirAssignment(
                                      assignmentId: assignment.assignmentId!,
                                      actingUserId: currentUser.userId!,
                                    );
                                if (!context.mounted) {
                                  return;
                                }
                                _refresh();
                              }
                            : null,
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.notifications_active_outlined,
            color: AppColors.warning,
          ),
        ),
        title: Text(
          notification.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(notification.message),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  final ChoirAssignment assignment;
  final bool isAdmin;
  final VoidCallback onOpen;
  final VoidCallback? onDelete;

  const _AssignmentCard({
    required this.assignment,
    required this.isAdmin,
    required this.onOpen,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.music_note, color: AppColors.primary),
        ),
        title: Text(
          DateTimeUtils.formatDate(assignment.serviceDate),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          DateTimeUtils.formatTime(assignment.serviceTime),
        ),
        trailing: isAdmin
            ? IconButton(
                tooltip: 'Delete',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              )
            : const Icon(Icons.chevron_right),
        onTap: onOpen,
      ),
    );
  }
}
