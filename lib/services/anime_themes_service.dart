import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../models/anime_video.dart';

/// Wraps the AnimeThemes REST API.
/// Rate limit: 90 req/min → we keep a simple cooldown guard.
class AnimeThemesService {
  static const _base = 'https://api.animethemes.moe';

  // Spread requests to stay well below the 90/min limit
  static const _minRequestInterval = Duration(milliseconds: 700);
  DateTime _lastRequest = DateTime.fromMillisecondsSinceEpoch(0);

  // Pre-fetched pool that the feed draws from
  final List<AnimeVideo> _pool = [];
  bool _isFetching = false;

  // Track which (year, page) combos we've already loaded to avoid duplicates
  final Set<String> _loadedKeys = {};

  // Years to sample from (recent seasons get priority via higher weight)
  static const _years = [2024, 2025, 2026];
  final _rng = Random();

  Future<void> _respectRateLimit() async {
    final now = DateTime.now();
    final elapsed = now.difference(_lastRequest);
    if (elapsed < _minRequestInterval) {
      await Future.delayed(_minRequestInterval - elapsed);
    }
    _lastRequest = DateTime.now();
  }

  /// Returns a random batch of [count] videos.
  /// Fetches more from the API when the pool is running low.
  Future<List<AnimeVideo>> getRandomVideos({int count = 5}) async {
    // Start a background fetch when running low
    if (_pool.length < count * 2 && !_isFetching) {
      unawaited(_fetchMoreVideos());
    }

    // If pool is completely empty, wait for the first fetch
    if (_pool.isEmpty) {
      await _fetchMoreVideos();
    }

    final available = min(count, _pool.length);
    if (available == 0) return [];

    // Shuffle then take a slice
    _pool.shuffle(_rng);
    final batch = _pool.take(available).toList();
    _pool.removeRange(0, available);
    return batch;
  }

  Future<List<AnimeVideo>> searchVideos({
    required int year,
    String? season,
    int page = 1,
    int pageSize = 20,
  }) async {
    final seasonFilter =
        (season != null && season.isNotEmpty) ? '&filter[season]=$season' : '';
    final uri = Uri.parse(
      '$_base/anime'
      '?include=animethemes.song.artists,animethemes.animethemeentries.videos,images'
      '&filter[year]=$year'
      '$seasonFilter'
      '&page[number]=$page'
      '&page[size]=$pageSize',
    );

    late http.Response response;
    try {
      response = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      return [];
    }

    if (response.statusCode != 200) return [];

    final Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return [];
    }

    final animeList = body['anime'] as List<dynamic>? ?? [];
    final videos = <AnimeVideo>[];

    for (final anime in animeList) {
      final parsed = AnimeVideo.fromAnimeJson(anime as Map<String, dynamic>);
      videos.addAll(parsed.where((v) => !v.nsfw && !v.spoiler));
    }

    return videos;
  }

  Future<void> _fetchMoreVideos() async {
    if (_isFetching) return;
    _isFetching = true;
    try {
      final year = _years[_rng.nextInt(_years.length)];
      // Try up to 5 different pages before giving up
      for (var attempt = 0; attempt < 5; attempt++) {
        final page = _rng.nextInt(5) + 1; // pages 1-5
        final key = '$year-$page';
        if (_loadedKeys.contains(key)) continue;

        await _respectRateLimit();
        final videos = await _fetchAnimeVideos(year: year, page: page);
        _loadedKeys.add(key);

        if (videos.isNotEmpty) {
          _pool.addAll(videos);
          break;
        }
      }
    } finally {
      _isFetching = false;
    }
  }

  Future<List<AnimeVideo>> _fetchAnimeVideos({
    required int year,
    required int page,
  }) async {
    final uri = Uri.parse(
      '$_base/anime'
      '?include=animethemes.song.artists,animethemes.animethemeentries.videos,images'
      '&filter[year]=$year'
      '&page[number]=$page'
      '&page[size]=15',
    );

    late http.Response response;
    try {
      response = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      return [];
    }

    if (response.statusCode == 429) {
      // Respect Retry-After header if present
      final retryAfter =
          int.tryParse(response.headers['retry-after'] ?? '60') ?? 60;
      await Future.delayed(Duration(seconds: retryAfter));
      return [];
    }

    if (response.statusCode != 200) return [];

    final Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return [];
    }

    final animeList = body['anime'] as List<dynamic>? ?? [];
    final videos = <AnimeVideo>[];

    for (final anime in animeList) {
      final parsed = AnimeVideo.fromAnimeJson(anime as Map<String, dynamic>);
      // Skip NSFW and spoiler-tagged entries
      videos.addAll(parsed.where((v) => !v.nsfw && !v.spoiler));
    }

    return videos;
  }
}

/// Fire-and-forget helper (avoids lint warning for unawaited futures)
void unawaited(Future<void> future) {}
