import 'package:flutter/material.dart';

import '../models/choir_assignment.dart';
import '../services/database_service.dart';
import '../utils/app_theme.dart';
import '../utils/datetime_utils.dart';
import '../widgets/app_logo_app_bar.dart';

class ChoirAssignmentDetailScreen extends StatelessWidget {
  final int assignmentId;

  const ChoirAssignmentDetailScreen({
    super.key,
    required this.assignmentId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildLogoAppBar(title: 'Assignment Details'),
      body: FutureBuilder<ChoirAssignmentDetails>(
        future: DatabaseService.instance.getChoirAssignmentDetails(
          assignmentId,
        ),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final details = snapshot.data!;
          final assignment = details.assignment;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.church_outlined,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      DateTimeUtils.formatDate(assignment.serviceDate),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      DateTimeUtils.formatTime(assignment.serviceTime),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _DetailSection(
                title: 'Assigned Singers',
                icon: Icons.groups_outlined,
                child: Column(
                  children: [
                    for (final singer in details.singers)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary.withValues(
                            alpha: 0.10,
                          ),
                          foregroundColor: AppColors.primary,
                          child: Text(
                            singer.displayName[0].toUpperCase(),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        title: Text(
                          singer.displayName,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(singer.rolePart),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _DetailSection(
                title: 'Song List and Lyrics',
                icon: Icons.library_music_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final song in details.songs) ...[
                      Text(
                        song.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(song.lyrics),
                      if (song != details.songs.last)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Divider(),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _DetailSection(
                title: 'Gospel Reading',
                icon: Icons.menu_book_outlined,
                child: Text(assignment.gospelText),
              ),
              if (assignment.notes.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                _DetailSection(
                  title: 'Notes',
                  icon: Icons.notes_outlined,
                  child: Text(assignment.notes),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _DetailSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}
