import 'package:flutter/foundation.dart';
import '../models/anime_video.dart';
import '../services/anime_themes_service.dart';

enum FeedStatus { idle, loading, loaded, error, empty }

class FeedProvider extends ChangeNotifier {
  final AnimeThemesService _service = AnimeThemesService();

  final List<AnimeVideo> _videos = [];
  final Set<int> _likedVideoIds = {};
  FeedStatus _status = FeedStatus.idle;
  String? _errorMessage;
  bool _loadingMore = false;

  List<AnimeVideo> get videos => List.unmodifiable(_videos);
  FeedStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get loadingMore => _loadingMore;
  int get totalLikes => _likedVideoIds.length;

  bool isLiked(int videoId) => _likedVideoIds.contains(videoId);

  void toggleLike(int videoId) {
    if (_likedVideoIds.contains(videoId)) {
      _likedVideoIds.remove(videoId);
    } else {
      _likedVideoIds.add(videoId);
    }
    notifyListeners();
  }

  void ensureVideoAtTop(AnimeVideo video) {
    final index = _videos.indexWhere((v) => v.id == video.id);
    if (index == 0) return;
    if (index > 0) {
      final existing = _videos.removeAt(index);
      _videos.insert(0, existing);
    } else {
      _videos.insert(0, video);
    }
    notifyListeners();
  }

  FeedProvider() {
    loadInitial();
  }

  Future<void> loadInitial() async {
    _status = FeedStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final batch = await _service.getRandomVideos(count: 8);
      if (batch.isEmpty) {
        _status = FeedStatus.empty;
      } else {
        _videos.addAll(batch);
        _status = FeedStatus.loaded;
      }
    } catch (e) {
      _status = FeedStatus.error;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  /// Called when the user is near the end of the feed
  Future<void> loadMore() async {
    if (_loadingMore) return;
    _loadingMore = true;
    notifyListeners();

    try {
      final batch = await _service.getRandomVideos(count: 6);
      _videos.addAll(batch);
    } catch (_) {
      // Silently ignore – user can keep watching what's loaded
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    _videos.clear();
    await loadInitial();
  }
}
