import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:movcheck/Screens/MovieDetailsPage.dart';
import 'package:movcheck/providers/theme_provider.dart';
import 'package:movcheck/providers/wishlist_provider.dart';
import 'package:provider/provider.dart';

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  bool _isSelectionMode = false;
  final Set<int> _selectedMovieIds = {};

  void _onLongPress(int movieId) {
    setState(() {
      _isSelectionMode = true;
      _selectedMovieIds.add(movieId);
    });
  }

  void _onTap(int movieId) {
    if (_isSelectionMode) {
      setState(() {
        if (_selectedMovieIds.contains(movieId)) {
          _selectedMovieIds.remove(movieId);
        } else {
          _selectedMovieIds.add(movieId);
        }
        if (_selectedMovieIds.isEmpty) _isSelectionMode = false;
      });
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MovieDetailsPage(movieId: movieId),
        ),
      );
    }
  }

  void _cancelSelection() {
    setState(() {
      _isSelectionMode = false;
      _selectedMovieIds.clear();
    });
  }

  void _deleteSelected() {
    final provider = Provider.of<WishlistProvider>(context, listen: false);
    for (int id in _selectedMovieIds) {
      provider.removeFromWishlist(id);
    }
    _cancelSelection();
  }

  @override
  Widget build(BuildContext context) {
    final wishlistProvider = Provider.of<WishlistProvider>(context);
    final wishlist = wishlistProvider.wishlist;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.watch<ThemeProvider>().accent;

    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // ── Glass App Bar ──────────────────────────────────────────────
              SliverAppBar(
                expandedHeight: 100.0,
                pinned: true,
                backgroundColor: Colors.transparent,
                leading: _isSelectionMode
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: _cancelSelection,
                      )
                    : null,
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
                          _isSelectionMode
                              ? '${_selectedMovieIds.length} selected'
                              : 'Watchlist',
                          style: TextStyle(
                            fontFamily: 'ClashDisplay',
                            fontWeight: FontWeight.w700,
                            fontSize: 34,
                            color: isDark ? const Color(0xFFECECF8) : const Color(0xFF1A1A2E),
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // ── Content ────────────────────────────────────────────────────
              wishlist.isEmpty
                  ? SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.favorite_outline_rounded,
                              size: 64,
                              color: accent.primary.withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Your watchlist is empty.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context).hintColor,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : SliverPadding(
                      padding:
                          const EdgeInsets.fromLTRB(16, 16, 16, 110),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 2.2 / 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 12,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final movie = wishlist[index];
                            final isSelected = _selectedMovieIds
                                .contains(movie['id']);
                            return _WishlistItem(
                              movie: movie,
                              isSelected: isSelected,
                              accent: accent,
                              onTap: () => _onTap(movie['id']),
                              onLongPress: () =>
                                  _onLongPress(movie['id']),
                            );
                          },
                          childCount: wishlist.length,
                        ),
                      ),
                    ),
            ],
          ),

          // ── Glass Delete FAB ───────────────────────────────────────────────
          AnimatedOpacity(
            opacity: _isSelectionMode ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: AnimatedSlide(
              offset:
                  _isSelectionMode ? Offset.zero : const Offset(0, 0.3),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              child: Align(
                alignment: const Alignment(0.75, 0.80),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: GestureDetector(
                      onTap: _deleteSelected,
                      child: Container(
                        height: 54,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 0),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          color: Theme.of(context)
                              .colorScheme
                              .error
                              .withValues(alpha: 0.85),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context)
                                  .colorScheme
                                  .error
                                  .withValues(alpha: 0.4),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete_outline_rounded,
                                color: Colors.white, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Delete',
                              style: TextStyle(
                                fontFamily: 'ClashDisplay',
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WishlistItem extends StatelessWidget {
  final Map<String, dynamic> movie;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final dynamic accent;

  const _WishlistItem({
    required this.movie,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedScale(
        scale: isSelected ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                'https://image.tmdb.org/t/p/w500${movie['poster_path']}',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Center(
                    child: Icon(
                      Icons.movie_creation_outlined,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ),
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: isSelected ? 1.0 : 0.0,
                child: Container(
                  decoration: BoxDecoration(
                    color: accent.primary.withValues(alpha: 0.55),
                    border: Border.all(
                      color: accent.primary,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 44,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
