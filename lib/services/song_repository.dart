import '../data/daos/canciones_dao.dart';
import '../data/db/app_database.dart';
import '../models/song.dart';

/// Persistencia de la biblioteca de canciones (Árbol 4: tabla `canciones`
/// sobre `drift`). La migración desde `SharedPreferences`
/// (`musicguide_songs_v1`) corre sola, una vez, al crear la BDD -ver
/// `AppDatabase._migrarCanciones`-, así que esta clase no tiene que saber que
/// ese formato existió nunca.
class SongRepository {
  SongRepository({CancionesDao? dao}) : _dao = dao ?? CancionesDao(AppDatabase.instance);

  final CancionesDao _dao;

  List<Song> _songs = [];
  List<Song> get songs => List.unmodifiable(_songs);

  Future<void> load() async {
    _songs = await _dao.obtenerTodas();
    _sort();
  }

  void _sort() {
    _songs.sort((a, b) =>
        a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  }

  Future<void> add(Song song) async {
    await _dao.insertarOActualizar(song);
    _songs.add(song);
    _sort();
  }

  Future<void> update(Song song) async {
    await _dao.insertarOActualizar(song);
    final index = _songs.indexWhere((s) => s.id == song.id);
    if (index == -1) {
      _songs.add(song);
    } else {
      _songs[index] = song;
    }
    _sort();
  }

  Future<void> remove(String id) async {
    await _dao.borrar(id);
    _songs.removeWhere((s) => s.id == id);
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
