import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/song_repository.dart';
import 'song_detail_screen.dart';
import 'song_edit_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final SongRepository _repo = SongRepository();
  final TextEditingController _searchCtrl = TextEditingController();

  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _repo.load();
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _addSong() async {
    final song = await Navigator.of(context).push<Song>(
      MaterialPageRoute(builder: (_) => const SongEditScreen()),
    );
    if (song != null) {
      await _repo.add(song);
      setState(() {});
    }
  }

  void _openSong(Song song) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SongDetailScreen(
          song: song,
          onUpdated: (updated) async {
            await _repo.update(updated);
            if (mounted) setState(() {});
          },
          onDeleted: () async {
            await _repo.remove(song.id);
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = _repo.search(_query);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Acordia'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: SearchBar(
                    controller: _searchCtrl,
                    hintText: 'Buscar por título, artista o notas',
                    leading: const Icon(Icons.search),
                    trailing: [
                      if (_query.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                    ],
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                Expanded(
                  child: results.isEmpty
                      ? _EmptyState(hasSongs: _repo.songs.isNotEmpty)
                      : ListView.builder(
                          itemCount: results.length,
                          itemBuilder: (context, i) {
                            final s = results[i];
                            return ListTile(
                              leading: CircleAvatar(
                                child: Text(
                                  s.title.isNotEmpty
                                      ? s.title[0].toUpperCase()
                                      : '?',
                                ),
                              ),
                              title: Text(s.title),
                              subtitle: s.artist.isNotEmpty
                                  ? Text(s.artist)
                                  : null,
                              trailing: Wrap(
                                spacing: 2,
                                children: [
                                  if (s.hasYoutube)
                                    const Icon(Icons.ondemand_video,
                                        size: 18),
                                  if (s.hasTab)
                                    const Icon(Icons.queue_music, size: 18),
                                  if (s.hasAudio)
                                    const Icon(Icons.audiotrack, size: 18),
                                ],
                              ),
                              onTap: () => _openSong(s),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addSong,
        icon: const Icon(Icons.add),
        label: const Text('Añadir'),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasSongs});
  final bool hasSongs;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasSongs ? Icons.search_off : Icons.library_music_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              hasSongs
                  ? 'No hay resultados para tu búsqueda'
                  : 'Tu biblioteca está vacía.\nPulsa "Añadir" para empezar.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
