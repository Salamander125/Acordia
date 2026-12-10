import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/song.dart';
import '../widgets/audio_practice_player.dart';
import 'song_edit_screen.dart';

class SongDetailScreen extends StatefulWidget {
  const SongDetailScreen({
    super.key,
    required this.song,
    required this.onUpdated,
    required this.onDeleted,
  });

  final Song song;
  final Future<void> Function(Song updated) onUpdated;
  final Future<void> Function() onDeleted;

  @override
  State<SongDetailScreen> createState() => _SongDetailScreenState();
}

class _SongDetailScreenState extends State<SongDetailScreen> {
  late Song _song;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _song = widget.song;
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openUrl(String url) async {
    var u = url.trim();
    if (u.isEmpty) return;
    if (!u.startsWith('http://') && !u.startsWith('https://')) {
      u = 'https://$u';
    }
    final uri = Uri.tryParse(u);
    if (uri == null) {
      _snack('Enlace no válido');
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) _snack('No se pudo abrir el enlace');
  }

  Future<void> _edit() async {
    final result = await Navigator.of(context).push<Song>(
      MaterialPageRoute(
        builder: (_) => SongEditScreen(existing: _song),
      ),
    );
    if (result != null) {
      setState(() => _song = result);
      await widget.onUpdated(result);
    }
  }

  Future<void> _importAudio() async {
    setState(() => _importing = true);
    try {
      final picked = await FilePicker.pickFile(type: FileType.audio);
      final path = picked?.path;
      if (path == null) return; // cancelado

      // Copiamos el archivo al almacenamiento de la app para que persista
      // aunque el original se mueva o el sistema limpie la caché.
      final dir = await getApplicationDocumentsDirectory();
      final audioDir = Directory('${dir.path}/audio');
      if (!await audioDir.exists()) {
        await audioDir.create(recursive: true);
      }
      final ext = path.contains('.') ? path.split('.').last : 'audio';
      final dest = '${audioDir.path}/${_song.id}.$ext';
      await File(path).copy(dest);

      // Borramos un audio anterior con otra extensión, si lo hubiera.
      final old = _song.audioPath;
      if (old != null && old != dest && await File(old).exists()) {
        try {
          await File(old).delete();
        } catch (_) {}
      }

      final updated = _song.copyWith(audioPath: dest);
      setState(() => _song = updated);
      await widget.onUpdated(updated);
      _snack('Audio importado');
    } catch (e) {
      _snack('Error al importar: $e');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _removeAudio() async {
    final old = _song.audioPath;
    if (old != null && await File(old).exists()) {
      try {
        await File(old).delete();
      } catch (_) {}
    }
    final updated = _song.copyWith(clearAudio: true);
    setState(() => _song = updated);
    await widget.onUpdated(updated);
  }

  Future<void> _confirmDelete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar canción'),
        content: Text('¿Seguro que quieres eliminar "${_song.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await widget.onDeleted();
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioExists =
        _song.hasAudio && File(_song.audioPath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(_song.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Editar',
            onPressed: _edit,
            icon: const Icon(Icons.edit),
          ),
          IconButton(
            tooltip: 'Eliminar',
            onPressed: _confirmDelete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(_song.title,
              style: Theme.of(context).textTheme.headlineSmall),
          if (_song.artist.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(_song.artist,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.outline)),
            ),
          const SizedBox(height: 20),

          // Enlaces.
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _LinkButton(
                icon: Icons.ondemand_video,
                label: 'YouTube',
                enabled: _song.hasYoutube,
                onTap: () => _openUrl(_song.youtubeUrl),
              ),
              _LinkButton(
                icon: Icons.queue_music,
                label: 'Tablatura',
                enabled: _song.hasTab,
                onTap: () => _openUrl(_song.tabUrl),
              ),
            ],
          ),

          if (_song.notes.isNotEmpty) ...[
            const SizedBox(height: 24),
            _SectionTitle('Notas'),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_song.notes),
              ),
            ),
          ],

          const SizedBox(height: 24),
          _SectionTitle('Práctica (audio local)'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildAudioSection(audioExists),
            ),
          ),

          const SizedBox(height: 24),
          _SeparationNote(),
        ],
      ),
    );
  }

  Widget _buildAudioSection(bool audioExists) {
    if (_importing) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (!audioExists) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Importa un archivo de audio (MP3, WAV, M4A...) para reproducirlo '
            'y practicar cambiando el tono y la velocidad.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _importAudio,
            icon: const Icon(Icons.upload_file),
            label: const Text('Importar audio'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AudioPracticePlayer(
          key: ValueKey(_song.audioPath),
          audioPath: _song.audioPath!,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: _importAudio,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Cambiar'),
            ),
            TextButton.icon(
              onPressed: _removeAudio,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Quitar audio'),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context)
          .textTheme
          .titleMedium
          ?.copyWith(fontWeight: FontWeight.bold),
    );
  }
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: enabled ? onTap : null,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

class _SeparationNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline, size: 20),
                const SizedBox(width: 8),
                Text('Separar instrumentos',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'La separación de instrumentos (aislar voz, guitarra, batería...) '
              'requiere modelos de IA pesados que no corren bien en el móvil. '
              'Para eso puedes usar servicios como Moises o Spleeter y luego '
              'importar aquí la pista ya separada.',
            ),
          ],
        ),
      ),
    );
  }
}
