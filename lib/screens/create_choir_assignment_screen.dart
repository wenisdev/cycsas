import 'package:flutter/material.dart';

import '../models/choir_assignment.dart';
import '../models/user.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../utils/datetime_utils.dart';
import '../widgets/app_logo_app_bar.dart';

class CreateChoirAssignmentScreen extends StatefulWidget {
  const CreateChoirAssignmentScreen({super.key});

  @override
  State<CreateChoirAssignmentScreen> createState() =>
      _CreateChoirAssignmentScreenState();
}

class _SingerInput {
  int? userId;
  final roleController = TextEditingController();

  void dispose() {
    roleController.dispose();
  }
}

class _SongInput {
  final titleController = TextEditingController();
  final lyricsController = TextEditingController();

  void dispose() {
    titleController.dispose();
    lyricsController.dispose();
  }
}

class _CreateChoirAssignmentScreenState
    extends State<CreateChoirAssignmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  final _gospelController = TextEditingController();
  final List<_SingerInput> _singers = [_SingerInput()];
  final List<_SongInput> _songs = [_SongInput()];
  List<User> _choirUsers = [];
  List<SongBankItem> _songBank = [];
  DateTime _serviceDate = DateTime.now();
  TimeOfDay _serviceTime = const TimeOfDay(hour: 8, minute: 0);
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    DatabaseService.instance.getUsers(includeInactive: false).then((users) {
      if (!mounted) {
        return;
      }
      final choirUsers = users
          .where((user) => user.roleEnum == UserRole.choir)
          .toList();
      setState(() {
        _choirUsers = choirUsers;
        if (_singers.isNotEmpty && choirUsers.isNotEmpty) {
          _singers.first.userId = choirUsers.first.userId;
        }
      });
    });
    DatabaseService.instance.getSongBank().then((songs) {
      if (!mounted) {
        return;
      }
      setState(() => _songBank = songs);
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    _gospelController.dispose();
    for (final singer in _singers) {
      singer.dispose();
    }
    for (final song in _songs) {
      song.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _serviceDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) {
      setState(() => _serviceDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _serviceTime,
    );
    if (picked != null) {
      setState(() => _serviceTime = picked);
    }
  }

  void _addSinger() {
    setState(() {
      final singer = _SingerInput();
      singer.userId = _choirUsers.isNotEmpty ? _choirUsers.first.userId : null;
      _singers.add(singer);
    });
  }

  void _removeSinger(int index) {
    if (_singers.length == 1) {
      return;
    }
    setState(() {
      _singers.removeAt(index).dispose();
    });
  }

  void _addSong() {
    setState(() => _songs.add(_SongInput()));
  }

  Future<void> _addSongFromBank() async {
    if (_songBank.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Song bank is empty. Add songs first.')),
      );
      return;
    }
    final selected = await showModalBottomSheet<SongBankItem>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _songBank.length,
          itemBuilder: (context, index) {
            final song = _songBank[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const Icon(Icons.library_music_outlined),
                title: Text(song.title),
                subtitle: Text(
                  song.lyrics,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => Navigator.pop(context, song),
              ),
            );
          },
        ),
      ),
    );
    if (selected == null) {
      return;
    }
    setState(() {
      final input = _SongInput();
      input.titleController.text = selected.title;
      input.lyricsController.text = selected.lyrics;
      if (_songs.length == 1 &&
          _songs.first.titleController.text.trim().isEmpty &&
          _songs.first.lyricsController.text.trim().isEmpty) {
        _songs.first.titleController.text = selected.title;
        _songs.first.lyricsController.text = selected.lyrics;
        input.dispose();
      } else {
        _songs.add(input);
      }
    });
  }

  void _removeSong(int index) {
    if (_songs.length == 1) {
      return;
    }
    setState(() {
      _songs.removeAt(index).dispose();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_choirUsers.isEmpty || _singers.any((singer) => singer.userId == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one choir member.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final currentUser = AppSession.instance.currentUser!;
    final time =
        '${_serviceTime.hour.toString().padLeft(2, '0')}:${_serviceTime.minute.toString().padLeft(2, '0')}';
    await DatabaseService.instance.createChoirAssignment(
      serviceDate: _serviceDate,
      serviceTime: time,
      location: 'Sunday Service',
      notes: _notesController.text,
      gospelText: _gospelController.text,
      createdBy: currentUser.userId!,
      singers: _singers
          .map(
            (singer) => {
              'userId': singer.userId,
              'rolePart': singer.roleController.text,
            },
          )
          .toList(),
      songs: _songs
          .map(
            (song) => {
              'title': song.titleController.text,
              'lyrics': song.lyricsController.text,
            },
          )
          .toList(),
    );
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Choir assignment created.')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildLogoAppBar(title: 'Sunday Singers'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionCard(
                title: 'Service Details',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _PickerTile(
                          icon: Icons.calendar_month,
                          label: DateTimeUtils.formatDate(_serviceDate),
                          onTap: _pickDate,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _PickerTile(
                          icon: Icons.schedule,
                          label: _serviceTime.format(context),
                          onTap: _pickTime,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _FieldLabel('Notes'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                      hintText: 'Add reminders, call time, or instructions',
                      prefixIcon: Icon(Icons.notes_outlined),
                    ),
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    minLines: 3,
                    maxLines: 4,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Assigned Singers',
                action: TextButton.icon(
                  onPressed: _addSinger,
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
                children: [
                  if (_choirUsers.isEmpty)
                    const Text('No active choir members found.'),
                  for (var index = 0; index < _singers.length; index++) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            key: ValueKey(_singers[index].userId),
                            initialValue: _singers[index].userId,
                            decoration: const InputDecoration(
                              labelText: 'Singer',
                            ),
                            items: _choirUsers
                                .map(
                                  (user) => DropdownMenuItem<int>(
                                    value: user.userId,
                                    child: Text(user.displayName),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                setState(() => _singers[index].userId = value),
                            validator: (value) =>
                                value == null ? 'Choose a singer.' : null,
                          ),
                        ),
                        IconButton(
                          onPressed: () => _removeSinger(index),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _singers[index].roleController,
                      decoration: const InputDecoration(
                        labelText: 'Role / Part',
                        hintText: 'Lead, Alto, Soprano, Guitar, Psalmist',
                      ),
                      validator: (value) => value == null || value.trim().isEmpty
                          ? 'Role or part is required.'
                          : null,
                    ),
                    if (index != _singers.length - 1)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(),
                      ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Song List',
                action: Wrap(
                  spacing: 6,
                  children: [
                    TextButton.icon(
                      onPressed: _addSongFromBank,
                      icon: const Icon(Icons.queue_music_outlined),
                      label: const Text('Bank'),
                    ),
                    TextButton.icon(
                      onPressed: _addSong,
                      icon: const Icon(Icons.add),
                      label: const Text('Song'),
                    ),
                  ],
                ),
                children: [
                  for (var index = 0; index < _songs.length; index++) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Song ${index + 1}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _removeSong(index),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      ],
                    ),
                    TextFormField(
                      controller: _songs[index].titleController,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (value) => value == null || value.trim().isEmpty
                          ? 'Song title is required.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _songs[index].lyricsController,
                      decoration: const InputDecoration(labelText: 'Lyrics'),
                      minLines: 5,
                      maxLines: 10,
                      validator: (value) => value == null || value.trim().isEmpty
                          ? 'Lyrics are required.'
                          : null,
                    ),
                    if (index != _songs.length - 1)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(),
                      ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Gospel Reading',
                children: [
                  TextFormField(
                    controller: _gospelController,
                    decoration: const InputDecoration(
                      labelText: 'Gospel text',
                      alignLabelWithHint: true,
                    ),
                    minLines: 6,
                    maxLines: 12,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Gospel reading is required.'
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: const Icon(Icons.send_outlined),
                  label: _isSaving
                      ? const Text('Saving...')
                      : const Text('Assign Singers'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w800,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget? action;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    this.action,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                ?action,
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PickerTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(14),
          color: Theme.of(context).colorScheme.surface,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
