import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/song.dart';

/// Persistencia sencilla de la biblioteca de canciones usando
/// [SharedPreferences] (se guarda toda la lista como una cadena JSON).
///
/// Es suficiente para una biblioteca personal. Si algún día crece mucho,
/// se podría migrar a una base de datos (sqflite / drift) sin tocar la UI.
class SongRepository {
  // Conserva el nombre antiguo a proposito: cambiarlo dejaria huerfanas
  // las canciones ya guardadas en los dispositivos. La migracion a la BDD
  // (Arbol 4) leera esta misma clave.
  static const _key = 'musicguide_songs_v1';

  List<Song> _songs = [];
  List<Song> get songs => List.unmodifiable(_songs);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      _songs = [];
      return;
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _songs = decoded
          .map((e) => Song.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Si el formato guardado es inválido, empezamos de cero sin romper.
      _songs = [];
    }
    _sort();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_songs.map((s) => s.toJson()).toList());
    await prefs.setString(_key, raw);
  }

  void _sort() {
    _songs.sort((a, b) =>
        a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  }

  Future<void> add(Song song) async {
    _songs.add(song);
    _sort();
    await _persist();
  }

  Future<void> update(Song song) async {
    final index = _songs.indexWhere((s) => s.id == song.id);
    if (index == -1) {
      _songs.add(song);
    } else {
      _songs[index] = song;
    }
    _sort();
    await _persist();
  }

  Future<void> remove(String id) async {
    _songs.removeWhere((s) => s.id == id);
    await _persist();
  }

  /// Búsqueda por título, artista o notas (sin distinguir mayúsculas).
  List<Song> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return songs;
    return _songs.where((s) {
      return s.title.toLowerCase().contains(q) ||
          s.artist.toLowerCase().contains(q) ||
          s.notes.toLowerCase().contains(q);
    }).toList();
  }
}
