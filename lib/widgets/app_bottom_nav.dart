import 'package:flutter/material.dart';

import '../models/user.dart';

class AppBottomNav extends StatelessWidget {
  final User user;
  final int currentIndex;

  const AppBottomNav({
    super.key,
    required this.user,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    const routes = [
      '/admin_dashboard',
      '/members_management',
      '/schedule_management',
      '/announcements_management',
      '/profile',
    ];
    final items = user.roleEnum == UserRole.admin
        ? const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_outline),
              label: 'Users',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.event_note_outlined),
              label: 'Schedules',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.campaign_outlined),
              label: 'Announcements',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ]
        : const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.groups_outlined),
              label: 'Members',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.event_note_outlined),
              label: 'Schedules',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.campaign_outlined),
              label: 'Announcements',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ];

    return BottomNavigationBar(
      currentIndex: currentIndex,
      type: BottomNavigationBarType.fixed,
      onTap: (index) {
        if (index != currentIndex) {
          Navigator.of(context).pushReplacementNamed(routes[index]);
        }
      },
      items: items,
    );
  }
}
