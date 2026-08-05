import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:movcheck/models/torrent_result.dart';

// ---------------------------------------------------------------------------
// YTS Service  –  official public API, no key required
// Docs: https://yts.mx/api
// ---------------------------------------------------------------------------
class YtsService {
  static const String _base = 'https://yts.mx/api/v2';

  Future<List<TorrentResult>> fetchTorrents(String imdbId) async {
    try {
      final uri = Uri.parse('$_base/movie_details.json?imdb_id=$imdbId');
      final resp = await http.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return [];

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final movie = data['data']?['movie'];
      if (movie == null) return [];

      final torrents = (movie['torrents'] as List?) ?? [];
      final title = movie['title']?.toString() ?? '';

      return torrents.map<TorrentResult>((t) {
        final hash    = t['hash']?.toString() ?? '';
        final quality = t['quality']?.toString() ?? 'Unknown';
        final type    = t['type']?.toString() ?? '';
        final size    = t['size']?.toString() ?? '';
        final seeds   = (t['seeds'] as num?)?.toInt() ?? 0;
        final peers   = (t['peers'] as num?)?.toInt() ?? 0;
        return TorrentResult(
          quality:      quality,
          type:         type,
          seeders:      seeds,
          leechers:     peers,
          magnetLink:   _magnet(hash, title),
          source:       'YTS',
          sizeReadable: size,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  String _magnet(String hash, String title) {
    const trackers = [
      'udp://open.demonii.com:1337/announce',
      'udp://tracker.openbittorrent.com:80',
      'udp://tracker.opentrackr.org:1337/announce',
      'udp://p4p.arenabg.com:1337',
      'udp://tracker.leechers-paradise.org:6969',
    ];
    final tr = trackers.map((t) => '&tr=${Uri.encodeComponent(t)}').join();
    return 'magnet:?xt=urn:btih:$hash&dn=${Uri.encodeComponent(title)}$tr';
  }
}

// ---------------------------------------------------------------------------
// Torrentio Service  –  free Stremio addon REST API, no key required
// Covers content not on YTS (series, 4K HDR, etc.)
// Endpoint: https://torrentio.strem.fun/stream/{type}/{imdb_id}.json
// ---------------------------------------------------------------------------
class TorrentioService {
  static const String _base = 'https://torrentio.strem.fun';

  /// [contentType] is either 'movie' or 'series'
  Future<List<TorrentResult>> fetchTorrents(
    String imdbId, {
    String contentType = 'movie',
  }) async {
    try {
      final uri = Uri.parse('$_base/stream/$contentType/$imdbId.json');
      final resp = await http.get(uri).timeout(const Duration(seconds: 14));
      if (resp.statusCode != 200) return [];

      final data    = jsonDecode(resp.body) as Map<String, dynamic>;
      final streams = (data['streams'] as List?) ?? [];

      final List<TorrentResult> results = [];
      for (final s in streams) {
        final infoHash = s['infoHash']?.toString();
        if (infoHash == null || infoHash.isEmpty) continue;

        final name  = s['name']?.toString() ?? '';
        final title = s['title']?.toString() ?? '';
        final combo = '$name $title';

        results.add(TorrentResult(
          quality:      _parseQuality(combo),
          type:         _parseType(combo),
          seeders:      _parseSeeds(title),
          leechers:     0,
          magnetLink:   'magnet:?xt=urn:btih:$infoHash&dn=${Uri.encodeComponent(title)}',
          source:       'Torrentio',
          sizeReadable: _parseSize(title),
        ));
      }

      results.sort((a, b) => b.seeders.compareTo(a.seeders));
      return results.take(12).toList();
    } catch (_) {
      return [];
    }
  }

  String _parseQuality(String t) {
    if (t.contains('2160p') || t.contains('4K')) return '2160p';
    if (t.contains('1080p')) return '1080p';
    if (t.contains('720p'))  return '720p';
    if (t.contains('480p'))  return '480p';
    return 'Unknown';
  }

  String _parseType(String t) {
    if (t.contains('BluRay') || t.contains('BDRip'))              return 'BluRay';
    if (t.contains('WEB-DL') || t.contains('WEBRip') || t.contains('WEBDL')) return 'WEB-DL';
    if (t.contains('HDRip'))                                       return 'HDRip';
    return 'WEB';
  }

  int _parseSeeds(String t) {
    final m = RegExp(r'👤\s*(\d+)').firstMatch(t);
    if (m != null) return int.tryParse(m.group(1)!) ?? 0;
    return 0;
  }

  String _parseSize(String t) {
    final m = RegExp(r'💾\s*([\d.]+\s*[KMGT]B)', caseSensitive: false).firstMatch(t);
    if (m != null) return m.group(1)!;
    final alt = RegExp(r'([\d.]+\s*(?:GB|MB))', caseSensitive: false).firstMatch(t);
    return alt?.group(1) ?? '';
  }
}

// ---------------------------------------------------------------------------
// Browser Download Service  –  pre-built search URLs for popular sites
// ---------------------------------------------------------------------------
class BrowserSite {
  final String name;
  final String emoji;
  final String Function(String title, int year) buildUrl;

  const BrowserSite({
    required this.name,
    required this.emoji,
    required this.buildUrl,
  });
}

class BrowserDownloadService {
  static List<BrowserSite> getSites(String title, int year) => [
    BrowserSite(
      name: 'YTS',
      emoji: '🎬',
      buildUrl: (t, y) =>
          'https://yts.mx/movies/${t.toLowerCase().replaceAll(' ', '-')}-$y',
    ),
    BrowserSite(
      name: '1337x',
      emoji: '🔍',
      buildUrl: (t, y) =>
          'https://1337x.to/search/${Uri.encodeComponent(t)}+$y/1/',
    ),
    BrowserSite(
      name: 'The Pirate Bay',
      emoji: '🏴‍☠️',
      buildUrl: (t, y) =>
          'https://thepiratebay.org/search.php?q=${Uri.encodeComponent(t)}+$y',
    ),
    BrowserSite(
      name: 'EZTV  (TV Series)',
      emoji: '📺',
      buildUrl: (t, y) =>
          'https://eztv.re/search/${Uri.encodeComponent(t)}',
    ),
    BrowserSite(
      name: 'Nyaa  (Anime)',
      emoji: '🐱',
      buildUrl: (t, y) =>
          'https://nyaa.si/?f=0&c=0_0&q=${Uri.encodeComponent(t)}',
    ),
  ];
}
