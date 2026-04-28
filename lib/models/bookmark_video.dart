import 'anime_video.dart';

class BookmarkVideo {
  final int bookmarkId;
  final int listId;
  final AnimeVideo video;

  const BookmarkVideo({
    required this.bookmarkId,
    required this.listId,
    required this.video,
  });

  factory BookmarkVideo.fromMap(Map<String, Object?> map) {
    return BookmarkVideo(
      bookmarkId: map['id'] as int,
      listId: map['list_id'] as int,
      video: AnimeVideo(
        id: map['video_id'] as int,
        animeName: map['anime_name'] as String,
        animeSlug: map['anime_slug'] as String,
        themeType: map['theme_type'] as String? ?? 'OP',
        themeSequence: map['theme_sequence'] as int?,
        videoUrl: map['video_url'] as String,
        coverImageUrl: map['cover_image_url'] as String?,
        synopsis: map['synopsis'] as String?,
        year: map['year'] as int?,
        season: map['season'] as String?,
      ),
    );
  }
}
