import 'package:flutter/material.dart';

import '../models/schedule.dart';
import '../models/user.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../widgets/app_logo_app_bar.dart';

class EditScheduleScreen extends StatefulWidget {
  final Schedule schedule;

  const EditScheduleScreen({super.key, required this.schedule});

  @override
  State<EditScheduleScreen> createState() => _EditScheduleScreenState();
}

class _EditScheduleScreenState extends State<EditScheduleScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _eventTypeController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _participantLimitController;
  late DateTime _selectedDate;
  int? _assignedUserId;
  List<User> _users = [];
  late String _targetGroup;
  late bool _publishNow;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _eventTypeController = TextEditingController(
      text: widget.schedule.eventType,
    );
    _descriptionController = TextEditingController(
      text: widget.schedule.description,
    );
    _participantLimitController = TextEditingController(
      text: widget.schedule.participantLimit?.toString() ?? '',
    );
    _selectedDate = widget.schedule.eventDate;
    _assignedUserId = widget.schedule.assignedUser;
    _targetGroup = widget.schedule.targetGroup.isEmpty
        ? 'Youth'
        : widget.schedule.targetGroup;
    _publishNow = widget.schedule.status == 'Published';
    DatabaseService.instance.getUsers(includeInactive: false).then((users) {
      if (!mounted) {
        return;
      }
      setState(
        () =>
            _users = users.where((u) => u.roleEnum != UserRole.admin).toList(),
      );
    });
  }

  @override
  void dispose() {
    _eventTypeController.dispose();
    _descriptionController.dispose();
    _participantLimitController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _assignedUserId == null) {
      return;
    }
    setState(() => _isSaving = true);
    final currentUser = AppSession.instance.currentUser!;
    final participantLimit = _participantLimitController.text.trim().isEmpty
        ? null
        : int.tryParse(_participantLimitController.text.trim());
    final targetUsers = _users
        .where(
          (user) => _targetGroup == 'Both' || user.role == _targetGroup,
        )
        .toList();
    final assignedUser = targetUsers.isNotEmpty
        ? targetUsers.first.userId!
        : _assignedUserId!;
    await DatabaseService.instance.updateSchedule(
      scheduleId: widget.schedule.scheduleId!,
      eventDate: _selectedDate,
      eventType: _eventTypeController.text,
      assignedUser: assignedUser,
      status: _publishNow ? 'Published' : 'Draft',
      targetGroup: _targetGroup,
      description: _descriptionController.text,
      participantLimit: participantLimit,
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
      appBar: buildLogoAppBar(title: 'Edit Schedule'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _eventTypeController,
                decoration: const InputDecoration(labelText: 'Event Type'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Event type is required.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Add details, reminders, or instructions',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
                minLines: 2,
                maxLines: 4,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _participantLimitController,
                decoration: const InputDecoration(
                  labelText: 'Participant Limit (optional)',
                  hintText: 'Leave blank for no limit',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return null;
                  }
                  final parsed = int.tryParse(value.trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a valid positive number or leave blank.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _targetGroup,
                decoration: const InputDecoration(
                  labelText: 'Audience',
                  prefixIcon: Icon(Icons.groups_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 'Youth', child: Text('Youth only')),
                  DropdownMenuItem(value: 'Choir', child: Text('Choir only')),
                  DropdownMenuItem(value: 'Both', child: Text('Both groups')),
                ],
                onChanged: (value) =>
                    setState(() => _targetGroup = value ?? 'Youth'),
              ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  title: Text(
                    'Event Date: ${_selectedDate.toIso8601String().split('T').first}',
                  ),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(height: 20),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Publish now'),
                subtitle: Text(
                  _publishNow
                      ? 'The assigned user can see this schedule.'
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
                          _publishNow ? 'Save and Publish' : 'Save as Draft',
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
