import 'package:flutter/material.dart';

import '../models/song.dart';

/// Formulario para crear o editar una canción.
/// Devuelve el [Song] resultante con `Navigator.pop`, o `null` si se cancela.
class SongEditScreen extends StatefulWidget {
  const SongEditScreen({super.key, this.existing});

  final Song? existing;

  bool get isEditing => existing != null;

  @override
  State<SongEditScreen> createState() => _SongEditScreenState();
}

class _SongEditScreenState extends State<SongEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _artist;
  late final TextEditingController _youtube;
  late final TextEditingController _tab;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _artist = TextEditingController(text: e?.artist ?? '');
    _youtube = TextEditingController(text: e?.youtubeUrl ?? '');
    _tab = TextEditingController(text: e?.tabUrl ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _youtube.dispose();
    _tab.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final base = widget.existing;
    final song = (base ?? Song(title: '')).copyWith(
      title: _title.text.trim(),
      artist: _artist.text.trim(),
      youtubeUrl: _youtube.text.trim(),
      tabUrl: _tab.text.trim(),
      notes: _notes.text.trim(),
    );
    Navigator.of(context).pop(song);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Editar canción' : 'Nueva canción'),
        actions: [
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Guardar'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Título *',
                prefixIcon: Icon(Icons.music_note),
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Pon un título' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _artist,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Artista',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _youtube,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Enlace de YouTube',
                hintText: 'https://youtu.be/...',
                prefixIcon: Icon(Icons.ondemand_video),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _tab,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Tablatura / Songsterr',
                hintText: 'https://www.songsterr.com/...',
                prefixIcon: Icon(Icons.queue_music),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notes,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notas',
                hintText: 'Afinación, capo, partes difíciles...',
                prefixIcon: Icon(Icons.notes),
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
