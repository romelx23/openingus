class AnimeVideo {
  final int id;
  final String animeName;
  final String animeSlug;
  final String themeType; // OP or ED
  final int? themeSequence;
  final String videoUrl;
  final String? coverImageUrl;
  final String? synopsis;
  final String? songTitle;
  final List<String> artists;
  final int? year;
  final String? season;
  final bool nsfw;
  final bool spoiler;

  const AnimeVideo({
    required this.id,
    required this.animeName,
    required this.animeSlug,
    required this.themeType,
    this.themeSequence,
    required this.videoUrl,
    this.coverImageUrl,
    this.synopsis,
    this.songTitle,
    this.artists = const [],
    this.year,
    this.season,
    this.nsfw = false,
    this.spoiler = false,
  });

  String get themeLabel {
    final seq = themeSequence != null ? '$themeSequence' : '1';
    return '$themeType$seq';
  }

  static List<AnimeVideo> fromAnimeJson(Map<String, dynamic> anime) {
    final List<AnimeVideo> results = [];
    final name = anime['name'] as String? ?? 'Unknown';
    final slug = anime['slug'] as String? ?? '';
    final synopsis = anime['synopsis'] as String?;
    final year = anime['year'] as int?;
    final season = anime['season'] as String?;

    // Pick the best cover image (Large preferred, avoid AVIF when possible)
    String? coverUrl;
    final images = anime['images'] as List<dynamic>?;
    if (images != null) {
      String? largeNonAvif;
      String? smallNonAvif;
      String? largeAny;
      String? smallAny;
      String? fallbackAny;

      for (final raw in images) {
        if (raw is! Map<String, dynamic>) continue;
        final facet = (raw['facet'] as String? ?? '').toLowerCase();
        final link = raw['link'] as String?;
        if (link == null || link.isEmpty) continue;

        fallbackAny ??= link;
        final isAvif = link.toLowerCase().endsWith('.avif');

        if (facet == 'large cover') {
          largeAny ??= link;
          if (!isAvif) largeNonAvif ??= link;
        } else if (facet == 'small cover') {
          smallAny ??= link;
          if (!isAvif) smallNonAvif ??= link;
        }
      }

      coverUrl =
          largeNonAvif ?? smallNonAvif ?? largeAny ?? smallAny ?? fallbackAny;
    }

    final themes = anime['animethemes'] as List<dynamic>?;
    if (themes == null) return results;

    for (final theme in themes) {
      final type = theme['type'] as String? ?? 'OP';
      final sequence = theme['sequence'] as int?;
      final song = theme['song'] as Map<String, dynamic>?;
      final songTitle = song?['title'] as String?;
      final rawArtists = song?['artists'] as List<dynamic>?;
      final artists = rawArtists
              ?.map((artist) {
                if (artist is Map<String, dynamic>) {
                  return artist['name'] as String?;
                }
                return null;
              })
              .whereType<String>()
              .toList(growable: false) ??
          const <String>[];
      final entries = theme['animethemeentries'] as List<dynamic>?;
      if (entries == null) continue;

      for (final entry in entries) {
        final nsfw = entry['nsfw'] as bool? ?? false;
        final spoiler = entry['spoiler'] as bool? ?? false;
        final videos = entry['videos'] as List<dynamic>?;
        if (videos == null || videos.isEmpty) continue;

        // Pick the first available video
        final video = videos.first;
        final link = video['link'] as String?;
        if (link == null || link.isEmpty) continue;

        results.add(AnimeVideo(
          id: video['id'] as int? ?? 0,
          animeName: name,
          animeSlug: slug,
          themeType: type,
          themeSequence: sequence,
          videoUrl: link,
          coverImageUrl: coverUrl,
          synopsis: synopsis,
          songTitle: songTitle,
          artists: artists,
          year: year,
          season: season,
          nsfw: nsfw,
          spoiler: spoiler,
        ));
      }
    }

    return results;
  }
}
