import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/library_provider.dart';

class MyListsScreen extends StatelessWidget {
  const MyListsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Mis listas'),
        backgroundColor: Colors.black,
      ),
      body: Consumer<LibraryProvider>(
        builder: (context, library, _) {
          final lists = library.lists;
          if (lists.isEmpty) {
            return const Center(
              child: Text(
                'Aun no tienes listas creadas',
                style: TextStyle(color: Colors.white54),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            itemCount: lists.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final list = lists[index];
              final videos = library.videosByList(list.id);

              return Card(
                color: const Color(0xFF111111),
                child: ExpansionTile(
                  collapsedIconColor: Colors.white70,
                  iconColor: Colors.white,
                  tilePadding: const EdgeInsets.only(left: 14, right: 8),
                  title: Text(
                    list.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${videos.length} videos',
                    style: const TextStyle(color: Colors.white54),
                  ),
                  trailing: IconButton(
                    tooltip: 'Eliminar lista',
                    icon: const Icon(Icons.delete_outline, color: Colors.white70),
                    onPressed: () => _confirmDeleteList(context, list.id, list.name),
                  ),
                  children: [
                    if (videos.isEmpty)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(14, 4, 14, 14),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Sin videos guardados',
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        itemCount: videos.length,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, videoIndex) {
                          final item = videos[videoIndex];
                          return ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: item.video.coverImageUrl == null
                                    ? Container(
                                        color: const Color(0xFF1C1C1C),
                                        child: const Icon(
                                          Icons.movie,
                                          color: Colors.white30,
                                        ),
                                      )
                                    : Image.network(
                                        item.video.coverImageUrl!,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                            ),
                            title: Text(
                              item.video.animeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              item.video.themeLabel,
                              style: const TextStyle(color: Colors.white60),
                            ),
                            trailing: IconButton(
                              tooltip: 'Quitar de lista',
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                color: Colors.white70,
                              ),
                              onPressed: () => _removeBookmark(
                                context,
                                bookmarkId: item.bookmarkId,
                                listId: list.id,
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _removeBookmark(
    BuildContext context, {
    required int bookmarkId,
    required int listId,
  }) async {
    await context
        .read<LibraryProvider>()
        .removeBookmark(bookmarkId: bookmarkId, listId: listId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Video eliminado de la lista')),
    );
  }

  Future<void> _confirmDeleteList(
    BuildContext context,
    int listId,
    String listName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1C1C1C),
          title: const Text('Eliminar lista', style: TextStyle(color: Colors.white)),
          content: Text(
            'Se eliminara "$listName" y todos sus videos guardados.',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;
    await context.read<LibraryProvider>().deleteList(listId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Lista eliminada')),
    );
  }
}
