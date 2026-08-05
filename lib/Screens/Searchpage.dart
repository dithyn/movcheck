import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:movcheck/api.dart';
import 'package:movcheck/Screens/Homescreen.dart';
import 'package:movcheck/Screens/moviedetailspage.dart';
import 'package:movcheck/providers/theme_provider.dart';
import 'package:movcheck/widgets/glass_text_field.dart';
import 'package:provider/provider.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final Api api = Api();
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;
  List _results = [];
  bool _hasSearched = false;

  int? _selectedYear;
  String? _selectedSortBy = 'popularity.desc';
  int? _selectedGenreId;
  String? _selectedGenreName;
  List _genres = [];

  final List<int> _years = List.generate(
    50,
    (index) => DateTime.now().year - index,
  );

  final Map<String, String> _sortByOptions = {
    'popularity.desc': 'Popularity',
    'release_date.desc': 'Newest',
    'vote_average.desc': 'Top Rated',
  };

  @override
  void initState() {
    super.initState();
    _fetchGenres();
  }

  Future<void> _fetchGenres() async {
    try {
      final data = await api.getMovieGenres();
      if (mounted) {
        setState(() => _genres = data['genres']);
      }
    } catch (e) {
      debugPrint('Failed to fetch genres: $e');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchResults({String? query}) async {
    final searchTerms = query ?? _searchController.text.trim();
    if (searchTerms.isEmpty && _selectedYear == null && _selectedGenreId == null) {
      setState(() {
        _results = [];
        _hasSearched = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _hasSearched = true;
    });

    try {
      Map<String, dynamic> data;
      if (searchTerms.isNotEmpty) {
        data = await api.searchMovies(searchTerms);
      } else {
        data = await api.discoverMovies(
          year: _selectedYear,
          sortBy: _selectedSortBy,
          genreId: _selectedGenreId,
        );
      }

      if (!mounted) return;
      setState(() {
        _results = data['results'] ?? [];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to fetch results. Please check your connection.';
        _isLoading = false;
      });
    }
  }

  void _clearAllFilters() {
    setState(() {
      _searchController.clear();
      _selectedYear = null;
      _selectedGenreId = null;
      _selectedGenreName = null;
      _selectedSortBy = 'popularity.desc';
      _results = [];
      _hasSearched = false;
    });
  }

  void _showYearPicker() async {
    final selectedYear = await showDialog<int>(
      context: context,
      builder: (context) => _GlassPickerDialog<int>(
        items: _years,
        initialValue: _selectedYear,
        title: 'Select Release Year',
        itemToString: (item) => item.toString(),
      ),
    );
    if (selectedYear != null) {
      setState(() => _selectedYear = selectedYear);
      _fetchResults();
    }
  }

  void _showGenrePicker() async {
    if (_genres.isEmpty) return;

    final selectedGenre = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _GlassPickerDialog<Map<String, dynamic>>(
        items: _genres.cast<Map<String, dynamic>>(),
        initialValue: _genres.firstWhere(
          (g) => g['id'] == _selectedGenreId,
          orElse: () => null,
        ),
        title: 'Select Genre',
        itemToString: (item) => item['name'] ?? '',
      ),
    );
    if (selectedGenre != null) {
      setState(() {
        _selectedGenreId = selectedGenre['id'];
        _selectedGenreName = selectedGenre['name'];
      });
      _fetchResults();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.watch<ThemeProvider>().accent;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Organized Header Section ───────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Search & Discover',
                        style: TextStyle(
                          fontFamily: 'ClashDisplay',
                          fontWeight: FontWeight.w700,
                          fontSize: 26,
                          color: isDark
                              ? const Color(0xFFECECF8)
                              : const Color(0xFF1A1A2E),
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (_hasSearched || _selectedGenreId != null || _selectedYear != null)
                        TextButton.icon(
                          onPressed: _clearAllFilters,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Reset', style: TextStyle(fontSize: 13)),
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(context).hintColor,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // ── Search Input Field ────────────────────────────────────
                  GlassTextField(
                    controller: _searchController,
                    hintText: 'Search movies by title...',
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: accent.primary,
                      size: 20,
                    ),
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _searchController,
                      builder: (context, value, child) {
                        if (value.text.isEmpty) return const SizedBox.shrink();
                        return IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            _fetchResults(query: '');
                          },
                        );
                      },
                    ),
                    onSubmitted: (query) => _fetchResults(query: query),
                  ),
                ],
              ),
            ),

            // ── Filter Controls Row ─────────────────────────────────────────
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  // Genre Pill
                  _FilterSelectorChip(
                    label: _selectedGenreName ?? 'Genre',
                    icon: Icons.movie_filter_outlined,
                    isActive: _selectedGenreId != null,
                    onTap: _showGenrePicker,
                    onClear: _selectedGenreId != null
                        ? () {
                            setState(() {
                              _selectedGenreId = null;
                              _selectedGenreName = null;
                            });
                            _fetchResults();
                          }
                        : null,
                  ),
                  const SizedBox(width: 8),

                  // Year Pill
                  _FilterSelectorChip(
                    label: _selectedYear != null
                        ? 'Year: $_selectedYear'
                        : 'Year',
                    icon: Icons.calendar_today_outlined,
                    isActive: _selectedYear != null,
                    onTap: _showYearPicker,
                    onClear: _selectedYear != null
                        ? () {
                            setState(() => _selectedYear = null);
                            _fetchResults();
                          }
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 1,
                    height: 24,
                    color: Theme.of(context).dividerColor,
                  ),
                  const SizedBox(width: 12),

                  // Sort Option Chips
                  ..._sortByOptions.entries.map((e) {
                    final isSelected = _selectedSortBy == e.key;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedSortBy = e.key);
                            _fetchResults();
                          }
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Main Content / Grid Area ─────────────────────────────────────
            Expanded(
              child: _buildResultsContent(context, isDark, accent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsContent(
    BuildContext context,
    bool isDark,
    dynamic accent,
  ) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: accent.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 48,
              color: Theme.of(context).hintColor.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _fetchResults(),
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (!_hasSearched) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.search_rounded,
                  size: 36,
                  color: accent.primary.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Explore Movies & Series',
                style: TextStyle(
                  fontFamily: 'ClashDisplay',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFFECECF8)
                      : const Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Type a title above or filter by genre and year to find great cinema.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      height: 1.4,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.movie_filter_outlined,
              size: 54,
              color: Theme.of(context).hintColor.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 14),
            Text(
              'No movies match your criteria',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Try clearing filters or checking your search terms',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Results Count Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Text(
            '${_results.length} Results',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
          ),
        ),
        // Grid View
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.64,
              crossAxisSpacing: 12,
              mainAxisSpacing: 16,
            ),
            itemCount: _results.length,
            itemBuilder: (context, index) {
              final movie = _results[index];
              final voteAverage = (movie['vote_average'] as num?)?.toDouble();
              return _SearchMovieCard(
                movie: movie,
                voteAverage: voteAverage,
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Organized Filter Selector Chip ───────────────────────────────────────────
class _FilterSelectorChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _FilterSelectorChip({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.watch<ThemeProvider>().accent;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.only(
          left: 12,
          right: onClear != null ? 6 : 12,
          top: 6,
          bottom: 6,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: isActive
              ? accent.primary.withValues(alpha: 0.14)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.07)
                  : Colors.white),
          border: Border.all(
            color: isActive
                ? accent.primary.withValues(alpha: 0.35)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.08)),
            width: isActive ? 1.5 : 1,
          ),
          boxShadow: isDark || isActive
              ? []
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isActive ? accent.primary : Theme.of(context).hintColor,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Product',
                fontSize: 13,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                color: isActive
                    ? accent.primary
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
            if (onClear != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onClear,
                child: Padding(
                  padding: const EdgeInsets.all(2.0),
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: accent.primary,
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: Theme.of(context).hintColor,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Organized Search Movie Card ──────────────────────────────────────────────
class _SearchMovieCard extends StatelessWidget {
  final Map<String, dynamic> movie;
  final double? voteAverage;

  const _SearchMovieCard({
    required this.movie,
    this.voteAverage,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = movie['title'] ?? movie['name'] ?? 'Untitled';
    final releaseDate = movie['release_date'] ?? movie['first_air_date'] ?? '';
    final year = releaseDate.length >= 4 ? releaseDate.substring(0, 4) : '';

    return GestureDetector(
      onTap: () {
        final contentId = movie['id'];
        if (contentId != null && contentId != -1) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MovieDetailsPage(movieId: contentId),
            ),
          );
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Poster Container with subtle shadow & rating tag
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MoviePoster(
                      contentId: movie['id'] ?? -1,
                      posterPath: movie['poster_path'],
                      contentType: ContentType.movie,
                      quality: ImageQuality.standard,
                    ),
                    // Rating Badge Top-Right
                    if (voteAverage != null && voteAverage! > 0)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.15),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 13,
                                    color: Color(0xFFFFC107),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    voteAverage!.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontFamily: 'Product',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Movie Title
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
          ),

          // Release Year / Subtitle
          if (year.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              year,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Glass Picker Dialog ──────────────────────────────────────────────────────
class _GlassPickerDialog<T> extends StatefulWidget {
  final List<T> items;
  final T? initialValue;
  final String title;
  final String Function(T) itemToString;

  const _GlassPickerDialog({
    required this.items,
    this.initialValue,
    required this.title,
    required this.itemToString,
  });

  @override
  State<_GlassPickerDialog<T>> createState() => _GlassPickerDialogState<T>();
}

class _GlassPickerDialogState<T> extends State<_GlassPickerDialog<T>> {
  late PageController _pageController;
  late T _selectedValue;

  @override
  void initState() {
    super.initState();
    int initialIndex = 0;
    if (widget.initialValue != null) {
      initialIndex = widget.items.indexOf(widget.initialValue as T);
      if (initialIndex == -1) initialIndex = 0;
    }
    _selectedValue = widget.items[initialIndex];
    _pageController = PageController(
      initialPage: initialIndex,
      viewportFraction: 1,
    );
    _pageController.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => setState(() {}));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.read<ThemeProvider>().accent;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: 310,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF161728).withValues(alpha: 0.90)
                  : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.06),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  widget.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    scrollDirection: Axis.vertical,
                    itemCount: widget.items.length,
                    onPageChanged: (index) {
                      _selectedValue = widget.items[index];
                    },
                    itemBuilder: (context, index) {
                      double scale = 1.0;
                      double opacity = 1.0;
                      if (_pageController.position.haveDimensions) {
                        double page = _pageController.page ?? 0.0;
                        double diff = (page - index).abs();
                        scale = (1 - diff * 0.4).clamp(0.6, 1.0);
                        opacity = (1 - diff * 0.6).clamp(0.3, 1.0);
                      }
                      return Opacity(
                        opacity: opacity,
                        child: Transform.scale(
                          scale: scale,
                          child: Center(
                            child: Text(
                              widget.itemToString(widget.items[index]),
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .displaySmall
                                  ?.copyWith(
                                    fontSize:
                                        widget.items[index] is int ? 44 : 26,
                                  ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: Theme.of(context).hintColor),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () =>
                          Navigator.pop(context, _selectedValue),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Select'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
