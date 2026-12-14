import 'package:flutter/material.dart';
import 'package:movcheck/api.dart';
import 'package:movcheck/Screens/Homescreen.dart';

class PersonDetailsPage extends StatefulWidget {
  final int personId;
  const PersonDetailsPage({super.key, required this.personId});

  @override
  State<PersonDetailsPage> createState() => _PersonDetailsPageState();
}

class _PersonDetailsPageState extends State<PersonDetailsPage> {
  final Api api = Api();
  bool _isLoading = true;
  Map<String, dynamic>? _personDetails;
  List _movieCredits = [];

  @override
  void initState() {
    super.initState();
    _fetchPersonDetails();
  }

  Future<void> _fetchPersonDetails() async {
    try {
      final results = await Future.wait([
        api.getPersonDetails(widget.personId),
        api.getPersonMovieCredits(widget.personId),
      ]);
      if (mounted) {
        setState(() {
          _personDetails = results[0];
          _movieCredits = results[1]['cast'];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      print(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _personDetails == null
          ? const Center(child: Text('Failed to load person details.'))
          : CustomScrollView(
              physics: const ClampingScrollPhysics(),
              slivers: [
                _buildSliverAppBar(),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Biography',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Product',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _personDetails!['biography'].isNotEmpty
                              ? _personDetails!['biography']
                              : 'No biography available.',
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.4,
                            fontFamily: 'Product',
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Known For',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Product',
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildFilmographyList(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 400.0,
      pinned: true,
      elevation: 0,
      centerTitle: false,

      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          _personDetails!['name'],
          style: TextStyle(
            fontFamily: 'ClashDisplay',
            fontWeight: FontWeight.bold,
            fontSize: 26,
          ),
        ),
        centerTitle: true,
        titlePadding: const EdgeInsets.only(left: 60, bottom: 16),
        background: MoviePoster(
          contentId: -1,
          posterPath: _personDetails!['profile_path'],
          contentType: ContentType.tv, // Placeholder, as it doesn't navigate
          quality: ImageQuality.original,
        ),
      ),
    );
  }

  Widget _buildFilmographyList() {
    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _movieCredits.length,
        itemBuilder: (context, index) {
          final movie = _movieCredits[index];
          return Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: SizedBox(
              width: 130,
              child: Column(
                children: [
                  Expanded(
                    child: MoviePoster(
                      contentId: movie['id'],
                      posterPath: movie['poster_path'],
                      contentType: ContentType.movie,
                      quality: ImageQuality.standard,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    movie['title'],
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                      fontFamily: 'Product',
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
}
