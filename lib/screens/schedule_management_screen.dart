import 'package:flutter/material.dart';

import '../models/schedule.dart';
import '../models/user.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../utils/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_logo_app_bar.dart';

class ScheduleManagementScreen extends StatefulWidget {
  const ScheduleManagementScreen({super.key});

  @override
  State<ScheduleManagementScreen> createState() =>
      _ScheduleManagementScreenState();
}

class _ScheduleManagementScreenState extends State<ScheduleManagementScreen> {
  late Future<List<Schedule>> _schedulesFuture;
  Map<int, User> _usersById = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final currentUser = AppSession.instance.currentUser!;
    _schedulesFuture = DatabaseService.instance.getSchedulesForUser(
      currentUser,
    );
    DatabaseService.instance.getUsers().then((users) {
      if (!mounted) {
        return;
      }
      setState(() {
        _usersById = {for (final user in users) user.userId!: user};
      });
    });
  }

  Future<void> _refresh() async {
    setState(_load);
    await _schedulesFuture;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AppSession.instance.currentUser!;
    const navIndex = 2;
    return Scaffold(
      appBar: buildLogoAppBar(title: 'Schedules'),
      bottomNavigationBar: AppBottomNav(
        user: currentUser,
        currentIndex: navIndex,
      ),
      floatingActionButton: currentUser.roleEnum == UserRole.admin
          ? FloatingActionButton(
              onPressed: () async {
                await Navigator.of(context).pushNamed('/create_schedule');
                _refresh();
              },
              child: const Icon(Icons.add),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Schedule>>(
          future: _schedulesFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final schedules = snapshot.data!;
            if (schedules.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('No schedules found.')),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: schedules.length,
              itemBuilder: (context, index) {
                final schedule = schedules[index];
                final assignedUser = _usersById[schedule.assignedUser];
                final isCompleted = _isCompleted(schedule.eventDate);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                        title: Text(
                          schedule.eventType,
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
                                    icon: Icons.calendar_month,
                                    label: _formatDate(schedule.eventDate),
                                    color: AppColors.primary,
                                  ),
                                  _InfoBadge(
                                    icon: Icons.groups_outlined,
                                    label: schedule.targetGroup.isEmpty
                                        ? assignedUser?.role ?? 'Youth'
                                        : schedule.targetGroup,
                                    color: AppColors.tertiary,
                                  ),
                                  _InfoBadge(
                                    icon: isCompleted
                                        ? Icons.task_alt
                                        : schedule.status == 'Published'
                                        ? Icons.check_circle_outline
                                        : Icons.edit_note,
                                    label: isCompleted
                                        ? 'Completed'
                                        : schedule.status,
                                    color: isCompleted
                                        ? AppColors.onSurfaceVariant
                                        : schedule.status == 'Published'
                                        ? AppColors.success
                                        : AppColors.warning,
                                  ),
                                ],
                              ),
                              if (schedule.description.trim().isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  schedule.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        isThreeLine: true,
                        trailing: currentUser.roleEnum == UserRole.admin
                            ? Wrap(
                                spacing: 4,
                                children: [
                                  IconButton(
                                    tooltip: 'Edit',
                                    onPressed: () async {
                                      await Navigator.of(context).pushNamed(
                                        '/edit_schedule',
                                        arguments: schedule,
                                      );
                                      _refresh();
                                    },
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete',
                                    onPressed: () async {
                                      await DatabaseService.instance
                                          .deleteSchedule(
                                            scheduleId: schedule.scheduleId!,
                                            actingUserId: currentUser.userId!,
                                          );
                                      if (!mounted) {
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
                      _ParticipantsPanel(
                        schedule: schedule,
                        currentUser: currentUser,
                        isCompleted: isCompleted,
                        onChanged: _refresh,
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final month = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ][date.month - 1];
    return '$month ${date.day}, ${date.year}';
  }

  bool _isCompleted(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final scheduleDay = DateTime(date.year, date.month, date.day);
    return scheduleDay.isBefore(today);
  }
}

class _ParticipantsPanel extends StatefulWidget {
  final Schedule schedule;
  final User currentUser;
  final bool isCompleted;
  final Future<void> Function() onChanged;

  const _ParticipantsPanel({
    required this.schedule,
    required this.currentUser,
    required this.isCompleted,
    required this.onChanged,
  });

  @override
  State<_ParticipantsPanel> createState() => _ParticipantsPanelState();
}

class _ParticipantsPanelState extends State<_ParticipantsPanel> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<User>>(
      future: DatabaseService.instance.getScheduleParticipants(
        widget.schedule.scheduleId!,
      ),
      builder: (context, snapshot) {
        final participants = snapshot.data ?? const <User>[];
        final isGoing = participants.any(
          (user) => user.userId == widget.currentUser.userId,
        );
        final isFull =
            widget.schedule.participantLimit != null &&
            participants.length >= widget.schedule.participantLimit!;
        final remainingSlots = widget.schedule.participantLimit == null
            ? null
            : (widget.schedule.participantLimit! - participants.length).clamp(
                0,
                widget.schedule.participantLimit!,
              );
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(height: 20),
              Text(
                _participantsText(participants),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoBadge(
                    icon: Icons.person_add_alt_1_outlined,
                    label: widget.schedule.participantLimit != null
                        ? '${participants.length}/${widget.schedule.participantLimit} joined'
                        : 'No limit',
                    color: AppColors.secondary,
                  ),
                  if (remainingSlots != null)
                    _InfoBadge(
                      icon: widget.isCompleted
                          ? Icons.task_alt
                          : remainingSlots == 0
                          ? Icons.block
                          : Icons.event_available_outlined,
                      label: widget.isCompleted
                          ? 'Done'
                          : remainingSlots == 0
                          ? 'Full'
                          : '$remainingSlots slots left',
                      color: widget.isCompleted
                          ? AppColors.onSurfaceVariant
                          : remainingSlots == 0
                          ? AppColors.error
                          : AppColors.success,
                    ),
                  if (widget.isCompleted && remainingSlots == null)
                    const _InfoBadge(
                      icon: Icons.task_alt,
                      label: 'Done',
                      color: AppColors.onSurfaceVariant,
                    ),
                ],
              ),
              if (widget.currentUser.roleEnum != UserRole.admin) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: Icon(
                      widget.isCompleted
                          ? Icons.task_alt
                          : isGoing
                          ? Icons.check_circle
                          : Icons.person_add_alt_1_outlined,
                    ),
                    label: Text(
                      widget.isCompleted
                          ? 'Schedule Completed'
                          : isGoing
                          ? 'Going'
                          : isFull
                          ? 'Full'
                          : "I'm Going",
                    ),
                    onPressed:
                        snapshot.hasData &&
                            !widget.isCompleted &&
                            (!isFull || isGoing)
                        ? () async {
                            final messenger = ScaffoldMessenger.of(context);
                            if (isGoing) {
                              await DatabaseService.instance.leaveSchedule(
                                scheduleId: widget.schedule.scheduleId!,
                                userId: widget.currentUser.userId!,
                              );
                            } else {
                              final joined = await DatabaseService.instance
                                  .joinSchedule(
                                    scheduleId: widget.schedule.scheduleId!,
                                    userId: widget.currentUser.userId!,
                                  );
                              if (!joined && mounted) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'This schedule is full. No more participants can join.',
                                    ),
                                  ),
                                );
                              }
                            }
                            await widget.onChanged();
                          }
                        : null,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _participantsText(List<User> participants) {
    if (participants.isEmpty) {
      return 'Going: No one yet';
    }
    final names = participants.map((user) => user.username).join(', ');
    return 'Going (${participants.length}): $names';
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
