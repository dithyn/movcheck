import 'dart:convert';
import 'package:movcheck/secrets.dart';
import 'package:http/http.dart' as http;

class Api {
  static const String _tmdbBaseUrl = 'https://api.themoviedb.org/3';
  static const String _omdbBaseUrl = 'http://www.omdbapi.com/?';

  Future<Map<String, dynamic>> _get(String url) async {
    final response = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception(
        'Failed to load data. Status code: ${response.statusCode}',
      );
    }
  }

  Future<Map<String, dynamic>> _post(
    String url,
    Map<String, dynamic> body,
  ) async {
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json;charset=utf-8'},
      body: jsonEncode(body),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception(
        'Failed to post data. Status code: ${response.statusCode}',
      );
    }
  }

  // --- Movie List Functions ---
  Future<Map<String, dynamic>> getTrendingMovies({
    String timeWindow = 'day',
  }) async =>
      _get('$_tmdbBaseUrl/trending/movie/$timeWindow?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getTopRatedMovies() async =>
      _get('$_tmdbBaseUrl/movie/top_rated?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getUpcomingMovies() async =>
      _get('$_tmdbBaseUrl/movie/upcoming?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getNowPlayingMovies() async =>
      _get('$_tmdbBaseUrl/movie/now_playing?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getPopularMovies() async =>
      _get('$_tmdbBaseUrl/movie/popular?api_key=$tmdbApiKey');

  // --- TV Series Functions ---
  Future<Map<String, dynamic>> getTrendingTvSeries({
    String timeWindow = 'day',
  }) async => _get('$_tmdbBaseUrl/trending/tv/$timeWindow?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getPopularTvSeries() async =>
      _get('$_tmdbBaseUrl/tv/popular?api_key=$tmdbApiKey');

  // --- Search and Discover Functions ---
  Future<Map<String, dynamic>> searchMovies(String query) async => _get(
    '$_tmdbBaseUrl/search/movie?query=${Uri.encodeComponent(query)}&api_key=$tmdbApiKey',
  );

  Future<Map<String, dynamic>> discoverMovies({
    int? year,
    String? sortBy,
    int? genreId,
  }) async {
    String query = '$_tmdbBaseUrl/discover/movie?api_key=$tmdbApiKey';
    if (year != null) query += '&primary_release_year=$year';
    if (sortBy != null) query += '&sort_by=$sortBy';
    if (genreId != null) query += '&with_genres=$genreId';
    return _get(query);
  }

  // --- Movie Detail Functions ---
  Future<Map<String, dynamic>> getMovieDetails(int movieId) async => _get(
    '$_tmdbBaseUrl/movie/$movieId?api_key=$tmdbApiKey&append_to_response=external_ids',
  );

  Future<Map<String, dynamic>> getMovieCredits(int movieId) async =>
      _get('$_tmdbBaseUrl/movie/$movieId/credits?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getWatchProviders(int movieId) async =>
      _get('$_tmdbBaseUrl/movie/$movieId/watch/providers?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getMovieGenres() async =>
      _get('$_tmdbBaseUrl/genre/movie/list?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getMovieVideos(int movieId) async =>
      _get('$_tmdbBaseUrl/movie/$movieId/videos?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getTvSeriesVideos(int seriesId) async =>
      _get('$_tmdbBaseUrl/tv/$seriesId/videos?api_key=$tmdbApiKey');

  // --- TV Series Detail Functions ---
  Future<Map<String, dynamic>> getTvSeriesDetails(int seriesId) async => _get(
    '$_tmdbBaseUrl/tv/$seriesId?api_key=$tmdbApiKey&append_to_response=external_ids',
  );

  Future<Map<String, dynamic>> getTvSeriesCredits(int seriesId) async =>
      _get('$_tmdbBaseUrl/tv/$seriesId/credits?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getTvWatchProviders(int seriesId) async =>
      _get('$_tmdbBaseUrl/tv/$seriesId/watch/providers?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getTvSeasonDetails(
    int seriesId,
    int seasonNumber,
  ) async => _get(
    '$_tmdbBaseUrl/tv/$seriesId/season/$seasonNumber?api_key=$tmdbApiKey',
  );

  // --- Person Functions ---
  Future<Map<String, dynamic>> getPersonDetails(int personId) async =>
      _get('$_tmdbBaseUrl/person/$personId?api_key=$tmdbApiKey');

  Future<Map<String, dynamic>> getPersonMovieCredits(int personId) async =>
      _get('$_tmdbBaseUrl/person/$personId/movie_credits?api_key=$tmdbApiKey');

  // --- OMDb (External Ratings) Function ---
  Future<Map<String, dynamic>> getRatingsFromOMDb(String imdbId) async =>
      _get('$_omdbBaseUrl&i=$imdbId&apikey=$omdbApiKey');

  // --- Guest Session and Rating Functions ---
  Future<String?> createGuestSession() async {
    try {
      final data = await _get(
        '$_tmdbBaseUrl/authentication/guest_session/new?api_key=$tmdbApiKey',
      );
      return data['guest_session_id'];
    } catch (e) {
      print('Failed to create guest session: $e');
      return null;
    }
  }

  Future<void> rateMovie(
    String guestSessionId,
    int movieId,
    double rating,
  ) async {
    final endpoint =
        '$_tmdbBaseUrl/movie/$movieId/rating?guest_session_id=$guestSessionId&api_key=$tmdbApiKey';
    final body = {'value': rating};
    await _post(endpoint, body);
  }

  // NEW: Added the missing function to rate a TV series.
  Future<void> rateTvSeries(
    String guestSessionId,
    int seriesId,
    double rating,
  ) async {
    final endpoint =
        '$_tmdbBaseUrl/tv/$seriesId/rating?guest_session_id=$guestSessionId&api_key=$tmdbApiKey';
    final body = {'value': rating};
    await _post(endpoint, body);
  }
}
