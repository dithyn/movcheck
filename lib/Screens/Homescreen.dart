import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:movcheck/api.dart';
import 'package:movcheck/Screens/moviedetailspage.dart';
import 'package:movcheck/Screens/series_details_page.dart';
import 'package:movcheck/providers/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

enum ImageQuality { standard, original }
enum ContentType { movie, tv }

// ─── Shimmer Skeleton ─────────────────────────────────────────────────────────
class _ShimmerBox extends StatefulWidget {
  final double? height;
  final double? width;
  final double borderRadius;

  const _ShimmerBox({this.height, this.width, this.borderRadius = 16});

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _anim = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.black.withValues(alpha: 0.06);
    final highlight = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.10);

    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        height: widget.height ?? double.infinity,
        width: widget.width ?? double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [base, highlight, base],
            stops: [
              (_anim.value - 0.5).clamp(0.0, 1.0),
              _anim.value.clamp(0.0, 1.0),
              (_anim.value + 0.5).clamp(0.0, 1.0),
            ],
          ),
        ),
      ),
    );
  }
}

class Skeleton extends StatelessWidget {
  final double? height;
  final double? width;
  final double borderRadius;

  const Skeleton({super.key, this.height, this.width, this.borderRadius = 16});

  @override
  Widget build(BuildContext context) {
    return _ShimmerBox(
      height: height,
      width: width,
      borderRadius: borderRadius,
    );
  }
}

class HomeScreenSkeleton extends StatelessWidget {
  const HomeScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 140, height: 24, child: _ShimmerBox()),
                      SizedBox(height: 6),
                      SizedBox(width: 200, height: 14, child: _ShimmerBox()),
                    ],
                  ),
                  SizedBox(width: 42, height: 42, child: _ShimmerBox(borderRadius: 21)),
                ],
              ),
              const SizedBox(height: 24),
              const SizedBox(
                width: double.infinity,
                height: 220,
                child: _ShimmerBox(borderRadius: 24),
              ),
              const SizedBox(height: 28),
              const SizedBox(width: 150, height: 20, child: _ShimmerBox()),
              const SizedBox(height: 14),
              Row(
                children: List.generate(
                  3,
                  (index) => const Padding(
                    padding: EdgeInsets.only(right: 12.0),
                    child: SizedBox(
                      width: 115,
                      height: 170,
                      child: _ShimmerBox(borderRadius: 16),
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

// ─── HomeScreen ───────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Api api = Api();
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _trendingMovies = [];
  List<Map<String, dynamic>> _topRatedMovies = [];
  List<Map<String, dynamic>> _upcomingMovies = [];
  List<Map<String, dynamic>> _nowPlayingMovies = [];
  List<Map<String, dynamic>> _popularMovies = [];
  List<Map<String, dynamic>> _trendingSeries = [];
  late PageController _bannerController;

  @override
  void initState() {
    super.initState();
    _bannerController = PageController();
    _fetchAllContent();
  }

  @override
  void dispose() {
    _bannerController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _parseList(dynamic data) {
    if (data is Map && data['results'] is List) {
      return (data['results'] as List)
          .whereType<Map<String, dynamic>>()
          .toList();
    }
    return [];
  }

  Future<void> _fetchAllContent() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait([
        api.getTrendingMovies(),
        api.getTopRatedMovies(),
        api.getUpcomingMovies(),
        api.getNowPlayingMovies(),
        api.getPopularMovies(),
        api.getTrendingTvSeries(),
      ]);
      if (!mounted) return;
      setState(() {
        _trendingMovies = _parseList(results[0]);
        _topRatedMovies = _parseList(results[1]);
        _upcomingMovies = _parseList(results[2]);
        _nowPlayingMovies = _parseList(results[3]);
        _popularMovies = _parseList(results[4]);
        _trendingSeries = _parseList(results[5]);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load content. Please check your connection.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const HomeScreenSkeleton();

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 54,
                color: Theme.of(context).hintColor,
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _fetchAllContent,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? 'Alex';
    final bannerItems = _trendingMovies.take(5).toList();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Header Section (Greeting + Avatar) ───────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: _buildUserHeader(displayName, user),
            ),
          ),

          // ── Featured Banner Card Carousel ────────────────────────────────
          if (bannerItems.isNotEmpty)
            SliverToBoxAdapter(
              child: Column(
                children: [
                  SizedBox(
                    height: 240,
                    child: PageView.builder(
                      controller: _bannerController,
                      itemCount: bannerItems.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20.0),
                          child: _FeaturedBannerCard(movie: bannerItems[index]),
                        );
                      },
                    ),
                  ),
                  if (bannerItems.length > 1) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: SmoothPageIndicator(
                        controller: _bannerController,
                        count: bannerItems.length,
                        effect: ExpandingDotsEffect(
                          dotHeight: 5,
                          dotWidth: 14,
                          spacing: 4,
                          activeDotColor:
                              context.watch<ThemeProvider>().accent.primary,
                          dotColor: Theme.of(context)
                              .hintColor
                              .withValues(alpha: 0.3),
                          expansionFactor: 2.2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

          if (bannerItems.isNotEmpty)
            const SliverToBoxAdapter(child: SizedBox(height: 28)),

          // ── Ongoing / Now Playing Movies Section ──────────────────────────
          if (_nowPlayingMovies.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildSectionRow(
                title: 'Ongoing Movies',
                items: _nowPlayingMovies,
                contentType: ContentType.movie,
              ),
            ),

          if (_nowPlayingMovies.isNotEmpty)
            const SliverToBoxAdapter(child: SizedBox(height: 28)),

          // ── Upcoming Movies Section ───────────────────────────────────────
          if (_upcomingMovies.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildSectionRow(
                title: 'Upcoming Movies',
                items: _upcomingMovies,
                contentType: ContentType.movie,
              ),
            ),

          if (_upcomingMovies.isNotEmpty)
            const SliverToBoxAdapter(child: SizedBox(height: 28)),

          // ── Top Rated Movies Section ─────────────────────────────────────
          if (_topRatedMovies.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildSectionRow(
                title: 'Top Rated',
                items: _topRatedMovies,
                contentType: ContentType.movie,
              ),
            ),

          if (_topRatedMovies.isNotEmpty)
            const SliverToBoxAdapter(child: SizedBox(height: 28)),

          // ── Trending TV Series Section ────────────────────────────────────
          if (_trendingSeries.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildSectionRow(
                title: 'Trending Series',
                items: _trendingSeries,
                contentType: ContentType.tv,
              ),
            ),

          if (_trendingSeries.isNotEmpty)
            const SliverToBoxAdapter(child: SizedBox(height: 28)),

          // ── Popular Movies Section ────────────────────────────────────────
          if (_popularMovies.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildSectionRow(
                title: 'Popular Movies',
                items: _popularMovies,
                contentType: ContentType.movie,
              ),
            ),

          const SliverPadding(padding: EdgeInsets.only(bottom: 110.0)),
        ],
      ),
    );
  }

  // ── Header Widget (Greeting + Notification Bell + Avatar) ──────────────────
  Widget _buildUserHeader(String displayName, User? user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.watch<ThemeProvider>().accent;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, $displayName',
                style: TextStyle(
                  fontFamily: 'ClashDisplay',
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                  color: isDark
                      ? const Color(0xFFECECF8)
                      : const Color(0xFF1A1A2E),
                  letterSpacing: -0.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'What would you like to watch today?',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      color: Theme.of(context).hintColor,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Actions: Bell + Avatar
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Notification Bell
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.white,
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : Colors.black.withValues(alpha: 0.06),
                ),
                boxShadow: isDark
                    ? []
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Icon(
                Icons.notifications_outlined,
                size: 20,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 8),

            // Profile Avatar Ring
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [accent.primary, accent.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.primary.withValues(alpha: 0.25),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  displayName.isNotEmpty ? displayName[0].toUpperCase() : 'A',
                  style: const TextStyle(
                    fontFamily: 'ClashDisplay',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Horizontal Movie Section Row (Title + See All + Cards) ───────────────
  Widget _buildSectionRow({
    required String title,
    required List<Map<String, dynamic>> items,
    required ContentType contentType,
  }) {
    final accent = context.watch<ThemeProvider>().accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'ClashDisplay',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              GestureDetector(
                onTap: () {},
                child: Text(
                  'See All',
                  style: TextStyle(
                    fontFamily: 'Product',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: accent.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 215,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemBuilder: (context, index) {
              final item = items[index];
              final itemTitle = contentType == ContentType.tv
                  ? item['name']
                  : item['title'];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: SizedBox(
                  width: 125,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: MoviePoster(
                              contentId: item['id'] is num ? item['id'] : -1,
                              posterPath: item['poster_path'],
                              contentType: contentType,
                              quality: ImageQuality.standard,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        itemTitle?.toString() ?? 'Untitled',
                        style: TextStyle(
                          fontFamily: 'Product',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Featured Banner Card (Redesigned matching screenshot) ───────────────────
class _FeaturedBannerCard extends StatelessWidget {
  final Map<String, dynamic> movie;

  const _FeaturedBannerCard({required this.movie});

  @override
  Widget build(BuildContext context) {
    final accent = context.watch<ThemeProvider>().accent;
    final title = (movie['title'] ?? movie['name'] ?? 'Featured Movie').toString();
    final posterPath = movie['backdrop_path'] ?? movie['poster_path'];
    final voteAverage = (movie['vote_average'] is num)
        ? (movie['vote_average'] as num).toDouble()
        : 7.8;
    final imageUrl = posterPath != null
        ? 'https://image.tmdb.org/t/p/w780$posterPath'
        : null;

    return GestureDetector(
      onTap: () {
        if (movie['id'] != null && movie['id'] is num) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MovieDetailsPage(movieId: (movie['id'] as num).toInt()),
            ),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Backdrop Image
              imageUrl != null
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey.shade900,
                      ),
                    )
                  : Container(color: Colors.grey.shade900),

              // Gradient Overlay for Readability
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.88),
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.65),
                    ],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
              ),

              // Top Badges
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top Choice Badge
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Text(
                            'Featured',
                            style: TextStyle(
                              fontFamily: 'Product',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Age Rating Badge
                    const Text(
                      '18+',
                      style: TextStyle(
                        fontFamily: 'Product',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom Overlay Details & Actions
              Positioned(
                bottom: 14,
                left: 16,
                right: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Title
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'ClashDisplay',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Sub Meta (Duration & Rating)
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 13,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          '2h 13min',
                          style: TextStyle(
                            fontFamily: 'Product',
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: Color(0xFFFFC107),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          voteAverage.toStringAsFixed(1),
                          style: const TextStyle(
                            fontFamily: 'Product',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Dual Action Buttons (Watch Trailer + Book Ticket / Details)
                    Row(
                      children: [
                        // Watch Trailer Glass Button
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Container(
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 8),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.play_arrow_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Watch Trailer',
                                          style: TextStyle(
                                            fontFamily: 'Product',
                                            fontSize: 12,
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
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Book Ticket / View Details Primary Accent Button
                        Expanded(
                          child: Container(
                            height: 38,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: LinearGradient(
                                colors: [accent.primary, accent.secondary],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.primary.withValues(alpha: 0.35),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Center(
                                  child: Text(
                                    'Book Ticket',
                                    style: TextStyle(
                                      fontFamily: 'ClashDisplay',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── MoviePoster ──────────────────────────────────────────────────────────────
class MoviePoster extends StatelessWidget {
  final int contentId;
  final String? posterPath;
  final String? title;
  final ContentType contentType;
  final ImageQuality quality;
  final VoidCallback? onTap;

  const MoviePoster({
    super.key,
    required this.contentId,
    required this.posterPath,
    this.title,
    required this.contentType,
    this.quality = ImageQuality.standard,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final imageSize = quality == ImageQuality.original ? 'original' : 'w500';
    final imageUrlBase = 'https://image.tmdb.org/t/p/$imageSize';
    final imageUrl = posterPath != null ? '$imageUrlBase$posterPath' : null;

    final imageWidget = SizedBox.expand(
      child: imageUrl != null
          ? Image.network(
              imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) =>
                  loadingProgress == null
                      ? child
                      : const Skeleton(borderRadius: 16),
              errorBuilder: (context, error, stackTrace) => Container(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Center(
                  child: Icon(
                    Icons.movie_creation_outlined,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ),
            )
          : Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Center(
                child: Icon(
                  Icons.movie_creation_outlined,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ),
    );

    void defaultOnTap() {
      if (contentId != -1) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => contentType == ContentType.movie
                ? MovieDetailsPage(movieId: contentId)
                : SeriesDetailsPage(seriesId: contentId),
          ),
        );
      }
    }

    return GestureDetector(
      onTap: onTap ?? defaultOnTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: imageWidget,
      ),
    );
  }
}
