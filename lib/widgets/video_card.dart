import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:provider/provider.dart';

import '../models/anime_video.dart';
import '../providers/playback_provider.dart';
import 'video_overlay.dart';

class VideoCard extends StatefulWidget {
  final AnimeVideo video;
  final bool isActive;

  const VideoCard({super.key, required this.video, required this.isActive});

  @override
  State<VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<VideoCard> {
  final PageController _horizontalController = PageController(initialPage: 1);
  Player? _player;
  VideoController? _controller;
  StreamSubscription<Duration>? _positionSub;
  bool _initialized = false;
  bool _hasError = false;
  bool _isPaused = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _initPlayer();
  }

  @override
  void didUpdateWidget(VideoCard old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !old.isActive) {
      _initPlayer();
    } else if (!widget.isActive && old.isActive) {
      _player?.pause();
    }
  }

  Future<void> _initPlayer() async {
    final playback = context.read<PlaybackProvider>();

    await _player?.dispose();
    _player = null;
    _controller = null;
    await _positionSub?.cancel();
    _positionSub = null;
    _initialized = false;
    _hasError = false;
    if (mounted) setState(() {});

    _isMuted = playback.muted;

    final player = Player();
    final controller = VideoController(player);

    try {
      await player.open(Media(widget.video.videoUrl), play: false);
      if (!mounted) {
        await player.dispose();
        return;
      }
      await player.setVolume(_isMuted ? 0 : 100);

      final resumeMs = playback.resumePositionFor(widget.video.id);
      if (resumeMs != null) {
        await player.seek(Duration(milliseconds: resumeMs));
      }

      await player.setPlaylistMode(PlaylistMode.loop);
      await player.play();

      _positionSub = player.stream.position.listen((position) {
        if (!widget.isActive) return;
        playback.saveProgress(
          video: widget.video,
          positionMs: position.inMilliseconds,
        );
      });

      _player = player;
      _controller = controller;
      _initialized = true;
    } catch (e) {
      await player.dispose();
      _hasError = true;
    }

    if (mounted) setState(() {});
  }

  void _togglePlayPause() {
    if (_player == null || !_initialized) return;
    setState(() {
      if (_player!.state.playing) {
        _player!.pause();
        _isPaused = true;
      } else {
        _player!.play();
        _isPaused = false;
      }
    });
  }

  Future<void> _toggleMute() async {
    final playback = context.read<PlaybackProvider>();
    await playback.toggleMuted();
    final muted = playback.muted;
    await _player?.setVolume(muted ? 0 : 100);
    if (mounted) {
      setState(() => _isMuted = muted);
    }
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    _positionSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageView(
      controller: _horizontalController,
      children: [
        _InfoPanel(
          video: widget.video,
          onBack: () => _horizontalController.animateToPage(
            1,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          ),
        ),
        GestureDetector(
          onTap: _togglePlayPause,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildBackground(),
              if (_initialized && _controller != null) _buildVideo(),
              if (!_initialized && !_hasError && widget.isActive)
                const _LoadingIndicator(),
              if (_hasError) const _ErrorPlaceholder(),
              const Positioned(
                top: 112,
                right: 16,
                child: _SwipeHint(label: 'Desliza a la derecha para info'),
              ),
              VideoOverlay(
                video: widget.video,
                isMuted: _isMuted,
                onToggleMute: _toggleMute,
              ),
              if (_isPaused && _initialized)
                const Center(
                  child: Icon(Icons.pause_circle_filled,
                      color: Colors.white54, size: 72),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBackground() {
    if (widget.video.coverImageUrl != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: widget.video.coverImageUrl!,
            fit: BoxFit.cover,
            fadeInDuration: const Duration(milliseconds: 250),
            errorWidget: (context, url, error) => _solidBackground(),
          ),
          Container(color: Colors.black38),
        ],
      );
    }
    return _solidBackground();
  }

  Widget _solidBackground() {
    return Container(
      color: const Color(0xFF0D0D0D),
      child: const Center(
        child: Icon(Icons.movie_outlined, color: Colors.white12, size: 80),
      ),
    );
  }

  Widget _buildVideo() {
    return Center(
      child: Video(
        controller: _controller!,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final AnimeVideo video;
  final VoidCallback onBack;

  const _InfoPanel({required this.video, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (video.season != null) video.season,
      if (video.year != null) '${video.year}',
    ].join(' · ');
    final artists = video.artists.isEmpty ? 'Artista no disponible' : video.artists.join(', ');
    final songTitle = video.songTitle ?? 'Tema no disponible';

    return Stack(
      fit: StackFit.expand,
      children: [
        if (video.coverImageUrl != null)
          CachedNetworkImage(
            imageUrl: video.coverImageUrl!,
            fit: BoxFit.cover,
            errorWidget: (context, url, error) => _FallbackInfoBackground(),
          )
        else
          const _FallbackInfoBackground(),
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xAA070707), Color(0xF2111111)],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                    ),
                    const SizedBox(width: 4),
                    const _SwipeHint(label: 'Vuelve al video'),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.48),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.animeName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                      const SizedBox(height: 18),
                      const _SectionLabel('Ahora suena'),
                      const SizedBox(height: 6),
                      Text(
                        songTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        artists,
                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 18),
                      const _SectionLabel('Anime'),
                      const SizedBox(height: 6),
                      Text(
                        video.synopsis ?? 'Sin sinopsis disponible.',
                        maxLines: 10,
                        overflow: TextOverflow.fade,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: Color(0xFFFFB6D1),
        letterSpacing: 1.3,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  final String label;

  const _SwipeHint({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.swipe_left_alt_rounded, color: Colors.white70, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _FallbackInfoBackground extends StatelessWidget {
  const _FallbackInfoBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF311827), Color(0xFF111827), Color(0xFF231942)],
        ),
      ),
    );
  }
}

class _LoadingIndicator extends StatelessWidget {
  const _LoadingIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black45,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 36,
              height: 36,
              child: CircularProgressIndicator(
                color: Colors.white70,
                strokeWidth: 2.5,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Cargando video...',
              style: TextStyle(color: Colors.white60, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorPlaceholder extends StatelessWidget {
  const _ErrorPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam_off_outlined, color: Colors.white38, size: 56),
            SizedBox(height: 10),
            Text(
              'Video no disponible',
              style: TextStyle(color: Colors.white38, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
