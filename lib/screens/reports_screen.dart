import 'package:flutter/material.dart';

import '../models/activity_log.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../widgets/app_logo_app_bar.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late Future<List<ActivityLog>> _logsFuture;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _logsFuture = DatabaseService.instance.getActivityLogs();
  }

  Future<void> _refresh() async {
    setState(() {
      _logsFuture = DatabaseService.instance.getActivityLogs();
    });
    await _logsFuture;
  }

  Future<void> _exportPdf() async {
    setState(() => _isExporting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await DatabaseService.instance.exportAdminPdfReport();
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text('PDF report exported: $path')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text('Unable to export PDF: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AppSession.instance.currentUser!;
    return Scaffold(
      appBar: buildLogoAppBar(
        title: 'Reports',
        actions: [
          IconButton(
            tooltip: 'Export PDF report',
            onPressed: _isExporting ? null : _exportPdf,
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<ActivityLog>>(
          future: _logsFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final logs = snapshot.data!;
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: logs.length,
              itemBuilder: (context, index) {
                final log = logs[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(
                      log.actionType,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${log.userDisplayName} - ${log.timestamp.toIso8601String().split('.').first}\n${log.description ?? 'No description'}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.of(context).pushReplacementNamed('/admin_dashboard'),
        icon: const Icon(Icons.home_outlined),
        label: Text(currentUser.username),
      ),
    );
  }
}
