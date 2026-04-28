import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/anime_video.dart';
import '../models/bookmark_list.dart';
import '../models/bookmark_video.dart';
import '../models/watch_state.dart';

enum BookmarkSaveResult { added, alreadyExists, error }

class LibraryService {
  static const _dbName = 'openingus_library.db';
  static const _dbVersion = 2;

  Database? _db;

  Future<Database> _database() async {
    if (_db != null) return _db!;

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await _createSchema(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE bookmarks ADD COLUMN theme_type TEXT DEFAULT "OP"',
          );
          await db.execute(
            'ALTER TABLE bookmarks ADD COLUMN theme_sequence INTEGER',
          );
          await _createSettingsAndHistoryTables(db);

          // Best-effort backfill for old rows that only had theme_label
          final rows = await db.query(
            'bookmarks',
            columns: ['id', 'theme_label'],
          );
          for (final row in rows) {
            final id = row['id'] as int;
            final label = row['theme_label'] as String? ?? 'OP1';
            final parsed = _parseThemeLabel(label);
            await db.update(
              'bookmarks',
              {
                'theme_type': parsed.type,
                'theme_sequence': parsed.sequence,
              },
              where: 'id = ?',
              whereArgs: [id],
            );
          }
        }
      },
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );

    return _db!;
  }

  Future<List<BookmarkList>> getLists() async {
    final db = await _database();
    final rows = await db.query(
      'bookmark_lists',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(BookmarkList.fromMap).toList(growable: false);
  }

  Future<int> createList(String name) async {
    final db = await _database();
    return db.insert('bookmark_lists', {
      'name': name,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<BookmarkSaveResult> saveVideoToList({
    required int listId,
    required AnimeVideo video,
  }) async {
    final db = await _database();

    final exists = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM bookmarks WHERE list_id = ? AND video_id = ?',
            [listId, video.id],
          ),
        ) ??
        0;

    if (exists > 0) return BookmarkSaveResult.alreadyExists;

    try {
      await db.insert('bookmarks', {
        'list_id': listId,
        'video_id': video.id,
        'anime_name': video.animeName,
        'anime_slug': video.animeSlug,
        'theme_label': video.themeLabel,
        'theme_type': video.themeType,
        'theme_sequence': video.themeSequence,
        'video_url': video.videoUrl,
        'cover_image_url': video.coverImageUrl,
        'synopsis': video.synopsis,
        'year': video.year,
        'season': video.season,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      return BookmarkSaveResult.added;
    } catch (_) {
      return BookmarkSaveResult.error;
    }
  }

  Future<Set<int>> getSavedVideoIds() async {
    final db = await _database();
    final rows = await db.query('bookmarks', columns: ['video_id']);
    return rows
        .map((row) => row['video_id'])
        .whereType<int>()
        .toSet();
  }

  Future<List<BookmarkVideo>> getBookmarksByList(int listId) async {
    final db = await _database();
    final rows = await db.query(
      'bookmarks',
      where: 'list_id = ?',
      whereArgs: [listId],
      orderBy: 'created_at DESC',
    );

    return rows
        .map((row) => BookmarkVideo.fromMap(Map<String, Object?>.from(row)))
        .toList(growable: false);
  }

  Future<void> removeBookmark(int bookmarkId) async {
    final db = await _database();
    await db.delete('bookmarks', where: 'id = ?', whereArgs: [bookmarkId]);
  }

  Future<void> deleteList(int listId) async {
    final db = await _database();
    await db.delete('bookmark_lists', where: 'id = ?', whereArgs: [listId]);
  }

  Future<void> setMutedPreference(bool muted) async {
    final db = await _database();
    await db.insert(
      'app_settings',
      {
        'key': 'muted',
        'value': muted ? '1' : '0',
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<bool> getMutedPreference() async {
    final db = await _database();
    final rows = await db.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['muted'],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    final value = rows.first['value'] as String?;
    return value == '1';
  }

  Future<void> saveWatchState({
    required AnimeVideo video,
    required int positionMs,
  }) async {
    final db = await _database();
    await db.insert(
      'watch_history',
      {
        'id': 1,
        'video_id': video.id,
        'anime_name': video.animeName,
        'anime_slug': video.animeSlug,
        'theme_type': video.themeType,
        'theme_sequence': video.themeSequence,
        'video_url': video.videoUrl,
        'cover_image_url': video.coverImageUrl,
        'synopsis': video.synopsis,
        'year': video.year,
        'season': video.season,
        'position_ms': positionMs,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<WatchState?> getLastWatchState() async {
    final db = await _database();
    final rows = await db.query('watch_history', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;

    final row = Map<String, Object?>.from(rows.first);
    final video = AnimeVideo(
      id: row['video_id'] as int,
      animeName: row['anime_name'] as String,
      animeSlug: row['anime_slug'] as String,
      themeType: row['theme_type'] as String,
      themeSequence: row['theme_sequence'] as int?,
      videoUrl: row['video_url'] as String,
      coverImageUrl: row['cover_image_url'] as String?,
      synopsis: row['synopsis'] as String?,
      songTitle: null,
      artists: const [],
      year: row['year'] as int?,
      season: row['season'] as String?,
    );
    return WatchState(video: video, positionMs: row['position_ms'] as int? ?? 0);
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE bookmark_lists (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE bookmarks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        list_id INTEGER NOT NULL,
        video_id INTEGER NOT NULL,
        anime_name TEXT NOT NULL,
        anime_slug TEXT NOT NULL,
        theme_label TEXT NOT NULL,
        theme_type TEXT NOT NULL,
        theme_sequence INTEGER,
        video_url TEXT NOT NULL,
        cover_image_url TEXT,
        synopsis TEXT,
        year INTEGER,
        season TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (list_id) REFERENCES bookmark_lists (id) ON DELETE CASCADE,
        UNIQUE (list_id, video_id)
      )
    ''');

    await _createSettingsAndHistoryTables(db);
  }

  Future<void> _createSettingsAndHistoryTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS watch_history (
        id INTEGER PRIMARY KEY CHECK(id = 1),
        video_id INTEGER NOT NULL,
        anime_name TEXT NOT NULL,
        anime_slug TEXT NOT NULL,
        theme_type TEXT NOT NULL,
        theme_sequence INTEGER,
        video_url TEXT NOT NULL,
        cover_image_url TEXT,
        synopsis TEXT,
        year INTEGER,
        season TEXT,
        position_ms INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  _ParsedTheme _parseThemeLabel(String label) {
    final upper = label.toUpperCase();
    final type = upper.startsWith('ED') ? 'ED' : 'OP';
    final numeric = RegExp(r'(\d+)$').firstMatch(upper)?.group(1);
    return _ParsedTheme(type, int.tryParse(numeric ?? ''));
  }
}

class _ParsedTheme {
  final String type;
  final int? sequence;

  _ParsedTheme(this.type, this.sequence);
}
