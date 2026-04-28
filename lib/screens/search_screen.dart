import 'package:flutter/material.dart';

import '../models/anime_video.dart';
import '../services/anime_themes_service.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final AnimeThemesService _service = AnimeThemesService();
  final List<int> _years = [2026, 2025, 2024, 2023, 2022, 2021, 2020];
  final List<String> _seasons = ['Winter', 'Spring', 'Summer', 'Fall'];

  int _selectedYear = 2026;
  String? _selectedSeason;
  bool _loading = false;
  List<AnimeVideo> _results = const [];

  Future<void> _search() async {
    setState(() => _loading = true);
    final videos = await _service.searchVideos(
      year: _selectedYear,
      season: _selectedSeason,
      page: 1,
      pageSize: 30,
    );
    if (!mounted) return;
    setState(() {
      _results = videos;
      _loading = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Buscar por año/temporada'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _selectedYear,
                    dropdownColor: const Color(0xFF1B1B1B),
                    decoration: _inputDecoration('Año'),
                    items: _years
                        .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _selectedYear = value);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedSeason,
                    dropdownColor: const Color(0xFF1B1B1B),
                    decoration: _inputDecoration('Temporada'),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Todas'),
                      ),
                      ..._seasons.map(
                        (s) => DropdownMenuItem(value: s, child: Text(s)),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedSeason = value);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _loading ? null : _search,
                  icon: const Icon(Icons.search),
                  label: const Text('Buscar'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                    ? const Center(
                        child: Text(
                          'Sin resultados para este filtro',
                          style: TextStyle(color: Colors.white54),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                        itemCount: _results.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final v = _results[index];
                          return Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF151515),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(8),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 64,
                                  height: 64,
                                  child: v.coverImageUrl == null
                                      ? Container(
                                          color: const Color(0xFF232323),
                                          child: const Icon(
                                            Icons.image_not_supported,
                                            color: Colors.white24,
                                          ),
                                        )
                                      : Image.network(
                                          v.coverImageUrl!,
                                          fit: BoxFit.cover,
                                        ),
                                ),
                              ),
                              title: Text(
                                v.animeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white),
                              ),
                              subtitle: Text(
                                '${v.themeLabel} · ${v.season ?? '-'} ${v.year ?? ''}',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              trailing: const Icon(
                                Icons.play_circle_outline,
                                color: Colors.white70,
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.white24),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFFF8FBC)),
      ),
    );
  }
}
