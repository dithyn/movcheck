import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:movcheck/api.dart';
import 'package:movcheck/Screens/genre_results_page.dart';
import 'package:movcheck/providers/theme_provider.dart';
import 'package:provider/provider.dart';

// Genre accent colours — these pair nicely with any accent palette
final List<List<Color>> _genrePairs = [
  [const Color(0xFF141E30), const Color(0xFF243B55)],
  [const Color(0xFF4A0060), const Color(0xFF8E0E00)],
  [const Color(0xFF003D6B), const Color(0xFF006A6A)],
  [const Color(0xFF1A1A2E), const Color(0xFF16213E)],
  [const Color(0xFF3D0050), const Color(0xFF190A3A)],
  [const Color(0xFF003C20), const Color(0xFF1A5C00)],
  [const Color(0xFF6B0000), const Color(0xFF3A0A00)],
  [const Color(0xFF00204A), const Color(0xFF005C97)],
];

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  final Api api = Api();
  bool _isLoading = true;
  List _genres = [];
  late List<List<Color>> _shuffledPairs;

  @override
  void initState() {
    super.initState();
    _fetchGenres();
  }

  Future<void> _fetchGenres() async {
    try {
      final data = await api.getMovieGenres();
      if (mounted) {
        final pairs = List<List<Color>>.from(_genrePairs)..shuffle(Random());
        setState(() {
          _genres = data['genres'];
          _shuffledPairs = pairs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.watch<ThemeProvider>().accent;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 100.0,
            pinned: true,
            backgroundColor: Colors.transparent,
            flexibleSpace: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.3)
                        : Colors.white.withValues(alpha: 0.55),
                  ),
                  child: FlexibleSpaceBar(
                    titlePadding:
                        const EdgeInsets.only(left: 20, bottom: 16),
                    title: Text(
                      'Categories',
                      style: TextStyle(
                        fontFamily: 'ClashDisplay',
                        fontWeight: FontWeight.w700,
                        fontSize: 32,
                        color: isDark ? const Color(0xFFECECF8) : const Color(0xFF1A1A2E),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _isLoading
              ? SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: accent.primary),
                  ),
                )
              : SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final genre = _genres[index];
                        final pair = _shuffledPairs[
                            index % _shuffledPairs.length];
                        return _GlassGenreCard(
                          genre: genre,
                          colorPair: pair,
                          accent: accent,
                        );
                      },
                      childCount: _genres.length,
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _GlassGenreCard extends StatefulWidget {
  final Map<String, dynamic> genre;
  final List<Color> colorPair;
  final dynamic accent;

  const _GlassGenreCard({
    required this.genre,
    required this.colorPair,
    required this.accent,
  });

  @override
  State<_GlassGenreCard> createState() => _GlassGenreCardState();
}

class _GlassGenreCardState extends State<_GlassGenreCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => GenreResultsPage(
              genreId: widget.genre['id'],
              genreName: widget.genre['name'],
            ),
          ),
        );
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: widget.colorPair,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Frosted glass label band at bottom
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(20),
                      ),
                      child: BackdropFilter(
                        filter:
                            ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.55),
                              ],
                            ),
                          ),
                          child: Center(
                            child: Text(
                              widget.genre['name'],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: Colors.white,
                                fontFamily: 'ClashDisplay',
                                shadows: [
                                  Shadow(
                                    color: Colors.black54,
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Top-right accent dot
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.accent.primary.withValues(alpha: 0.85),
                        boxShadow: [
                          BoxShadow(
                            color: widget.accent.glow.withValues(alpha: 0.6),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
