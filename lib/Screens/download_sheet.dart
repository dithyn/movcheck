import 'package:flutter/material.dart';
import 'package:movcheck/models/torrent_result.dart';
import 'package:movcheck/services/download_service.dart';
import 'package:url_launcher/url_launcher.dart';

// ---------------------------------------------------------------------------
// Public entry point – call from MovieDetailsPage or SeriesDetailsPage
// ---------------------------------------------------------------------------
void showDownloadSheet({
  required BuildContext context,
  required String? imdbId,
  required String title,
  required int releaseYear,
  bool isSeries = false,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DownloadSheet(
      imdbId: imdbId,
      title: title,
      releaseYear: releaseYear,
      isSeries: isSeries,
    ),
  );
}

// ---------------------------------------------------------------------------
// Sheet widget
// ---------------------------------------------------------------------------
class _DownloadSheet extends StatefulWidget {
  final String? imdbId;
  final String title;
  final int releaseYear;
  final bool isSeries;

  const _DownloadSheet({
    required this.imdbId,
    required this.title,
    required this.releaseYear,
    required this.isSeries,
  });

  @override
  State<_DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends State<_DownloadSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _isLoading = false;
  List<TorrentResult> _results = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  // ---------- Data ----------

  Future<void> _load() async {
    if (widget.imdbId == null) {
      setState(() => _error = 'IMDB ID not available for this title.');
      return;
    }
    setState(() { _isLoading = true; _error = null; _results = []; });

    try {
      final contentType = widget.isSeries ? 'series' : 'movie';
      final futures = await Future.wait([
        YtsService().fetchTorrents(widget.imdbId!),
        TorrentioService().fetchTorrents(widget.imdbId!, contentType: contentType),
      ]);

      // Merge: YTS first, then Torrentio (deduplicate by quality+type)
      final seen    = <String>{};
      final merged  = <TorrentResult>[];
      for (final r in [...futures[0], ...futures[1]]) {
        if (seen.add('${r.quality}-${r.type}-${r.source}')) merged.add(r);
      }

      if (mounted) setState(() { _results = merged; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = 'Search failed. Please try again.'; _isLoading = false; });
    }
  }

  Future<void> _openMagnet(String magnet) async {
    final uri = Uri.parse(magnet);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No torrent app found. Install LibreTorrent or similar to open magnet links.',
          ),
        ),
      );
    }
  }

  Future<void> _openBrowser(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $url')),
      );
    }
  }

  // ---------- Build ----------

  @override
  Widget build(BuildContext context) {
    final theme  = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize:     0.42,
      maxChildSize:     0.94,
      expand:           false,
      builder: (_, scroll) => Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(children: [
          _handle(),
          _header(theme),
          _tabBar(theme, isDark),
          const Divider(height: 1),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _torrentTab(scroll, theme, isDark),
                _browserTab(scroll, theme),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _handle() => Container(
    margin: const EdgeInsets.only(top: 12, bottom: 4),
    width: 40, height: 4,
    decoration: BoxDecoration(
      color: Colors.grey.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(2),
    ),
  );

  Widget _header(ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
    child: Row(children: [
      Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: Colors.indigo.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.download_rounded, color: Colors.indigo, size: 22),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Download', style: theme.textTheme.titleLarge?.copyWith(
            fontFamily: 'ClashDisplay', fontWeight: FontWeight.bold,
          )),
          Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor)),
        ],
      )),
    ]),
  );

  Widget _tabBar(ThemeData theme, bool isDark) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: TabBar(
      controller: _tabs,
      indicator: BoxDecoration(
        color: Colors.indigo.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(30),
      ),
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: Colors.transparent,
      labelColor: Colors.indigo,
      unselectedLabelColor: theme.hintColor,
      labelStyle: const TextStyle(
        fontFamily: 'Product', fontWeight: FontWeight.w600, fontSize: 14),
      tabs: const [Tab(text: '  Torrents  '), Tab(text: '  Browser  ')],
    ),
  );

  // ---- Torrent tab ----

  Widget _torrentTab(ScrollController scroll, ThemeData theme, bool isDark) {
    if (_isLoading) return _loading();
    if (_error  != null) return _errorState(_error!);
    if (_results.isEmpty) return _empty();

    return ListView.separated(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _TorrentCard(
        result: _results[i], onTap: _openMagnet,
      ),
    );
  }

  Widget _loading() => Center(child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const _PulseIcon(),
      const SizedBox(height: 16),
      Text('Searching for torrents…',
        style: TextStyle(color: Colors.grey.shade500, fontFamily: 'Product')),
    ],
  ));

  Widget _errorState(String msg) => Center(child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
      const SizedBox(height: 12),
      Text(msg, textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey.shade500)),
      const SizedBox(height: 16),
      ElevatedButton.icon(
        onPressed: _load,
        icon: const Icon(Icons.refresh),
        label: const Text('Retry'),
      ),
    ],
  ));

  Widget _empty() => Center(child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.search_off_rounded, size: 56, color: Colors.grey.shade400),
      const SizedBox(height: 12),
      const Text('No torrents found for this title.',
        style: TextStyle(fontFamily: 'Product')),
      const SizedBox(height: 6),
      Text('Try the "Browser" tab to search manually.',
        style: TextStyle(color: Colors.grey.shade500, fontSize: 12,
          fontFamily: 'Product')),
    ],
  ));

  // ---- Browser tab ----

  Widget _browserTab(ScrollController scroll, ThemeData theme) {
    final sites = BrowserDownloadService.getSites(widget.title, widget.releaseYear);
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            'Opens a search on the selected site in your browser.',
            style: TextStyle(color: theme.hintColor,
              fontFamily: 'Product', fontSize: 13),
          ),
        ),
        ...sites.map((s) => _BrowserCard(
          site: s, title: widget.title,
          year: widget.releaseYear, onTap: _openBrowser,
        )),
        const SizedBox(height: 16),
        // Disclaimer
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.30)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('⚠️', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(child: Text(
              'Downloading copyrighted content without permission may be illegal in your country. Proceed at your own risk.',
              style: TextStyle(fontSize: 12, color: Colors.amber.shade800,
                fontFamily: 'Product'),
            )),
          ]),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Torrent result card
// ---------------------------------------------------------------------------
class _TorrentCard extends StatelessWidget {
  final TorrentResult result;
  final Future<void> Function(String) onTap;
  const _TorrentCard({required this.result, required this.onTap});

  Color _qualityColor() {
    if (result.is4K)   return Colors.purple.shade600;
    if (result.is1080) return Colors.blue.shade700;
    if (result.is720)  return Colors.green.shade700;
    return Colors.orange.shade700;
  }

  Color _sourceColor() =>
      result.source == 'YTS' ? Colors.green.shade700 : Colors.deepOrange.shade600;

  @override
  Widget build(BuildContext context) {
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final bg      = isDark ? Colors.grey.shade900 : Colors.grey.shade50;
    final shadow  = isDark ? Colors.black26 : Colors.grey.shade300;

    return GestureDetector(
      onTap: () => onTap(result.magnetLink),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: shadow, blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(children: [
          // Quality badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _qualityColor().withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _qualityColor().withValues(alpha: 0.45)),
            ),
            child: Text(result.quality,
              style: TextStyle(color: _qualityColor(),
                fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'Product')),
          ),
          const SizedBox(width: 12),
          // Type + seeds + size
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(result.type.isNotEmpty ? result.type : result.source,
                style: const TextStyle(fontWeight: FontWeight.w600,
                  fontFamily: 'Product', fontSize: 14)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(Icons.upload_rounded, size: 13, color: Colors.green.shade500),
                const SizedBox(width: 3),
                Text('${result.seeders}',
                  style: TextStyle(fontSize: 12, color: Colors.green.shade600,
                    fontFamily: 'Product')),
                if (result.sizeReadable.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Icon(Icons.data_usage_rounded, size: 13,
                    color: Theme.of(context).hintColor),
                  const SizedBox(width: 3),
                  Text(result.sizeReadable,
                    style: TextStyle(fontSize: 12,
                      color: Theme.of(context).hintColor, fontFamily: 'Product')),
                ],
              ]),
            ],
          )),
          // Source chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _sourceColor().withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(result.source,
              style: TextStyle(color: _sourceColor(), fontSize: 11,
                fontWeight: FontWeight.bold, fontFamily: 'Product')),
          ),
          const SizedBox(width: 10),
          const Icon(Icons.download_for_offline_rounded, color: Colors.indigo, size: 26),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Browser site card
// ---------------------------------------------------------------------------
class _BrowserCard extends StatelessWidget {
  final BrowserSite site;
  final String title;
  final int year;
  final Future<void> Function(String) onTap;
  const _BrowserCard({required this.site, required this.title,
    required this.year, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg     = isDark ? Colors.grey.shade900 : Colors.grey.shade50;
    final shadow = isDark ? Colors.black26 : Colors.grey.shade300;

    return GestureDetector(
      onTap: () => onTap(site.buildUrl(title, year)),
      child: Container(
        height: 62,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: shadow, blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          Text(site.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 14),
          Expanded(child: Text(site.name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500,
              fontFamily: 'Product'))),
          Icon(Icons.open_in_new_rounded, size: 18,
            color: Theme.of(context).hintColor),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Animated loading icon
// ---------------------------------------------------------------------------
class _PulseIcon extends StatefulWidget {
  const _PulseIcon();
  @override
  State<_PulseIcon> createState() => _PulseIconState();
}

class _PulseIconState extends State<_PulseIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _anim,
    child: const Icon(Icons.download_rounded, size: 52, color: Colors.indigo),
  );
}
