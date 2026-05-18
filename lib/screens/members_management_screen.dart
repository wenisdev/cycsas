import 'package:flutter/material.dart';

import '../models/user.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../utils/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_logo_app_bar.dart';

class MembersManagementScreen extends StatefulWidget {
  const MembersManagementScreen({super.key});

  @override
  State<MembersManagementScreen> createState() =>
      _MembersManagementScreenState();
}

class _MembersManagementScreenState extends State<MembersManagementScreen> {
  late Future<List<User>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  void _loadUsers() {
    _usersFuture = DatabaseService.instance.getUsers();
  }

  Future<void> _refresh() async {
    setState(_loadUsers);
    await _usersFuture;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AppSession.instance.currentUser!;
    final title = currentUser.roleEnum == UserRole.admin
        ? 'Users Management'
        : '${currentUser.role} Members';

    return Scaffold(
      appBar: buildLogoAppBar(title: title),
      bottomNavigationBar: AppBottomNav(user: currentUser, currentIndex: 1),
      floatingActionButton: currentUser.roleEnum == UserRole.admin
          ? FloatingActionButton(
              onPressed: () async {
                await Navigator.of(context).pushNamed('/add_member');
                if (!context.mounted) {
                  return;
                }
                _refresh();
              },
              child: const Icon(Icons.person_add_alt_1),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<User>>(
          future: _usersFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            var users = snapshot.data!;
            if (currentUser.roleEnum != UserRole.admin) {
              users = users
                  .where((u) => u.roleEnum == currentUser.roleEnum)
                  .toList();
            }

            if (users.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('No members found.')),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: users.length,
              itemBuilder: (context, index) {
                final user = users[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(
                        alpha: 0.10,
                      ),
                      foregroundColor: AppColors.primary,
                      child: Text(
                        user.displayName.isNotEmpty
                            ? user.displayName[0].toUpperCase()
                            : user.username[0].toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    title: Text(
                      user.displayName,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _MemberChip(
                            icon: Icons.alternate_email,
                            label: user.username,
                          ),
                          _MemberChip(
                            icon: Icons.badge_outlined,
                            label: user.role,
                          ),
                          _MemberChip(
                            icon: user.isActive
                                ? Icons.check_circle_outline
                                : Icons.pause_circle_outline,
                            label: user.status,
                          ),
                        ],
                      ),
                    ),
                    trailing: currentUser.roleEnum == UserRole.admin
                        ? Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                tooltip: 'Edit user',
                                onPressed: () async {
                                  await Navigator.of(
                                    context,
                                  ).pushNamed('/edit_member', arguments: user);
                                  if (!context.mounted) {
                                    return;
                                  }
                                  _refresh();
                                },
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: user.isActive
                                    ? 'Archive user'
                                    : 'Reactivate user',
                                onPressed: user.userId == currentUser.userId
                                    ? null
                                    : () async {
                                        await DatabaseService.instance
                                            .setUserStatus(
                                              userId: user.userId!,
                                              status: user.isActive
                                                  ? 'Inactive'
                                                  : 'Active',
                                              actingUserId:
                                                  currentUser.userId!,
                                            );
                                        if (!context.mounted) {
                                          return;
                                        }
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '${user.username} is now ${user.isActive ? 'Inactive' : 'Active'}.',
                                            ),
                                          ),
                                        );
                                        _refresh();
                                      },
                                icon: Icon(
                                  user.isActive
                                      ? Icons.archive_outlined
                                      : Icons.unarchive_outlined,
                                ),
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

class _MemberChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MemberChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
