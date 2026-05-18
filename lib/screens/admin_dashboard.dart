import 'package:flutter/material.dart';

import '../models/user.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../utils/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_logo_app_bar.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<DashboardCounts> _countsFuture;

  @override
  void initState() {
    super.initState();
    final user = AppSession.instance.currentUser;
    if (user != null) {
      _countsFuture = DatabaseService.instance.getDashboardCounts(user);
    }
  }

  Future<void> _refresh() async {
    final user = AppSession.instance.currentUser;
    if (user == null) {
      return;
    }
    setState(() {
      _countsFuture = DatabaseService.instance.getDashboardCounts(user);
    });
    await _countsFuture;
  }

  @override
  Widget build(BuildContext context) {
    final user = AppSession.instance.currentUser;
    if (user == null) {
      return const LoginScreen();
    }

    return Scaffold(
      appBar: buildLogoAppBar(
        title: 'Dashboard',
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      bottomNavigationBar: AppBottomNav(user: user, currentIndex: 0),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _ProfileHero(user: user),
            const SizedBox(height: 20),
            const _SectionHeader(
              title: 'Overview',
              subtitle: 'Open each area from its summary card.',
            ),
            const SizedBox(height: 12),
            FutureBuilder<DashboardCounts>(
              future: _countsFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                final counts = snapshot.data!;
                final cards = <_StatCardData>[
                  _StatCardData(
                    title: user.roleEnum == UserRole.admin
                        ? 'Users'
                        : 'Members',
                    subtitle: user.roleEnum == UserRole.admin
                        ? 'Active accounts'
                        : 'People in your group',
                    value: counts.users.toString(),
                    icon: Icons.people_alt_outlined,
                    onTap: () =>
                        Navigator.of(context).pushNamed('/members_management'),
                  ),
                  _StatCardData(
                    title: 'Schedules',
                    subtitle: 'Upcoming events',
                    value: counts.schedules.toString(),
                    icon: Icons.event_note_outlined,
                    onTap: () =>
                        Navigator.of(context).pushNamed('/schedule_management'),
                  ),
                  if (user.roleEnum != UserRole.youth)
                    _StatCardData(
                      title: 'Singers',
                      subtitle: user.roleEnum == UserRole.admin
                          ? 'Choir assignments'
                          : 'Your service tasks',
                      value: counts.choirAssignments.toString(),
                      icon: Icons.library_music_outlined,
                      onTap: () =>
                          Navigator.of(context).pushNamed('/choir_assignments'),
                    ),
                  if (user.roleEnum == UserRole.choir)
                    _StatCardData(
                      title: 'Alerts',
                      subtitle: 'Unread tasks',
                      value: counts.unreadNotifications.toString(),
                      icon: Icons.notifications_active_outlined,
                      onTap: () =>
                          Navigator.of(context).pushNamed('/choir_assignments'),
                    ),
                  _StatCardData(
                    title: 'Posts',
                    subtitle: 'Published posts',
                    value: counts.announcements.toString(),
                    icon: Icons.campaign_outlined,
                    onTap: () => Navigator.of(
                      context,
                    ).pushNamed('/announcements_management'),
                  ),
                  if (user.roleEnum == UserRole.admin)
                    _StatCardData(
                      title: 'Logs',
                      subtitle: 'Activity history',
                      value: counts.logs.toString(),
                      icon: Icons.history_edu_outlined,
                      onTap: () => Navigator.of(context).pushNamed('/reports'),
                    ),
                ];

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final columnCount = width >= 500 ? 4 : 3;

                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: cards.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columnCount,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.92,
                      ),
                      itemBuilder: (context, index) {
                        final card = cards[index];
                        return _StatCard(
                          title: card.title,
                          subtitle: card.subtitle,
                          value: card.value,
                          icon: card.icon,
                          onTap: card.onTap,
                        );
                      },
                    );
                  },
                );
              },
            ),
            if (user.roleEnum == UserRole.admin ||
                user.roleEnum == UserRole.choir) ...[
              const SizedBox(height: 24),
              _SectionHeader(
                title: user.roleEnum == UserRole.admin
                    ? 'Create'
                    : 'Priority',
                subtitle: user.roleEnum == UserRole.admin
                    ? 'Add new records from one place.'
                    : 'Open your Sunday service tasks.',
              ),
              const SizedBox(height: 12),
            ],
            if (user.roleEnum == UserRole.admin) ...[
              _ActionTile(
                icon: Icons.add_alarm,
                title: 'New schedule',
                subtitle: 'Assign upcoming events to a local user.',
                onTap: () =>
                    Navigator.of(context).pushNamed('/create_schedule'),
              ),
              _ActionTile(
                icon: Icons.library_music_outlined,
                title: 'New Sunday singer assignment',
                subtitle:
                    'Set choir members, parts, songs, lyrics, and Gospel text.',
                onTap: () =>
                    Navigator.of(context).pushNamed('/create_choir_assignment'),
              ),
              _ActionTile(
                icon: Icons.queue_music_outlined,
                title: 'Song bank',
                subtitle: 'Save reusable choir songs and lyrics.',
                onTap: () => Navigator.of(context).pushNamed('/song_bank'),
              ),
              _ActionTile(
                icon: Icons.add_comment_outlined,
                title: 'New announcement',
                subtitle: 'Save a new announcement into the local database.',
                onTap: () =>
                    Navigator.of(context).pushNamed('/create_announcement'),
              ),
            ] else if (user.roleEnum == UserRole.choir) ...[
              _ActionTile(
                icon: Icons.library_music_outlined,
                title: 'Sunday singer assignments',
                subtitle:
                    'Open your assigned songs, lyrics, Gospel, and notes.',
                onTap: () =>
                    Navigator.of(context).pushNamed('/choir_assignments'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ProfileHero extends StatelessWidget {
  final User user;

  const _ProfileHero({required this.user});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white.withValues(alpha: 0.18),
            child: Text(
              user.displayName.isNotEmpty
                  ? user.displayName[0].toUpperCase()
                  : user.username[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, ${user.displayName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${user.role} account',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCardData {
  final String title;
  final String subtitle;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  const _StatCardData({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.icon,
    required this.onTap,
  });
}

class _StatCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  bool _isPressed = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${widget.title}, ${widget.value}, ${widget.subtitle}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedScale(
          scale: _isPressed
              ? 0.98
              : _isHovered
              ? 1.015
              : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white,
                    AppColors.surfaceVariant.withValues(alpha: 0.45),
                  ],
                ),
                border: Border.all(
                  color: AppColors.outline,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.045),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: widget.onTap,
                  onTapDown: (_) => setState(() => _isPressed = true),
                  onTapCancel: () => setState(() => _isPressed = false),
                  onTapUp: (_) => setState(() => _isPressed = false),
                  borderRadius: BorderRadius.circular(18),
                  splashColor: AppColors.onSurface.withValues(alpha: 0.06),
                  highlightColor: AppColors.onSurface.withValues(alpha: 0.03),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Center(
                                child: Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(
                                    widget.icon,
                                    color: AppColors.onSurface,
                                    size: 25,
                                  ),
                                ),
                              ),
                              if (widget.value != '0')
                                Positioned(
                                  right: -2,
                                  top: -4,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 24,
                                      minHeight: 22,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.onSurface,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      widget.value,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        height: 1.1,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          Text(
                            widget.title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.onSurface,
                              fontSize: 13,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                  ),
                ),
              ),
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
