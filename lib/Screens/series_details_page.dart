import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:movcheck/api.dart';
import 'package:movcheck/Screens/Homescreen.dart';
import 'package:movcheck/Screens/persondetailspage.dart';
import 'package:movcheck/providers/wishlist_provider.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:movcheck/Screens/download_sheet.dart';

// Skeleton UI for the SeriesDetailsPage
class SeriesDetailsPageSkeleton extends StatelessWidget {
  const SeriesDetailsPageSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const NeverScrollableScrollPhysics(),
      slivers: [
        SliverAppBar(
          expandedHeight: 300.0,
          pinned: true,
          elevation: 0,
          flexibleSpace: FlexibleSpaceBar(
            background: Skeleton(
              width: double.infinity,
              height: double.infinity,
              borderRadius: 0,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Skeleton(height: 16, width: 200),
                const SizedBox(height: 16),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Skeleton(height: 50, width: 100),
                    Skeleton(height: 50, width: 100),
                  ],
                ),
                const SizedBox(height: 24),
                const Skeleton(height: 22, width: 120),
                const SizedBox(height: 16),
                const Skeleton(height: 16, width: double.infinity),
                const SizedBox(height: 8),
                const Skeleton(height: 16, width: double.infinity),
                const SizedBox(height: 8),
                const Skeleton(height: 16, width: 200),
                const SizedBox(height: 24),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Skeleton(height: 50, width: 140, borderRadius: 30),
                    Skeleton(height: 50, width: 120, borderRadius: 30),
                    Skeleton(height: 50, width: 50, borderRadius: 25),
                  ],
                ),
                const SizedBox(height: 24),
                const Skeleton(height: 22, width: 80),
                const SizedBox(height: 12),
                SizedBox(
                  height: 150,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: 5,
                    itemBuilder: (context, index) => const Padding(
                      padding: EdgeInsets.only(right: 12.0),
                      child: Column(
                        children: [
                          Expanded(child: Skeleton(width: 100)),
                          SizedBox(height: 8),
                          Skeleton(height: 12, width: 80),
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
}

class SeriesDetailsPage extends StatefulWidget {
  final int seriesId;
  const SeriesDetailsPage({super.key, required this.seriesId});

  @override
  State<SeriesDetailsPage> createState() => _SeriesDetailsPageState();
}

class _SeriesDetailsPageState extends State<SeriesDetailsPage> {
  final Api api = Api();
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _seriesDetails;
  List _seriesCast = [];
  Map<String, dynamic>? _watchProviders;
  Map<String, dynamic>? _externalRatings;
  bool _isExpanded = false;
  Color _titleColor = Colors.white;
  String? _guestSessionId;
  bool _hasRated = false;
  int? _selectedSeasonNumber;
  List _episodes = [];
  bool _isLoadingEpisodes = false;
  static const Map<String, String> providerSearchUrls = {
    'Netflix': 'https://www.netflix.com/search?q=',
    'Amazon Prime Video':
        'https://www.primevideo.com/search/ref=atv_nb_sr?phrase=',
    'Hotstar': 'https://www.hotstar.com/in/search?q=',
  };
  @override
  void initState() {
    super.initState();
    _initializePage();
  }

  Future<void> _initializePage() async {
    await _fetchSeriesDetails();
    _guestSessionId = await api.createGuestSession();
    _loadRatingStatus();
  }

  Future<void> _loadRatingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _hasRated = prefs.getBool('rated_tv_${widget.seriesId}') ?? false;
      });
    }
  }

  Future<void> _saveRatingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('rated_tv_${widget.seriesId}', true);
  }

  Future<void> _fetchSeriesDetails() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait([
        api.getTvSeriesDetails(widget.seriesId),
        api.getTvSeriesCredits(widget.seriesId),
        api.getTvWatchProviders(widget.seriesId),
      ]);

      if (!mounted) return;

      _seriesDetails = results[0];
      _seriesCast = results[1]['cast'];
      _watchProviders = results[2]['results'];

      final imdbId = _seriesDetails?['external_ids']?['imdb_id'];

      if (imdbId != null) {
        _externalRatings = await api.getRatingsFromOMDb(imdbId);
      }

      if (!mounted) return;
      setState(() {});

      if (_seriesDetails?['poster_path'] != null) {
        await _updateTitleColor(_seriesDetails!['poster_path']);
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = "Failed to load series details.";
        _isLoading = false;
      });
      print(e);
    }
  }

  Future<void> _updateTitleColor(String posterPath) async {
    final imageUrl = 'https://image.tmdb.org/t/p/w500$posterPath';
    try {
      final PaletteGenerator paletteGenerator =
          await PaletteGenerator.fromImageProvider(
            NetworkImage(imageUrl),
            size: const Size(100, 150),
          );
      final dominantColor =
          paletteGenerator.dominantColor?.color ?? Colors.black;
      final newTitleColor = dominantColor.computeLuminance() > 0.5
          ? Colors.black
          : Colors.white;
      if (!mounted) return;
      setState(() {
        _titleColor = newTitleColor;
        _isLoading = false;
      });
    } catch (e) {
      print("Error generating palette: $e");
      if (!mounted) return;
      setState(() {
        _titleColor = Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black;
        _isLoading = false;
      });
    }
  }

  Future<void> _playTrailer() async {
    final title = _seriesDetails?['name'] ?? 'TV Series';
    try {
      final videoData = await api.getTvSeriesVideos(widget.seriesId);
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
        final youtubeKey = trailer['key'];
        final youtubeUrl = 'https://www.youtube.com/watch?v=$youtubeKey';
        final uri = Uri.parse(youtubeUrl);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return;
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch TMDB TV trailer: $e');
    }

    final searchUrl =
        'https://www.youtube.com/results?search_query=${Uri.encodeComponent('$title Official Trailer')}';
    final uri = Uri.parse(searchUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open trailer.')),
        );
      }
    }
  }

  Future<void> _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url)) {
      print('Could not launch $urlString');
    }
  }

  void _showWatchProvidersSheet() {
    if (_watchProviders == null || !_watchProviders!.containsKey('IN')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No streaming options found for this region.'),
        ),
      );
      return;
    }
    final indianProviders = _watchProviders!['IN'];
    final link = indianProviders['link'];
    final Map<int, dynamic> uniqueProviders = {};
    if (indianProviders.containsKey('flatrate')) {
      for (var provider in indianProviders['flatrate']) {
        uniqueProviders[provider['provider_id']] = provider;
      }
    }
    if (indianProviders.containsKey('rent')) {
      for (var provider in indianProviders['rent']) {
        uniqueProviders[provider['provider_id']] = provider;
      }
    }
    if (indianProviders.containsKey('buy')) {
      for (var provider in indianProviders['buy']) {
        uniqueProviders[provider['provider_id']] = provider;
      }
    }
    final allStreamingServices = uniqueProviders.values.toList();
    if (allStreamingServices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No streaming options found for this region.'),
        ),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Available on',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Product',
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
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

  Widget _buildProviderButton(
    Map<String, dynamic> provider,
    String defaultLink,
  ) {
    final logoUrl = 'https://image.tmdb.org/t/p/w500${provider['logo_path']}';
    final providerName = provider['provider_name'] as String;

    // Determine the correct URL
    final baseUrl = providerSearchUrls[providerName];
    String finalUrl;
    if (baseUrl != null) {
      final seriesTitle = Uri.encodeComponent(_seriesDetails!['name']);
      finalUrl = '$baseUrl$seriesTitle';
    } else {
      finalUrl = defaultLink;
    }

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final shadowColor = isDarkMode
        ? Colors.black.withValues(alpha: 0.5)
        : Colors.grey.shade500;
    final lightSourceColor = isDarkMode ? Colors.grey.shade800 : Colors.white;

    return GestureDetector(
      onTap: () => _launchURL(finalUrl),
      child: Container(
        height: 60,
        margin: const EdgeInsets.only(bottom: 12.0),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              offset: const Offset(4, 4),
              blurRadius: 10,
            ),
            BoxShadow(
              color: lightSourceColor,
              offset: const Offset(-4, -4),
              blurRadius: 10,
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                logoUrl,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                provider['provider_name'],
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.open_in_new, size: 20),
          ],
        ),
      ),
    );
  }

  void _showRatingDialog() {
    final Map<String, double> reactions = {
      '😠': 2.0,
      '😕': 4.0,
      '🙂': 6.0,
      '😍': 8.0,
      '🤩': 10.0,
    };
    String? selectedReaction = '🙂';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Rate this series'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Row(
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
              );
            },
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
                    await api.rateTvSeries(
                      _guestSessionId!,
                      widget.seriesId,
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
  }

  Future<void> _fetchEpisodesForSeason(int seasonNumber) async {
    if (_selectedSeasonNumber == seasonNumber) {
      setState(() {
        _selectedSeasonNumber = null;
        _episodes = [];
      });
      return;
    }

    setState(() {
      _isLoadingEpisodes = true;
      _selectedSeasonNumber = seasonNumber;
    });

    try {
      final data = await api.getTvSeasonDetails(widget.seriesId, seasonNumber);
      if (mounted) {
        setState(() {
          _episodes = data['episodes'];
          _isLoadingEpisodes = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingEpisodes = false;
        });
      }
      print(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: _buildBody());
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const SeriesDetailsPageSkeleton();
    }
    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_errorMessage!),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _fetchSeriesDetails,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (_seriesDetails == null) {
      return const Center(child: Text('No series details available.'));
    }

    return CustomScrollView(
      physics: const ClampingScrollPhysics(),
      slivers: [
        _buildSliverAppBar(),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildGenreText(genres: _seriesDetails!['genres']),
                const SizedBox(height: 16),
                _buildRatingsSection(),
                const SizedBox(height: 24),
                const Text(
                  'Overview',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Product',
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => setState(() => _isExpanded = !_isExpanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          _seriesDetails!['overview'],
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.4,
                            fontFamily: 'Product',
                            fontWeight: FontWeight.w400,
                          ),
                          maxLines: _isExpanded ? null : 4,
                          overflow: TextOverflow.fade,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isExpanded ? 'Show less' : 'Read more',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton(
                      onPressed: _playTrailer,
                      onLongPress: _showWatchProvidersSheet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shadowColor: Colors.transparent,
                        fixedSize: Size(160, 60),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Image.asset(
                            'fonts/live.png',
                            height: 24,
                            width: 24,
                            color: Colors.white,
                          ),
                          Text(
                            'Stream',
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'Product',
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _hasRated ? null : _showRatingDialog,

                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        shape: CircleBorder(),
                        fixedSize: Size(60, 60),
                      ),

                      child: Image.asset(
                        _hasRated ? 'fonts/love.png' : 'fonts/love0.png',
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                        height: 24,
                        width: 24,
                      ),
                    ),
                    Consumer<WishlistProvider>(
                      builder: (context, wishlistProvider, child) {
                        final isFavorite = wishlistProvider.isFavorite(
                          widget.seriesId,
                        );
                        return ElevatedButton(
                          onPressed: () {
                            if (isFavorite) {
                              wishlistProvider.removeFromWishlist(
                                widget.seriesId,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Removed from Watchlist'),
                                ),
                              );
                            } else {
                              wishlistProvider.addToWishlist(_seriesDetails!);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Added to Watchlist'),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            shape: const CircleBorder(),
                            fixedSize: Size(60, 60),
                            padding: EdgeInsets.all(0),
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                          ),
                          child: Image.asset(
                            isFavorite ? 'fonts/check.png' : 'fonts/dot.png',
                            height: 24,
                            width: 24,
                            color: Theme.of(context).textTheme.bodyLarge?.color,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Download button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final imdbId = _seriesDetails?['external_ids']?['imdb_id'] as String?;
                      final firstAirDate = _seriesDetails?['first_air_date'] as String? ?? '';
                      final year = firstAirDate.length >= 4
                          ? int.tryParse(firstAirDate.substring(0, 4)) ?? 0
                          : 0;
                      showDownloadSheet(
                        context: context,
                        imdbId: imdbId,
                        title: _seriesDetails?['name'] ?? '',
                        releaseYear: year,
                        isSeries: true,
                      );
                    },
                    icon: const Icon(
                      Icons.download_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    label: const Text(
                      'Download',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Product',
                        fontSize: 17,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      shadowColor: Colors.transparent,
                      fixedSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Seasons',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Product',
                  ),
                ),
                const SizedBox(height: 12),
                _buildSeasonsList(),
                _buildEpisodesList(),
                const SizedBox(height: 24),
                const Text(
                  'Cast',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Product',
                  ),
                ),
                const SizedBox(height: 12),
                _buildCastList(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRatingsSection() {
    final tmdbRating =
        _seriesDetails?['vote_average']?.toStringAsFixed(1) ?? 'N/A';
    final imdbRating = _externalRatings?['imdbRating'] ?? 'N/A';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildRatingItem('TMDb', tmdbRating, Icons.movie_filter),
        _buildRatingItem('IMDb', imdbRating, Icons.star),
      ],
    );
  }

  Widget _buildRatingItem(String source, String rating, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary, size: 28),
        const SizedBox(height: 4),
        Text(
          rating,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          source,
          style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
        ),
      ],
    );
  }

  Widget _buildGenreText({required List genres}) {
    if (genres.isEmpty) return const SizedBox.shrink();
    final genreNames = genres.map((g) => g['name']).join('  •  ');
    return Text(
      genreNames,
      style: TextStyle(
        fontSize: 16,
        color: Theme.of(context).hintColor,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 300.0,
      pinned: true,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          _seriesDetails!['name'],
          style: TextStyle(
            color: _titleColor,
            fontFamily: 'ClashDisplay',
            fontSize: 30,
            height: 1,
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(
                color: _titleColor.computeLuminance() > 0.5
                    ? Colors.black.withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.5),
                blurRadius: 4,
              ),
            ],
          ),
        ),
        centerTitle: true,
        titlePadding: const EdgeInsets.only(left: 20, bottom: 16, right: 50),
        background: Stack(
          fit: StackFit.expand,
          children: [
            MoviePoster(
              contentId: widget.seriesId,
              posterPath: _seriesDetails!['poster_path'],
              contentType: ContentType.tv,
              quality: ImageQuality.original,
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Theme.of(context).scaffoldBackgroundColor,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.6, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeasonsList() {
    final seasons = _seriesDetails?['seasons'] as List? ?? [];
    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: seasons.length,
        itemBuilder: (context, index) {
          final season = seasons[index];
          bool isSelected = _selectedSeasonNumber == season['season_number'];
          return GestureDetector(
            onTap: () => _fetchEpisodesForSeason(season['season_number']),
            child: Container(
              width: 120,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                border: isSelected
                    ? Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 3,
                      )
                    : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: MoviePoster(
                      contentId: -1,
                      posterPath: season['poster_path'],
                      contentType: ContentType.tv,
                      quality: ImageQuality.standard,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      season['name'],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEpisodesList() {
    if (_isLoadingEpisodes) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_episodes.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          'Episodes (Season $_selectedSeasonNumber)',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            fontFamily: 'Product',
          ),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _episodes.length,
          itemBuilder: (context, index) {
            final episode = _episodes[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${episode['episode_number']}. ${episode['name']}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      episode['overview'].isNotEmpty
                          ? episode['overview']
                          : 'No overview available.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCastList() {
    return SizedBox(
      height: 150,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _seriesCast.length,
        itemBuilder: (context, index) {
          final actor = _seriesCast[index];
          return Container(
            width: 100,
            margin: const EdgeInsets.only(right: 12),
            child: Column(
              children: [
                Expanded(
                  child: MoviePoster(
                    contentId: -1,
                    posterPath: actor['profile_path'],
                    contentType: ContentType.tv,
                    quality: ImageQuality.standard,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              PersonDetailsPage(personId: actor['id']),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  actor['name'],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
