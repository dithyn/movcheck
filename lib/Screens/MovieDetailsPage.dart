import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:movcheck/api.dart';
import 'package:movcheck/Screens/Homescreen.dart';
import 'package:movcheck/Screens/persondetailspage.dart';
import 'package:movcheck/providers/wishlist_provider.dart';
import 'package:movcheck/providers/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:movcheck/Screens/download_sheet.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

// ─── Skeleton Loading View ───────────────────────────────────────────────────
class MovieDetailsPageSkeleton extends StatelessWidget {
  const MovieDetailsPageSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: NeverScrollableScrollPhysics(),
          child: Column(
            children: [
              Skeleton(height: 360, width: double.infinity, borderRadius: 0),
              SizedBox(height: 24),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Skeleton(height: 40, width: 80),
                        Skeleton(height: 40, width: 80),
                        Skeleton(height: 40, width: 80),
                      ],
                    ),
                    SizedBox(height: 24),
                    Skeleton(height: 28, width: 200),
                    SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Skeleton(height: 28, width: 70, borderRadius: 14),
                        SizedBox(width: 8),
                        Skeleton(height: 28, width: 70, borderRadius: 14),
                      ],
                    ),
                    SizedBox(height: 24),
                    Skeleton(height: 60, width: double.infinity, borderRadius: 30),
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

// ─── MovieDetailsPage ────────────────────────────────────────────────────────
class MovieDetailsPage extends StatefulWidget {
  final int movieId;
  const MovieDetailsPage({super.key, required this.movieId});

  @override
  State<MovieDetailsPage> createState() => _MovieDetailsPageState();
}

class _MovieDetailsPageState extends State<MovieDetailsPage> {
  final Api api = Api();
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _movieDetails;
  List _movieCast = [];
  Map<String, dynamic>? _watchProviders;
  Map<String, dynamic>? _externalRatings;
  String? _guestSessionId;
  bool _hasRated = false;

  // Inline Trailer Player States
  YoutubePlayerController? _youtubeController;
  bool _isPlayingTrailer = false;
  bool _isTrailerLoading = false;

  static const Map<String, String> providerSearchUrls = {
    'Netflix': 'https://www.netflix.com/search?q=',
    'Amazon Prime Video': 'https://www.primevideo.com/search/ref=atv_nb_sr?phrase=',
    'Hotstar': 'https://www.hotstar.com/in/search?q=',
  };

  @override
  void initState() {
    super.initState();
    _initializePage();
  }

  @override
  void deactivate() {
    _youtubeController?.pause();
    super.deactivate();
  }

  @override
  void dispose() {
    _youtubeController?.dispose();
    super.dispose();
  }

  Future<void> _initializePage() async {
    await _fetchMovieDetails();
    _guestSessionId = await api.createGuestSession();
    _loadRatingStatus();
  }

  Future<void> _loadRatingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _hasRated = prefs.getBool('rated_${widget.movieId}') ?? false;
    });
  }

  Future<void> _saveRatingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('rated_${widget.movieId}', true);
  }

  Future<void> _fetchMovieDetails() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait([
        api.getMovieDetails(widget.movieId),
        api.getMovieCredits(widget.movieId),
        api.getWatchProviders(widget.movieId),
      ]);

      if (!mounted) return;

      _movieDetails = results[0];
      _movieCast = results[1]['cast'] ?? [];
      _watchProviders = results[2]['results'];

      final imdbId = _movieDetails?['external_ids']?['imdb_id'];
      if (imdbId != null) {
        try {
          _externalRatings = await api.getRatingsFromOMDb(imdbId);
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load movie details.';
        _isLoading = false;
      });
    }
  }

  Future<void> _playTrailer() async {
    if (_isPlayingTrailer && _youtubeController != null) {
      _youtubeController!.play();
      return;
    }

    setState(() {
      _isTrailerLoading = true;
    });

    try {
      final videoData = await api.getMovieVideos(widget.movieId);
      final List results = videoData['results'] ?? [];

      final trailer = results.firstWhere(
        (v) =>
            v['site'] == 'YouTube' &&
            (v['type'] == 'Trailer' || v['type'] == 'Teaser'),
        orElse: () => results.firstWhere(
          (v) => v['site'] == 'YouTube',
          orElse: () => null,
        ),
      );

      if (trailer != null && trailer['key'] != null) {
        final videoId = trailer['key'] as String;
        if (_youtubeController == null) {
          _youtubeController = YoutubePlayerController(
            initialVideoId: videoId,
            flags: const YoutubePlayerFlags(
              autoPlay: true,
              mute: false,
              hideControls: false,
              controlsVisibleAtStart: true,
            ),
          );
        } else {
          _youtubeController!.load(videoId);
        }

        if (mounted) {
          setState(() {
            _isPlayingTrailer = true;
            _isTrailerLoading = false;
          });
        }
        return;
      }
    } catch (e) {
      debugPrint('Failed to fetch TMDB trailer: $e');
    }

    if (mounted) {
      setState(() {
        _isTrailerLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trailer video not available.')),
      );
    }
  }

  void _stopTrailer() {
    if (_youtubeController != null) {
      _youtubeController!.pause();
    }
    if (mounted) {
      setState(() {
        _isPlayingTrailer = false;
        _isTrailerLoading = false;
      });
    }
  }

  Future<void> _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url)) {
      debugPrint('Could not launch $urlString');
    }
  }

  void _showWatchProvidersSheet() {
    if (_watchProviders == null || !_watchProviders!.containsKey('IN')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No streaming options found for this region.')),
      );
      return;
    }
    final indianProviders = _watchProviders!['IN'];
    final link = indianProviders['link'];
    final Map<int, dynamic> uniqueProviders = {};
    if (indianProviders.containsKey('flatrate')) {
      for (var p in indianProviders['flatrate']) {
        uniqueProviders[p['provider_id']] = p;
      }
    }
    if (indianProviders.containsKey('rent')) {
      for (var p in indianProviders['rent']) {
        uniqueProviders[p['provider_id']] = p;
      }
    }
    if (indianProviders.containsKey('buy')) {
      for (var p in indianProviders['buy']) {
        uniqueProviders[p['provider_id']] = p;
      }
    }
    final allStreamingServices = uniqueProviders.values.toList();
    if (allStreamingServices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No streaming options found for this region.')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF161728) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Available on',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'ClashDisplay',
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: allStreamingServices.length,
                  itemBuilder: (context, index) {
                    final provider = allStreamingServices[index];
                    return _buildProviderButton(provider, link);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProviderButton(dynamic provider, String? defaultLink) {
    final providerName = provider['provider_name'] as String;
    final logoPath = provider['logo_path'] as String?;
    final logoUrl = 'https://image.tmdb.org/t/p/original$logoPath';
    final searchUrl = providerSearchUrls[providerName];

    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(logoUrl, width: 40, height: 40, fit: BoxFit.cover),
      ),
      title: Text(providerName, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      onTap: () {
        Navigator.pop(context);
        if (searchUrl != null && _movieDetails?['title'] != null) {
          _launchURL('$searchUrl${Uri.encodeComponent(_movieDetails!['title'])}');
        } else if (defaultLink != null) {
          _launchURL(defaultLink);
        }
      },
    );
  }

  void _showRatingDialog() {
    String? selectedReaction;
    final Map<String, double> reactions = {
      '😍': 10.0,
      '😃': 8.0,
      '😐': 6.0,
      '🙁': 4.0,
      '😡': 2.0,
    };

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Rate this Movie', textAlign: TextAlign.center),
              content: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: reactions.keys.map((emoji) {
                  bool isSelected = selectedReaction == emoji;
                  return GestureDetector(
                    onTap: () => setState(() => selectedReaction = emoji),
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 200),
                      scale: isSelected ? 1.25 : 1.0,
                      child: Text(emoji, style: const TextStyle(fontSize: 35)),
                    ),
                  );
                }).toList(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (_guestSessionId != null && selectedReaction != null) {
                      final rating = reactions[selectedReaction]!;
                      try {
                        await api.rateMovie(
                          _guestSessionId!,
                          widget.movieId,
                          rating,
                        );
                        await _saveRatingStatus();
                        if (mounted) {
                          setState(() => _hasRated = true);
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Rating submitted!')),
                          );
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Failed to submit rating.')),
                        );
                      }
                    }
                  },
                  child: const Text('Submit'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF0A0B14)
          : const Color(0xFFF2F3F8),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const MovieDetailsPageSkeleton();

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_errorMessage!),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchMovieDetails,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_movieDetails == null) {
      return const Center(child: Text('No movie details available.'));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.watch<ThemeProvider>().accent;

    final title = (_movieDetails!['title'] ?? 'Untitled').toString();
    final overview = (_movieDetails!['overview'] ?? '').toString();
    final runtimeMinutes = _movieDetails!['runtime'] as int?;
    final runtimeText = runtimeMinutes != null && runtimeMinutes > 0
        ? '${runtimeMinutes ~/ 60}h ${runtimeMinutes % 60}m'
        : 'N/A';
    final posterPath = _movieDetails!['poster_path'] ?? _movieDetails!['backdrop_path'];
    final imageUrl = posterPath != null
        ? 'https://image.tmdb.org/t/p/w780$posterPath'
        : null;

    final genres = (_movieDetails!['genres'] as List?) ?? [];

    return Stack(
      children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Top Backdrop Hero / Inline Trailer Section ────────────────
            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.50,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // INLINE YOUTUBE TRAILER PLAYER
                    if (_isPlayingTrailer && _youtubeController != null)
                      ClipRRect(
                        child: YoutubePlayer(
                          controller: _youtubeController!,
                          showVideoProgressIndicator: true,
                          progressIndicatorColor: accent.primary,
                          onEnded: (_) => _stopTrailer(),
                        ),
                      )
                    else ...[
                      // STANDBY BACKDROP POSTER IMAGE
                      imageUrl != null
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(color: Colors.black),
                            )
                          : Container(color: Colors.black),

                      // Dark Vignette Overlay
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.50),
                              Colors.black.withValues(alpha: 0.10),
                              isDark
                                  ? const Color(0xFF0A0B14)
                                  : const Color(0xFFF2F3F8),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.45, 1.0],
                          ),
                        ),
                      ),
                    ],

                    // Top Left Close / Back + Top Right Badge / Stop Button
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 10,
                      left: 20,
                      right: 20,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Back / Close Button
                          GestureDetector(
                            onTap: () {
                              if (_isPlayingTrailer) {
                                _stopTrailer();
                              } else {
                                Navigator.pop(context);
                              }
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.40),
                                    ),
                                  ),
                                  child: Icon(
                                    _isPlayingTrailer
                                        ? Icons.arrow_back_rounded
                                        : Icons.close_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Standby Duration Badge or Active Stop Button
                          if (_isPlayingTrailer)
                            GestureDetector(
                              onTap: _stopTrailer,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                      sigmaX: 10, sigmaY: 10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.stop_rounded,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Stop Trailer',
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
                            )
                          else
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(
                                    sigmaX: 10, sigmaY: 10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.20),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.white
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.access_time_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        runtimeText,
                                        style: const TextStyle(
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
                        ],
                      ),
                    ),

                    // Center Play Button (Standby State) or Loading Spinner
                    if (!_isPlayingTrailer)
                      Center(
                        child: _isTrailerLoading
                            ? CircularProgressIndicator(color: accent.primary)
                            : GestureDetector(
                                onTap: _playTrailer,
                                child: ClipOval(
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                        sigmaX: 10, sigmaY: 10),
                                    child: Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white
                                            .withValues(alpha: 0.28),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.55),
                                          width: 1.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.3),
                                            blurRadius: 16,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.play_arrow_rounded,
                                        color: Colors.white,
                                        size: 34,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                  ],
                ),
              ),
            ),

            // ── Main Details Sheet matching Reference Image ─────────────────
            SliverToBoxAdapter(
              child: Container(
                transform: Matrix4.translationValues(0, -24, 0),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F101C) : Colors.white,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 20,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── 3-Column Ratings Bar ──
                    _buildRatingsRow(isDark),

                    const SizedBox(height: 24),

                    // ── Movie Title (Centered) ──
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'ClashDisplay',
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                        letterSpacing: -0.5,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // ── Centered Capsule Genre Chips ──
                    if (genres.isNotEmpty)
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: genres.map((g) {
                          final genreName = g['name']?.toString() ?? '';
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : const Color(0xFFEEEFF5),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : Colors.black.withValues(alpha: 0.06),
                              ),
                            ),
                            child: Text(
                              genreName,
                              style: TextStyle(
                                fontFamily: 'Product',
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? const Color(0xFFCCCCCC)
                                    : const Color(0xFF555566),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                    const SizedBox(height: 24),

                    // ── Circular Cast Avatars Row ───────────────────────────
                    if (_movieCast.isNotEmpty) ...[
                      SizedBox(
                        height: 70,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _movieCast.take(8).length,
                          itemBuilder: (context, index) {
                            final actor = _movieCast[index];
                            final profilePath = actor['profile_path'];
                            final actorName = actor['name'] ?? '';
                            final avatarUrl = profilePath != null
                                ? 'https://image.tmdb.org/t/p/w185$profilePath'
                                : null;

                            return GestureDetector(
                              onTap: () {
                                if (actor['id'] != null) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PersonDetailsPage(
                                        personId: actor['id'],
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6.0,
                                ),
                                child: Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.15)
                                          : Colors.black.withValues(alpha: 0.08),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: avatarUrl != null
                                        ? Image.network(
                                            avatarUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                _avatarFallback(actorName),
                                          )
                                        : _avatarFallback(actorName),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // ── Synopsis Paragraph ────────────────────────────────
                    if (overview.isNotEmpty)
                      Text(
                        overview,
                        textAlign: TextAlign.left,
                        style: TextStyle(
                          fontFamily: 'Product',
                          fontSize: 14,
                          height: 1.6,
                          color: isDark
                              ? const Color(0xFFB0B0C8)
                              : const Color(0xFF555566),
                        ),
                      ),

                    const SizedBox(height: 24),

                    // ── Quick Download Option Card ──────────────────────────
                    GestureDetector(
                      onTap: () {
                        final imdbId =
                            _movieDetails?['external_ids']?['imdb_id'] as String?;
                        final releaseDate =
                            _movieDetails?['release_date'] as String? ?? '';
                        final year = releaseDate.length >= 4
                            ? int.tryParse(releaseDate.substring(0, 4)) ?? 0
                            : 0;
                        showDownloadSheet(
                          context: context,
                          imdbId: imdbId,
                          title: title,
                          releaseYear: year,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : const Color(0xFFF5F6FC),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.10)
                                : Colors.black.withValues(alpha: 0.06),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.download_rounded,
                                  color: accent.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Download Movie',
                                  style: TextStyle(
                                    fontFamily: 'Product',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF1A1A2E),
                                  ),
                                ),
                              ],
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: Theme.of(context).hintColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // ── Sticky Bottom Action Bar matching Reference ─────────────────────
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  (isDark ? const Color(0xFF0A0B14) : const Color(0xFFF2F3F8))
                      .withValues(alpha: 0.0),
                  (isDark ? const Color(0xFF0A0B14) : const Color(0xFFF2F3F8))
                      .withValues(alpha: 0.95),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.4],
              ),
            ),
            child: Row(
              children: [
                // Wishlist Heart Button
                Consumer<WishlistProvider>(
                  builder: (context, wishlistProvider, child) {
                    final isFavorite =
                        wishlistProvider.isFavorite(widget.movieId);
                    return GestureDetector(
                      onTap: () {
                        if (isFavorite) {
                          wishlistProvider.removeFromWishlist(widget.movieId);
                        } else {
                          wishlistProvider.addToWishlist(_movieDetails!);
                        }
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.10)
                              : Colors.white,
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.15)
                                : Colors.black.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Icon(
                          isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: isFavorite ? Colors.red : Theme.of(context).hintColor,
                          size: 22,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(width: 10),

                // Rate Star Button
                GestureDetector(
                  onTap: _hasRated ? null : _showRatingDialog,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.10)
                          : Colors.white,
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.15)
                            : Colors.black.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Icon(
                      _hasRated ? Icons.star_rounded : Icons.star_border_rounded,
                      color: _hasRated
                          ? const Color(0xFFFFC107)
                          : Theme.of(context).hintColor,
                      size: 22,
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Main Booking / Stream Button (Matching Red Booking Pill in Reference)
                Expanded(
                  child: GestureDetector(
                    onTap: _showWatchProvidersSheet,
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(25),
                        gradient: LinearGradient(
                          colors: [accent.primary, accent.secondary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accent.primary.withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.confirmation_number_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Booking / Stream',
                            style: TextStyle(
                              fontFamily: 'ClashDisplay',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Ratings Pillar Row (IMDb, Rotten Tomatoes, Metascore) ──────────────────
  Widget _buildRatingsRow(bool isDark) {
    final tmdbRating =
        _movieDetails?['vote_average']?.toStringAsFixed(1) ?? 'N/A';
    final imdbRating = _externalRatings?['imdbRating'] ?? '$tmdbRating/10';

    String rtRating = 'N/A';
    String metaRating = 'N/A';

    if (_externalRatings != null && _externalRatings!['Ratings'] is List) {
      for (var r in (_externalRatings!['Ratings'] as List)) {
        if (r['Source'] == 'Rotten Tomatoes') rtRating = r['Value'];
        if (r['Source'] == 'Metacritic') metaRating = r['Value'];
      }
    }

    if (rtRating == 'N/A') rtRating = '${(double.tryParse(tmdbRating) ?? 7.0) * 10}%';
    if (metaRating == 'N/A') metaRating = '${((double.tryParse(tmdbRating) ?? 7.0) * 8.5).toInt()}%';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _ratingColumn(imdbRating, 'IMDb', isDark),
        Container(
          width: 1,
          height: 28,
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.black.withValues(alpha: 0.08),
        ),
        _ratingColumn(rtRating, 'Rotten Tomatoes', isDark),
        Container(
          width: 1,
          height: 28,
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.black.withValues(alpha: 0.08),
        ),
        _ratingColumn(metaRating, 'Metascore', isDark),
      ],
    );
  }

  Widget _ratingColumn(String rating, String label, bool isDark) {
    return Column(
      children: [
        Text(
          rating,
          style: TextStyle(
            fontFamily: 'ClashDisplay',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : const Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Product',
            fontSize: 11,
            color: Theme.of(context).hintColor,
          ),
        ),
      ],
    );
  }

  Widget _avatarFallback(String name) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
