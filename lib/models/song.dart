import 'package:uuid/uuid.dart';

/// Una canción guardada en la biblioteca.
///
/// Guarda metadatos (título, artista), enlaces útiles (YouTube, tablatura /
/// Songsterr), notas de práctica y, opcionalmente, la ruta a un archivo de
/// audio local importado para practicar con tono/velocidad.
class Song {
  Song({
    String? id,
    required this.title,
    this.artist = '',
    this.youtubeUrl = '',
    this.tabUrl = '',
    this.notes = '',
    this.audioPath,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  final String id;
  String title;
  String artist;
  String youtubeUrl;

  /// Enlace a una tablatura o a Songsterr.
  String tabUrl;
  String notes;

  /// Ruta a un archivo de audio local (copiado dentro del almacenamiento de
  /// la app). `null` si todavía no se ha importado audio.
  String? audioPath;

  final DateTime createdAt;

  bool get hasYoutube => youtubeUrl.trim().isNotEmpty;
  bool get hasTab => tabUrl.trim().isNotEmpty;
  bool get hasAudio => (audioPath ?? '').trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'youtubeUrl': youtubeUrl,
        'tabUrl': tabUrl,
        'notes': notes,
        'audioPath': audioPath,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Song.fromJson(Map<String, dynamic> json) => Song(
        id: json['id'] as String?,
        title: (json['title'] as String?) ?? '',
        artist: (json['artist'] as String?) ?? '',
        youtubeUrl: (json['youtubeUrl'] as String?) ?? '',
        tabUrl: (json['tabUrl'] as String?) ?? '',
        notes: (json['notes'] as String?) ?? '',
        audioPath: json['audioPath'] as String?,
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? ''),
      );

  Song copyWith({
    String? title,
    String? artist,
    String? youtubeUrl,
    String? tabUrl,
    String? notes,
    String? audioPath,
    bool clearAudio = false,
  }) {
    return Song(
      id: id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      tabUrl: tabUrl ?? this.tabUrl,
      notes: notes ?? this.notes,
      audioPath: clearAudio ? null : (audioPath ?? this.audioPath),
      createdAt: createdAt,
    );
  }
}
