import 'package:flutter/material.dart';

import '../models/announcement.dart';
import '../models/user.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../utils/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_logo_app_bar.dart';

class AnnouncementsManagementScreen extends StatefulWidget {
  const AnnouncementsManagementScreen({super.key});

  @override
  State<AnnouncementsManagementScreen> createState() =>
      _AnnouncementsManagementScreenState();
}

class _AnnouncementsManagementScreenState
    extends State<AnnouncementsManagementScreen> {
  late Future<List<Announcement>> _announcementsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final currentUser = AppSession.instance.currentUser!;
    _announcementsFuture = DatabaseService.instance.getAnnouncementsForUser(
      currentUser,
    );
  }

  Future<void> _refresh() async {
    setState(_load);
    await _announcementsFuture;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AppSession.instance.currentUser!;
    const navIndex = 3;
    return Scaffold(
      appBar: buildLogoAppBar(title: 'Announcements'),
      bottomNavigationBar: AppBottomNav(
        user: currentUser,
        currentIndex: navIndex,
      ),
      floatingActionButton: currentUser.roleEnum == UserRole.admin
          ? FloatingActionButton(
              onPressed: () async {
                await Navigator.of(context).pushNamed('/create_announcement');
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
        child: FutureBuilder<List<Announcement>>(
          future: _announcementsFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final announcements = snapshot.data!;
            if (announcements.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('No announcements available.')),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: announcements.length,
              itemBuilder: (context, index) {
                final announcement = announcements[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    title: Text(
                      announcement.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _InfoBadge(
                                icon: Icons.groups_outlined,
                                label: announcement.targetGroup,
                                color: AppColors.tertiary,
                              ),
                              _InfoBadge(
                                icon: Icons.calendar_month,
                                label: announcement.createdDate
                                    .toIso8601String()
                                    .split('T')
                                    .first,
                                color: AppColors.primary,
                              ),
                              _InfoBadge(
                                icon: announcement.status == 'Published'
                                    ? Icons.priority_high
                                    : Icons.edit_note,
                                label: announcement.status == 'Published'
                                    ? 'Notice'
                                    : 'Draft',
                                color: announcement.status == 'Published'
                                    ? AppColors.warning
                                    : AppColors.onSurfaceVariant,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            announcement.message,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    trailing: currentUser.roleEnum == UserRole.admin
                        ? Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                onPressed: () async {
                                  await Navigator.of(context).pushNamed(
                                    '/edit_announcement',
                                    arguments: announcement,
                                  );
                                  if (!context.mounted) {
                                    return;
                                  }
                                  _refresh();
                                },
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                onPressed: () async {
                                  await DatabaseService.instance
                                      .deleteAnnouncement(
                                        announcementId:
                                            announcement.announcementId!,
                                        actingUserId: currentUser.userId!,
                                      );
                                  if (!context.mounted) {
                                    return;
                                  }
                                  _refresh();
                                },
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          )
                        : null,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
