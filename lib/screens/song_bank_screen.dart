import 'package:flutter/material.dart';

import '../models/choir_assignment.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../widgets/app_logo_app_bar.dart';

class SongBankScreen extends StatefulWidget {
  const SongBankScreen({super.key});

  @override
  State<SongBankScreen> createState() => _SongBankScreenState();
}

class _SongBankScreenState extends State<SongBankScreen> {
  late Future<List<SongBankItem>> _songsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _songsFuture = DatabaseService.instance.getSongBank();
  }

  Future<void> _refresh() async {
    setState(_load);
    await _songsFuture;
  }

  Future<void> _showSongForm([SongBankItem? song]) async {
    final result = await showDialog<_SongFormResult>(
      context: context,
      builder: (_) => _SongFormDialog(song: song),
    );
    if (result == null || !mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final currentUser = AppSession.instance.currentUser!;
    try {
      if (song == null) {
        await DatabaseService.instance.createSongBankItem(
          title: result.title,
          lyrics: result.lyrics,
          createdBy: currentUser.userId!,
        );
      } else {
        await DatabaseService.instance.updateSongBankItem(
          songId: song.songId!,
          title: result.title,
          lyrics: result.lyrics,
          actingUserId: currentUser.userId!,
        );
      }
      if (!mounted) {
        return;
      }
      await _refresh();
    } catch (error) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text('Unable to save song: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AppSession.instance.currentUser!;
    return Scaffold(
      appBar: buildLogoAppBar(title: 'Song Bank'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSongForm(),
        icon: const Icon(Icons.add),
        label: const Text('Song'),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<SongBankItem>>(
          future: _songsFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final songs = snapshot.data!;
            if (songs.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('No songs saved yet.')),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const Icon(Icons.library_music_outlined),
                    title: Text(
                      song.title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      song.lyrics,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        IconButton(
                          tooltip: 'Edit song',
                          onPressed: () => _showSongForm(song),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: 'Delete song',
                          onPressed: () async {
                            await DatabaseService.instance.deleteSongBankItem(
                              songId: song.songId!,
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
                    ),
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

class _SongFormResult {
  final String title;
  final String lyrics;

  const _SongFormResult({required this.title, required this.lyrics});
}

class _SongFormDialog extends StatefulWidget {
  final SongBankItem? song;

  const _SongFormDialog({this.song});

  @override
  State<_SongFormDialog> createState() => _SongFormDialogState();
}

class _SongFormDialogState extends State<_SongFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _lyricsController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.song?.title ?? '');
    _lyricsController = TextEditingController(text: widget.song?.lyrics ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _lyricsController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    Navigator.pop(
      context,
      _SongFormResult(
        title: _titleController.text.trim(),
        lyrics: _lyricsController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.song == null ? 'Add Song' : 'Edit Song'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                textInputAction: TextInputAction.next,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Title is required.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _lyricsController,
                decoration: const InputDecoration(
                  labelText: 'Full lyrics',
                  alignLabelWithHint: true,
                ),
                minLines: 6,
                maxLines: 12,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Lyrics are required.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.song == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}
