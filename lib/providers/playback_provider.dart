import 'package:flutter/foundation.dart';

import '../models/anime_video.dart';
import '../models/watch_state.dart';
import '../services/library_service.dart';

class PlaybackProvider extends ChangeNotifier {
  final LibraryService _service = LibraryService();

  bool _muted = false;
  WatchState? _lastWatchState;
  int _lastSavedPositionMs = 0;
  DateTime _lastPersistAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get muted => _muted;
  WatchState? get lastWatchState => _lastWatchState;

  PlaybackProvider() {
    _init();
  }

  Future<void> _init() async {
    _muted = await _service.getMutedPreference();
    _lastWatchState = await _service.getLastWatchState();
    notifyListeners();
  }

  Future<void> toggleMuted() async {
    _muted = !_muted;
    notifyListeners();
    await _service.setMutedPreference(_muted);
  }

  int? resumePositionFor(int videoId) {
    if (_lastWatchState == null) return null;
    if (_lastWatchState!.video.id != videoId) return null;
    if (_lastWatchState!.positionMs < 1500) return null;
    return _lastWatchState!.positionMs;
  }

  Future<void> saveProgress({
    required AnimeVideo video,
    required int positionMs,
  }) async {
    if (positionMs < 1000) return;

    final now = DateTime.now();
    final elapsed = now.difference(_lastPersistAt);
    final positionDelta = (positionMs - _lastSavedPositionMs).abs();
    if (elapsed.inSeconds < 2 && positionDelta < 1500) {
      return;
    }

    _lastSavedPositionMs = positionMs;
    _lastPersistAt = now;
    _lastWatchState = WatchState(video: video, positionMs: positionMs);
    notifyListeners();

    await _service.saveWatchState(video: video, positionMs: positionMs);
  }
}
