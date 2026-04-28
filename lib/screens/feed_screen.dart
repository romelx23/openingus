import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/feed_provider.dart';
import '../providers/playback_provider.dart';
import 'my_lists_screen.dart';
import 'search_screen.dart';
import '../widgets/video_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _resumeHandled = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);

    final provider = context.read<FeedProvider>();
    final total = provider.videos.length;

    // Load more when within 3 items of the end
    if (index >= total - 3) {
      provider.loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const _AppTitle(),
        actions: const [
          _SessionLikesCounter(),
          SizedBox(width: 6),
          _SearchButton(),
          _MyListsButton(),
          SizedBox(width: 4),
        ],
      ),
      body: Consumer<FeedProvider>(
        builder: (context, provider, _) {
          final playback = context.watch<PlaybackProvider>();
          final resume = playback.lastWatchState;
          if (!_resumeHandled && resume != null && provider.videos.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || _resumeHandled) return;
              context.read<FeedProvider>().ensureVideoAtTop(resume.video);
              _pageController.jumpToPage(0);
              setState(() {
                _currentPage = 0;
                _resumeHandled = true;
              });
            });
          }

          switch (provider.status) {
            case FeedStatus.loading:
              return const _FullScreenLoader();

            case FeedStatus.error:
              return _ErrorView(
                message: provider.errorMessage,
                onRetry: provider.refresh,
              );

            case FeedStatus.empty:
              return _EmptyView(onRetry: provider.refresh);

            case FeedStatus.loaded:
            case FeedStatus.idle:
              final videos = provider.videos;
              if (videos.isEmpty) return _EmptyView(onRetry: provider.refresh);

              return Stack(
                children: [
                  PageView.builder(
                    controller: _pageController,
                    scrollDirection: Axis.vertical,
                    onPageChanged: _onPageChanged,
                    itemCount: videos.length,
                    itemBuilder: (context, index) {
                      return VideoCard(
                        video: videos[index],
                        isActive: index == _currentPage,
                      );
                    },
                  ),
                  if (provider.loadingMore)
                    const Positioned(
                      bottom: 16,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white54,
                          ),
                        ),
                      ),
                    ),
                ],
              );
          }
        },
      ),
    );
  }
}

class _SessionLikesCounter extends StatelessWidget {
  const _SessionLikesCounter();

  @override
  Widget build(BuildContext context) {
    final likes = context.select<FeedProvider, int>((p) => p.totalLikes);
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black45,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          children: [
            const Icon(Icons.favorite, color: Color(0xFFE91E63), size: 16),
            const SizedBox(width: 6),
            Text(
              '$likes',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MyListsButton extends StatelessWidget {
  const _MyListsButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Mis listas',
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MyListsScreen()),
        );
      },
      icon: const Icon(Icons.library_books_outlined),
    );
  }
}

class _SearchButton extends StatelessWidget {
  const _SearchButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Buscar',
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SearchScreen()),
        );
      },
      icon: const Icon(Icons.tune_rounded),
    );
  }
}

class _AppTitle extends StatelessWidget {
  const _AppTitle();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            boxShadow: const [
              BoxShadow(
                color: Color(0x447E4BFF),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Image.asset(
              'lib/assets/logo_kia.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 10),
        RichText(
          text: const TextSpan(
            children: [
              TextSpan(
                text: 'Opening',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              TextSpan(
                text: 'us',
                style: TextStyle(
                  color: Color(0xFFFF8FBC),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FullScreenLoader extends StatelessWidget {
  const _FullScreenLoader();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Color(0xFFE91E63)),
          SizedBox(height: 16),
          Text(
            'Cargando openings...',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String? message;
  final VoidCallback onRetry;

  const _ErrorView({this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white38, size: 64),
            const SizedBox(height: 16),
            const Text(
              'Error de conexión',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE91E63),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final VoidCallback onRetry;

  const _EmptyView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.movie_creation_outlined,
              color: Colors.white24, size: 80),
          const SizedBox(height: 16),
          const Text(
            'No hay videos disponibles\npor ahora',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white54,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Buscar más'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE91E63),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
