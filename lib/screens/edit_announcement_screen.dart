import 'package:flutter/material.dart';

import '../models/announcement.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../widgets/app_logo_app_bar.dart';

class EditAnnouncementScreen extends StatefulWidget {
  final Announcement announcement;

  const EditAnnouncementScreen({super.key, required this.announcement});

  @override
  State<EditAnnouncementScreen> createState() => _EditAnnouncementScreenState();
}

class _EditAnnouncementScreenState extends State<EditAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _messageController;
  late String _targetGroup;
  late bool _publishNow;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.announcement.title);
    _messageController = TextEditingController(
      text: widget.announcement.message,
    );
    _targetGroup = switch (widget.announcement.targetGroup) {
      'Choir' => 'Choir',
      'Both' => 'Both',
      _ => 'Youth',
    };
    _publishNow = widget.announcement.status == 'Published';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _isSaving = true);
    final currentUser = AppSession.instance.currentUser!;
    await DatabaseService.instance.updateAnnouncement(
      announcementId: widget.announcement.announcementId!,
      title: _titleController.text,
      message: _messageController.text,
      targetGroup: _targetGroup,
      status: _publishNow ? 'Published' : 'Draft',
      actingUserId: currentUser.userId!,
    );
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildLogoAppBar(title: 'Edit Announcement'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Title is required.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _messageController,
                decoration: const InputDecoration(labelText: 'Message'),
                maxLines: 5,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Message is required.'
                    : null,
              ),
              const SizedBox(height: 20),
              Text(
                'Target Group',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _TargetGroupBox(
                      label: 'Youth',
                      selected: _targetGroup == 'Youth',
                      onTap: () => setState(() => _targetGroup = 'Youth'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TargetGroupBox(
                      label: 'Choir',
                      selected: _targetGroup == 'Choir',
                      onTap: () => setState(() => _targetGroup = 'Choir'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TargetGroupBox(
                      label: 'Both',
                      selected: _targetGroup == 'Both',
                      onTap: () => setState(() => _targetGroup = 'Both'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Publish now'),
                subtitle: Text(
                  _publishNow
                      ? 'This is visible to the selected group.'
                      : 'This stays as an admin-only draft.',
                ),
                value: _publishNow,
                onChanged: (value) => setState(() => _publishNow = value),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const CircularProgressIndicator(strokeWidth: 2)
                      : Text(
                          _publishNow
                              ? 'Save and Publish'
                              : 'Save as Draft',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TargetGroupBox extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TargetGroupBox({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: selected ? scheme.primary : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
