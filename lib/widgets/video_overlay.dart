import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/anime_video.dart';
import '../providers/feed_provider.dart';
import '../providers/library_provider.dart';
import '../services/library_service.dart';

class VideoOverlay extends StatefulWidget {
  final AnimeVideo video;
  final bool isMuted;
  final Future<void> Function() onToggleMute;

  const VideoOverlay({
    super.key,
    required this.video,
    required this.isMuted,
    required this.onToggleMute,
  });

  @override
  State<VideoOverlay> createState() => _VideoOverlayState();
}

class _VideoOverlayState extends State<VideoOverlay>
    with TickerProviderStateMixin {
  bool _synopsisExpanded = false;

  void _toggleSynopsis() {
    setState(() => _synopsisExpanded = !_synopsisExpanded);
  }

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<FeedProvider>();
    final library = context.watch<LibraryProvider>();
    final liked = feed.isLiked(widget.video.id);
    final saved = library.isVideoSaved(widget.video.id);

    return Positioned.fill(
      child: Stack(
        children: [
          // Bottom gradient
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 220,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.black87, Colors.transparent],
                ),
              ),
            ),
          ),

          // Info panel
          Positioned(
            bottom: 24,
            left: 16,
            right: 84,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Anime name
                Text(
                  widget.video.animeName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                  ),
                ),
                const SizedBox(height: 4),

                // Theme badge + year/season row
                Row(
                  children: [
                    _ThemeBadge(label: widget.video.themeLabel),
                    const SizedBox(width: 8),
                    if (widget.video.season != null || widget.video.year != null)
                      Text(
                        _seasonLabel(widget.video.season, widget.video.year),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),

                // Synopsis snippet
                if (widget.video.synopsis != null) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _toggleSynopsis,
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.only(top: 2, bottom: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.video.synopsis!,
                              maxLines: _synopsisExpanded ? 8 : 2,
                              overflow: TextOverflow.fade,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _synopsisExpanded ? 'Contraer' : 'Ver mas',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          Positioned(
            right: 12,
            bottom: 98,
            child: Column(
              children: [
                _ActionButton(
                  icon: liked ? Icons.favorite : Icons.favorite_border,
                  label: liked ? 'Te gusta' : 'Me gusta',
                  tint: liked ? const Color(0xFFE91E63) : Colors.white,
                  active: liked,
                  onTap: () =>
                      context.read<FeedProvider>().toggleLike(widget.video.id),
                ),
                const SizedBox(height: 16),
                _ActionButton(
                  icon: widget.isMuted ? Icons.volume_off : Icons.volume_up,
                  label: widget.isMuted ? 'Silencio' : 'Audio',
                  onTap: () => widget.onToggleMute(),
                ),
                const SizedBox(height: 16),
                _ActionButton(
                  icon: Icons.share,
                  label: 'Compartir',
                  onTap: () => _shareVideo(context),
                ),
                const SizedBox(height: 16),
                _ActionButton(
                  icon: saved ? Icons.bookmark : Icons.bookmark_border,
                  label: saved ? 'Guardado' : 'Guardar',
                  tint: saved ? const Color(0xFFFFD54F) : Colors.white,
                  onTap: () => _openBookmarkSheet(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareVideo(BuildContext context) async {
    final seasonYear = _seasonLabel(widget.video.season, widget.video.year);
    final info = seasonYear.isNotEmpty ? '\n$seasonYear' : '';
    final text =
        '${widget.video.animeName} - ${widget.video.themeLabel}$info\n${widget.video.videoUrl}';

    await Share.share(
      text,
      subject: '${widget.video.animeName} ${widget.video.themeLabel}',
    );
  }

  Future<void> _openBookmarkSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF121212),
      showDragHandle: true,
      builder: (_) => _BookmarkSheet(video: widget.video),
    );
  }

  String _seasonLabel(String? season, int? year) {
    if (season != null && year != null) return '$season $year';
    if (year != null) return '$year';
    if (season != null) return season;
    return '';
  }
}

class _ThemeBadge extends StatelessWidget {
  final String label;
  const _ThemeBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final isOp = label.startsWith('OP');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isOp
            ? const Color(0xFFE91E63).withValues(alpha: 0.85)
            : const Color(0xFF3F51B5).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color tint;
  final VoidCallback onTap;
  final bool active;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.tint = Colors.white,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 1, end: active ? 1.18 : 1),
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) {
            return Transform.scale(scale: scale, child: child);
          },
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Ink(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white24),
              ),
              child: Icon(icon, color: tint),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}

class _BookmarkSheet extends StatefulWidget {
  final AnimeVideo video;

  const _BookmarkSheet({required this.video});

  @override
  State<_BookmarkSheet> createState() => _BookmarkSheetState();
}

class _BookmarkSheetState extends State<_BookmarkSheet> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final lists = library.lists;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Guardar en lista',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${widget.video.animeName} - ${widget.video.themeLabel}',
              style: const TextStyle(color: Colors.white60),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            if (lists.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'No tienes listas todavía. Crea una para empezar.',
                  style: TextStyle(color: Colors.white54),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: lists.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final list = lists[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        list.name,
                        style: const TextStyle(color: Colors.white),
                      ),
                      trailing: const Icon(
                        Icons.playlist_add,
                        color: Colors.white70,
                      ),
                      onTap: _saving
                          ? null
                          : () => _saveVideoToList(context, list.id),
                    );
                  },
                ),
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _saving ? null : () => _createList(context),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white24),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.add),
              label: const Text('Crear nueva lista'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveVideoToList(BuildContext context, int listId) async {
    setState(() => _saving = true);
    final library = context.read<LibraryProvider>();
    final result = await library.saveVideoToList(video: widget.video, listId: listId);
    if (!context.mounted) return;
    setState(() => _saving = false);

    String message;
    switch (result) {
      case BookmarkSaveResult.added:
        message = 'Guardado en la lista';
      case BookmarkSaveResult.alreadyExists:
        message = 'Ese video ya estaba en esa lista';
      case BookmarkSaveResult.error:
        message = 'No se pudo guardar el video';
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    if (result == BookmarkSaveResult.added) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _createList(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1C1C1C),
          title: const Text('Nueva lista', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 40,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Ejemplo: Favoritos OP',
              hintStyle: TextStyle(color: Colors.white38),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              child: const Text('Crear'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || name == null) return;
    final error = await context.read<LibraryProvider>().createList(name);
    if (!context.mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lista creada')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }
}
