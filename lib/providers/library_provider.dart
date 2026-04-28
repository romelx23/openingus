import 'package:flutter/foundation.dart';

import '../models/anime_video.dart';
import '../models/bookmark_list.dart';
import '../models/bookmark_video.dart';
import '../services/library_service.dart';

class LibraryProvider extends ChangeNotifier {
  final LibraryService _service = LibraryService();

  final List<BookmarkList> _lists = [];
  final Set<int> _savedVideoIds = {};
  final Map<int, List<BookmarkVideo>> _bookmarksByList = {};
  bool _isReady = false;

  List<BookmarkList> get lists => List.unmodifiable(_lists);
  List<BookmarkVideo> videosByList(int listId) =>
      List.unmodifiable(_bookmarksByList[listId] ?? const []);
  bool get isReady => _isReady;

  LibraryProvider() {
    _init();
  }

  Future<void> _init() async {
    await refresh();
    _isReady = true;
    notifyListeners();
  }

  Future<void> refresh() async {
    final fetchedLists = await _service.getLists();
    final savedIds = await _service.getSavedVideoIds();

    _lists
      ..clear()
      ..addAll(fetchedLists);
    _savedVideoIds
      ..clear()
      ..addAll(savedIds);

    _bookmarksByList.clear();
    for (final list in _lists) {
      final videos = await _service.getBookmarksByList(list.id);
      _bookmarksByList[list.id] = videos;
    }

    notifyListeners();
  }

  bool isVideoSaved(int videoId) => _savedVideoIds.contains(videoId);

  Future<String?> createList(String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty) return 'Escribe un nombre para la lista';
    if (name.length > 40) return 'Máximo 40 caracteres';

    final normalized = name.toLowerCase();
    final duplicate = _lists.any((list) => list.name.toLowerCase() == normalized);
    if (duplicate) return 'Ya existe una lista con ese nombre';

    try {
      await _service.createList(name);
      await refresh();
      return null;
    } catch (_) {
      return 'No se pudo crear la lista';
    }
  }

  Future<BookmarkSaveResult> saveVideoToList({
    required AnimeVideo video,
    required int listId,
  }) async {
    final result = await _service.saveVideoToList(listId: listId, video: video);
    if (result != BookmarkSaveResult.error) {
      await refresh();
    }
    return result;
  }

  Future<void> removeBookmark({
    required int bookmarkId,
    required int listId,
  }) async {
    await _service.removeBookmark(bookmarkId);
    final videos = await _service.getBookmarksByList(listId);
    _bookmarksByList[listId] = videos;

    final savedIds = await _service.getSavedVideoIds();
    _savedVideoIds
      ..clear()
      ..addAll(savedIds);

    notifyListeners();
  }

  Future<void> deleteList(int listId) async {
    await _service.deleteList(listId);
    await refresh();
  }
}
