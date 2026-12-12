import 'dart:convert';

import 'package:flutter/services.dart';

/// One melodic event of a beat map. Times are in units (1 unit = 1 eighth note).
class NoteEvent {
  const NoteEvent(this.unit, this.dur, this.notes);
  final int unit;
  final int dur;
  final List<int> notes;

  factory NoteEvent.fromJson(List<dynamic> j) =>
      NoteEvent(j[0] as int, j[1] as int, (j[2] as List).cast<int>());
}

class SongArt {
  const SongArt(this.motif, this.c1, this.c2, this.seed);
  final String motif;
  final Color c1;
  final Color c2;
  final int seed;

  factory SongArt.fromJson(Map<String, dynamic> j) => SongArt(
        j['motif'] as String? ?? 'mandala',
        _hex(j['c1'] as String? ?? '#7B2FF7'),
        _hex(j['c2'] as String? ?? '#4A00E0'),
        j['seed'] as int? ?? 0,
      );

  static Color _hex(String s) => Color(int.parse(s.replaceFirst('#', 'FF'), radix: 16));
}

/// A playable song: metadata + beat map.
///
/// To add a licensed track: append an entry to assets/songs/library.json with
/// its beat map, set "license" to the licence text and (optionally) "audio"
/// to an asset path of a licensed backing recording.
class Song {
  Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.category,
    required this.raga,
    required this.bpm,
    required this.meter,
    required this.backing,
    required this.drone,
    required this.difficulty,
    required this.durationSec,
    required this.license,
    required this.art,
    required this.audio,
    required this.roots,
    required this.notes,
  });

  final String id;
  final String title;
  final String artist;
  final String category;
  final String raga;
  final int bpm;
  final int meter;
  final String backing;
  final bool drone;
  final int difficulty;
  final int durationSec;
  final String license;
  final SongArt art;
  final String? audio;
  final List<int> roots;
  final List<NoteEvent> notes;

  int get totalUnits => notes.isEmpty ? 0 : notes.last.unit + notes.last.dur;

  /// Rows (units) per second at a given speed multiplier.
  double unitsPerSecond(double speed) => bpm / 60.0 * 2.0 * speed;

  String get durationLabel {
    final m = durationSec ~/ 60;
    final s = durationSec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  factory Song.fromJson(Map<String, dynamic> j) => Song(
        id: j['id'] as String,
        title: j['title'] as String,
        artist: j['artist'] as String? ?? 'Unknown',
        category: j['category'] as String,
        raga: j['raga'] as String? ?? '',
        bpm: j['bpm'] as int,
        meter: j['meter'] as int? ?? 8,
        backing: j['backing'] as String? ?? 'none',
        drone: j['drone'] as bool? ?? false,
        difficulty: j['difficulty'] as int? ?? 1,
        durationSec: j['durationSec'] as int? ?? 60,
        license: j['license'] as String? ?? '',
        art: SongArt.fromJson((j['art'] as Map?)?.cast<String, dynamic>() ?? const {}),
        audio: j['audio'] as String?,
        roots: ((j['roots'] as List?) ?? const []).cast<int>(),
        notes: (j['notes'] as List).map((e) => NoteEvent.fromJson(e as List)).toList(),
      );
}

class SongLibrary {
  SongLibrary(this.songs);
  final List<Song> songs;

  static Future<SongLibrary> load({AssetBundle? bundle}) async {
    final raw = await (bundle ?? rootBundle).loadString('assets/songs/library.json', cache: false);
    return parse(raw);
  }

  static SongLibrary parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final songs = (j['songs'] as List)
        .map((e) => Song.fromJson((e as Map).cast<String, dynamic>()))
        .where((s) => s.notes.isNotEmpty)
        .toList();
    return SongLibrary(songs);
  }

  Song? byId(String id) {
    for (final s in songs) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<Song> byCategory(String? category) =>
      category == null ? songs : songs.where((s) => s.category == category).toList();

  List<Song> search(String query, {String? category}) {
    final q = query.trim().toLowerCase();
    return byCategory(category).where((s) {
      if (q.isEmpty) return true;
      return s.title.toLowerCase().contains(q) ||
          s.artist.toLowerCase().contains(q) ||
          s.raga.toLowerCase().contains(q);
    }).toList();
  }

  Song? next(Song s) {
    final i = songs.indexOf(s);
    if (i < 0 || songs.isEmpty) return null;
    return songs[(i + 1) % songs.length];
  }
}
