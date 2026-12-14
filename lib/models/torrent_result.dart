/// Represents a single torrent entry returned from YTS or Torrentio.
class TorrentResult {
  final String quality;     // e.g. "1080p", "720p", "2160p"
  final String type;        // e.g. "BluRay", "WEB-DL", "HDRip"
  final int seeders;
  final int leechers;
  final String magnetLink;  // magnet:?xt=urn:btih:...
  final String source;      // "YTS", "Torrentio"
  final String sizeReadable; // e.g. "1.8 GB"

  const TorrentResult({
    required this.quality,
    required this.type,
    required this.seeders,
    required this.leechers,
    required this.magnetLink,
    required this.source,
    required this.sizeReadable,
  });

  bool get is4K   => quality.contains('2160') || quality.contains('4K');
  bool get is1080 => quality.contains('1080');
  bool get is720  => quality.contains('720');
}
