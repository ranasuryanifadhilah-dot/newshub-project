import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'api.dart';
import 'prefs.dart';
import 'read_tracker.dart';
import 'ui.dart';

typedef OpenArticle = Future<void> Function(BuildContext context, int id);

class ReaderPage extends StatefulWidget {
  final OpenArticle openArticle;
  final bool explore, saved;
  final VoidCallback? onExplore;
  const ReaderPage({
    super.key,
    required this.openArticle,
    this.explore = false,
    this.saved = false,
    this.onExplore,
  });
  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  static const _articlesPerPage = 5;
  static const _forYouLabel = 'Untuk Kamu';
  static const _sortLabels = {
    'latest': 'Terbaru',
    'popular': 'Terpopuler',
    'likes': 'Like terbanyak',
    'comments': 'Komentar terbanyak',
    'oldest': 'Terlama',
  };

  late Future<List<List<Json>>> future;
  final _scrollCtrl = ScrollController();
  String category = 'Semua', sortBy = 'latest';
  int _page = 1;
  bool _categoryPicked = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _selectCategory(String name) {
    setState(() {
      category = name;
      _categoryPicked = true;
      _page = 1;
    });
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _showFilterSheet({
    required List<String> names,
    required String chosen,
    required List<({String name, int score})> trending,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Filter & Topik Populer',
                      style: headingStyle(sheet, size: 19),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(sheet),
                  ),
                ],
              ),
              if (trending.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.trending_up_rounded,
                      size: 16,
                      color: accentColor(sheet),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Topik yang sedang populer',
                      style: bodyStyle(
                        sheet,
                        size: 12.5,
                        weight: FontWeight.w700,
                        color: mutedColor(sheet),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(trending.length, (i) {
                    final t = trending[i];
                    final selected = chosen == t.name;
                    return ChoiceChip(
                      label: Text('#${i + 1} ${t.name}'),
                      selected: selected,
                      onSelected: (_) {
                        Navigator.pop(sheet);
                        _selectCategory(t.name);
                      },
                    );
                  }),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: FDivider(),
                ),
              ] else
                const SizedBox(height: 10),
              Text(
                'Filter kategori',
                style: bodyStyle(
                  sheet,
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: mutedColor(sheet),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: names
                    .map(
                      (n) => ChoiceChip(
                        label: Text(n),
                        selected: chosen == n,
                        onSelected: (_) {
                          Navigator.pop(sheet);
                          _selectCategory(n);
                        },
                      ),
                    )
                    .toList(),
              ),
              if (chosen != 'Semua') ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheet);
                      resetFilters();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: const Text('Tampilkan semua berita'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _goToPage(int page) {
    if (page == _page) return;
    setState(() => _page = page);
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  void reload() {
    future = Future.wait([
      api.list(widget.saved ? 'bookmarks' : 'articles'),
      api.list('categories'),
    ]);
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  void resetFilters() {
    setState(() {
      category = 'Semua';
      _categoryPicked = true;
      sortBy = 'latest';
      _page = 1;
    });
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<int>>(
    valueListenable: InterestPrefs.favoriteIds,
    builder: (context, favIds, _) => FutureBuilder<List<List<Json>>>(
      future: future,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (s.hasError) return LoadError(s.error!, () => setState(reload));

        final all = s.data![0], cats = s.data![1];
        final validCatIds = cats.map((e) => number(e['id'])).toSet();
        final activeFavIds = !widget.saved && api.member
            ? favIds.where(validCatIds.contains).toSet()
            : <int>{};
        final hasForYou = activeFavIds.isNotEmpty;
        final names = [
          if (hasForYou) _forYouLabel,
          'Semua',
          ...cats.map((e) => str(e['name'])),
        ];
        final effectiveCat = !_categoryPicked && !widget.explore && !widget.saved
            ? (hasForYou ? _forYouLabel : 'Semua')
            : category;
        final chosen = names.contains(effectiveCat) ? effectiveCat : 'Semua';

        final rows = all
            .where(
              (a) =>
                  (chosen == 'Semua' ||
                      (chosen == _forYouLabel
                          ? activeFavIds.contains(number(a['category_id']))
                          : a['category'] == chosen)) &&
                  (sortBy != 'likes' || number(a['likes']) > 0) &&
                  (sortBy != 'comments' || number(a['comment_count']) > 0),
            )
            .toList();

        int popularity(Json a) =>
            number(a['views']) +
            number(a['likes']) * 2 +
            number(a['comment_count']) * 2;

        rows.sort((a, b) {
          if (sortBy == 'popular') {
            final cmp = popularity(b).compareTo(popularity(a));
            if (cmp != 0) return cmp;
          } else if (sortBy == 'likes') {
            final cmp = number(b['likes']).compareTo(number(a['likes']));
            if (cmp != 0) return cmp;
          } else if (sortBy == 'comments') {
            final cmp = number(b['comment_count']).compareTo(
              number(a['comment_count']),
            );
            if (cmp != 0) return cmp;
          } else if (sortBy == 'oldest') {
            final byDate = str(a['created_at']).compareTo(str(b['created_at']));
            if (byDate != 0) return byDate;
            return number(a['id']).compareTo(number(b['id']));
          }
          final byDate = str(b['created_at']).compareTo(str(a['created_at']));
          if (byDate != 0) return byDate;
          return number(b['id']).compareTo(number(a['id']));
        });

        final totalPages =
            rows.isEmpty ? 1 : (rows.length / _articlesPerPage).ceil();
        final currentPage = _page.clamp(1, totalPages);
        final startIndex = (currentPage - 1) * _articlesPerPage;
        final endIndex = (startIndex + _articlesPerPage).clamp(0, rows.length);
        final visibleRows =
            rows.isEmpty ? const <Json>[] : rows.sublist(startIndex, endIndex);

        final isFiltered = chosen != 'Semua' && chosen != _forYouLabel;
        final showTopStory =
            visibleRows.isNotEmpty &&
            currentPage == 1 &&
            !widget.explore &&
            !widget.saved &&
            !isFiltered &&
            sortBy == 'latest';
        final trending = computeTrendingTopics(all);
        final hasActiveFilter = chosen != 'Semua' && chosen != _forYouLabel;

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton(
            tooltip: 'Filter kategori & topik populer',
            elevation: 1,
            highlightElevation: 2,
            backgroundColor: primaryActionColor(context),
            foregroundColor: isDark(context) ? ink : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            onPressed: () => _showFilterSheet(
              names: names,
              chosen: chosen,
              trending: trending,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.menu_rounded, size: 24),
                if (hasActiveFilter)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: dangerColor(context),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: primaryActionColor(context),
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          body: RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              controller: _scrollCtrl,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(0, 16, 0, 92),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.saved
                            ? 'Koleksi Anda'
                            : widget.explore
                            ? 'Eksplorasi berita'
                            : 'Wawasan hari ini',
                        style: headingStyle(context, size: 26),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.saved
                            ? 'Baca kembali berita pilihan yang telah Anda simpan.'
                            : 'Liputan terkurasi dengan perspektif jernih setiap hari.',
                        style: bodyStyle(
                          context,
                          size: 13.5,
                          color: mutedColor(context),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          PopupMenuButton<String>(
                            initialValue: sortBy,
                            color: cardColor(context),
                            elevation: 1,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(color: borderColor(context)),
                            ),
                            onSelected: (v) => setState(() {
                              sortBy = v;
                              _page = 1;
                            }),
                            itemBuilder: (_) => _sortLabels.entries
                                .map(
                                  (e) => PopupMenuItem<String>(
                                    value: e.key,
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: sortBy == e.key
                                              ? accentColor(context)
                                              : Colors.transparent,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          e.value,
                                          style: bodyStyle(
                                            context,
                                            size: 13,
                                            weight: sortBy == e.key
                                                ? FontWeight.w700
                                                : FontWeight.w400,
                                            color: sortBy == e.key
                                                ? accentColor(context)
                                                : titleColor(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: cardColor(context),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: borderColor(context)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.sort_rounded,
                                    size: 15,
                                    color: mutedColor(context),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _sortLabels[sortBy] ?? 'Terbaru',
                                    style: bodyStyle(
                                      context,
                                      size: 12.5,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: mutedColor(context),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${rows.length} berita',
                            style: bodyStyle(
                              context,
                              size: 12,
                              weight: FontWeight.w500,
                              color: mutedColor(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (rows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: _buildEmptyState(all.isEmpty, isFiltered, chosen),
                  ),
                if (showTopStory) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                    child: Text(
                      chosen == _forYouLabel ? 'PILIHAN UNTUK KAMU' : 'TOP STORY',
                      style: bodyStyle(
                        context,
                        size: 11,
                        weight: FontWeight.w700,
                        color: accentColor(context),
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                  NewsCard(
                    visibleRows.first,
                    () => open(visibleRows.first),
                    featured: true,
                    fullBleed: true,
                  ),
                  if (visibleRows.length > 1)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 4),
                      child: Row(
                        children: [
                          Text(
                            'Berita lainnya',
                            style: headingStyle(context, size: 18),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(child: FDivider()),
                        ],
                      ),
                    ),
                ],
                ...visibleRows
                    .skip(showTopStory ? 1 : 0)
                    .map((a) => NewsCard(a, () => open(a), fullBleed: true)),
                if (rows.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: PaginationBar(
                      currentPage: currentPage,
                      totalPages: totalPages,
                      startIndex: startIndex,
                      endIndex: endIndex,
                      totalItems: rows.length,
                      itemLabel: 'berita',
                      pinned: false,
                      onPageChanged: _goToPage,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget _buildEmptyState(bool noSourceData, bool isFiltered, String chosen) {
    if (widget.saved && noSourceData) {
      return _EmptyBox(
        icon: Icons.bookmark_border_rounded,
        title: 'Belum ada berita tersimpan',
        subtitle:
            'Simpan berita yang ingin Anda baca lagi nanti lewat ikon bookmark.',
        actionLabel: widget.onExplore != null ? 'Jelajahi berita' : null,
        actionIcon: Icons.explore_outlined,
        onAction: widget.onExplore,
      );
    }
    if (sortBy == 'likes') {
      return _EmptyBox(
        icon: Icons.thumb_up_alt_outlined,
        title: 'Belum ada berita dengan like',
        subtitle: 'Berita akan muncul di sini setelah ada yang memberikan like.',
        actionLabel: 'Tampilkan terbaru',
        actionIcon: Icons.refresh_rounded,
        onAction: resetFilters,
      );
    }
    if (sortBy == 'comments') {
      return _EmptyBox(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'Belum ada berita dengan komentar',
        subtitle:
            'Berita akan muncul di sini setelah ada yang memberikan komentar.',
        actionLabel: 'Tampilkan terbaru',
        actionIcon: Icons.refresh_rounded,
        onAction: resetFilters,
      );
    }
    if (isFiltered) {
      return _EmptyBox(
        icon: Icons.filter_list_off_rounded,
        title: 'Berita tidak ditemukan',
        subtitle: 'Belum ada berita di kategori $chosen.',
        actionLabel: 'Tampilkan semua',
        actionIcon: Icons.refresh_rounded,
        onAction: resetFilters,
      );
    }
    return const _EmptyBox(
      icon: Icons.newspaper_outlined,
      title: 'Belum ada berita',
      subtitle: 'Tarik layar ke bawah untuk memuat berita terbaru.',
    );
  }

  Future<void> open(Json a) async {
    await widget.openArticle(context, number(a['id']));
    if (mounted) await refresh();
  }
}

List<({String name, int score})> computeTrendingTopics(List<Json> all) {
  final scores = <String, int>{};
  for (final a in all) {
    final cat = str(a['category']).trim();
    if (cat.isEmpty) continue;
    final score =
        number(a['views']) +
        number(a['likes']) * 2 +
        number(a['comment_count']) * 2;
    scores[cat] = (scores[cat] ?? 0) + (score > 0 ? score : 1);
  }
  final entries = scores.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return entries.take(4).map((e) => (name: e.key, score: e.value)).toList();
}

class ArticleSearchPage extends StatefulWidget {
  final OpenArticle openArticle;
  final bool savedOnly;
  const ArticleSearchPage({
    super.key,
    required this.openArticle,
    this.savedOnly = false,
  });

  @override
  State<ArticleSearchPage> createState() => _ArticleSearchPageState();
}

class _ArticleSearchPageState extends State<ArticleSearchPage> {
  final _ctrl = TextEditingController();
  late Future<List<Json>> future;
  List<String> _history = const [];
  String _query = '';
  String? _topic;

  @override
  void initState() {
    super.initState();
    _history = SearchHistoryPrefs.items;
    future = api.list(widget.savedOnly ? 'bookmarks' : 'articles');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _saveQuery(String raw) async {
    final next = await SearchHistoryPrefs.add(raw);
    if (mounted) setState(() => _history = next);
  }

  Future<void> _open(Json a) async {
    if (_query.trim().isNotEmpty && !widget.savedOnly) {
      await _saveQuery(_query);
    }
    if (!mounted) return;
    await widget.openArticle(context, number(a['id']));
    if (mounted) {
      setState(
        () => future = api.list(widget.savedOnly ? 'bookmarks' : 'articles'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: (v) {
            if (!widget.savedOnly) _saveQuery(v);
          },
          onChanged: (v) => setState(() {
            _query = v;
            if (v.trim().isNotEmpty) _topic = null;
          }),
          decoration: InputDecoration(
            hintText: widget.savedOnly
                ? 'Cari di berita tersimpan...'
                : 'Cari judul, isi, atau kategori...',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
        actions: [
          if (_query.isNotEmpty || _topic != null)
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: () {
                _ctrl.clear();
                setState(() {
                  _query = '';
                  _topic = null;
                });
              },
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: borderColor(context)),
        ),
      ),
      body: FutureBuilder<List<Json>>(
        future: future,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) {
            return LoadError(
              s.error!,
              () => setState(
                () => future = api.list(
                  widget.savedOnly ? 'bookmarks' : 'articles',
                ),
              ),
            );
          }

          final all = s.data ?? const <Json>[];
          final trending = computeTrendingTopics(all);
          final filtering = q.isNotEmpty || _topic != null;

          if (!filtering) {
            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                if (!widget.savedOnly && _history.isNotEmpty) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pencarian terakhir',
                          style: headingStyle(context, size: 15.5),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await SearchHistoryPrefs.clear();
                          if (mounted) setState(() => _history = const []);
                        },
                        child: const Text('Hapus semua'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _history
                        .map(
                          (kw) => InputChip(
                            avatar: const Icon(Icons.history, size: 15),
                            label: Text(kw),
                            onPressed: () {
                              _ctrl.text = kw;
                              setState(() => _query = kw);
                              _saveQuery(kw);
                            },
                            onDeleted: () async {
                              final next = await SearchHistoryPrefs.remove(kw);
                              if (mounted) setState(() => _history = next);
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 20),
                ],
                if (trending.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.trending_up_rounded,
                        size: 17,
                        color: accentColor(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Topik yang sedang populer',
                        style: headingStyle(context, size: 15.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(trending.length, (i) {
                      final t = trending[i];
                      return ActionChip(
                        label: Text('#${i + 1} ${t.name}'),
                        onPressed: () => setState(() => _topic = t.name),
                      );
                    }),
                  ),
                ],
                if (all.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Center(
                      child: Text(
                        widget.savedOnly
                            ? 'Belum ada berita tersimpan.'
                            : 'Belum ada berita.',
                        style: bodyStyle(context, color: mutedColor(context)),
                      ),
                    ),
                  ),
              ],
            );
          }

          final results = all.where((a) {
            if (_topic != null && a['category'] != _topic) return false;
            if (q.isEmpty) return true;
            return '${a['title']} ${a['content']} ${a['category']}'
                .toLowerCase()
                .contains(q);
          }).toList();

          if (results.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Tidak ditemukan hasil untuk "${_topic ?? _query.trim()}".',
                  textAlign: TextAlign.center,
                  style: bodyStyle(context, color: mutedColor(context)),
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            children: [
              Text(
                _topic != null
                    ? '${results.length} berita di topik $_topic'
                    : '${results.length} hasil ditemukan',
                style: bodyStyle(
                  context,
                  size: 12.5,
                  weight: FontWeight.w600,
                  color: mutedColor(context),
                ),
              ),
              const SizedBox(height: 6),
              ...results.map((a) => NewsCard(a, () => _open(a))),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const _EmptyBox({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36),
    child: EditorialCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: softColor(context),
              shape: BoxShape.circle,
              border: Border.all(color: borderColor(context)),
            ),
            child: Icon(icon, size: 28, color: mutedColor(context)),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: headingStyle(context, size: 17),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: bodyStyle(context, size: 13, color: mutedColor(context), height: 1.45),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: Icon(actionIcon ?? Icons.arrow_forward_rounded, size: 17),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    ),
  );
}

class BasicDetail extends StatefulWidget {
  final int id;
  const BasicDetail(this.id, {super.key});
  @override
  State<BasicDetail> createState() => _BasicDetailState();
}

({List<Json> roots, Map<int, List<Json>> replies}) groupComments(
  List<Json> comments,
) {
  final ids = comments.map((m) => number(m['id'])).toSet();
  final roots = <Json>[];
  final replies = <int, List<Json>>{};
  for (final m in comments) {
    final parentId = number(m['parent_id']);
    if (parentId > 0 && ids.contains(parentId)) {
      replies.putIfAbsent(parentId, () => []).add(m);
    } else {
      roots.add(m);
    }
  }
  roots.sort((a, b) => number(b['id']).compareTo(number(a['id'])));
  for (final list in replies.values) {
    list.sort((a, b) => number(a['id']).compareTo(number(b['id'])));
  }
  return (roots: roots, replies: replies);
}

class _BasicDetailState extends State<BasicDetail> {
  late Future<List<dynamic>> future;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = Future.wait([
      api.detail(widget.id),
      api.list('comments', id: widget.id),
    ]);
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
    future: future,
    builder: (c, s) {
      final ready =
          s.connectionState == ConnectionState.done && !s.hasError && s.hasData;
      final a = ready ? s.data![0] as Json : null;
      final comments = ready ? s.data![1] as List<Json> : const <Json>[];
      final grouped = groupComments(comments);

      return Scaffold(
        appBar: AppBar(
          title: const Text('Detail berita'),
          actions: [
            if (a != null)
              IconButton(
                tooltip: 'Bagikan berita',
                icon: const Icon(Icons.share_outlined, size: 21),
                onPressed: () => showShareSheet(context, a),
              ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: borderColor(context)),
          ),
        ),
        body: s.connectionState != ConnectionState.done
            ? const Center(child: CircularProgressIndicator())
            : s.hasError || a == null
            ? LoadError(
                s.error ?? 'Gagal memuat berita',
                () => setState(reload),
              )
            : RefreshIndicator(
                onRefresh: refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ReadBadge(newsId: widget.id),
                      ),
                    ),
                    ArticleBody(a),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: FDivider(),
                    ),
                    Text(
                      'Komentar (${comments.length})',
                      style: headingStyle(context, size: 19),
                    ),
                    const SizedBox(height: 8),
                    if (comments.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Belum ada komentar.',
                          style: bodyStyle(context, color: mutedColor(context)),
                        ),
                      ),
                    ...grouped.roots.map((m) {
                      final thread =
                          grouped.replies[number(m['id'])] ?? const <Json>[];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: softColor(context),
                              foregroundColor: titleColor(context),
                              child: const Icon(Icons.person_outline, size: 17),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    str(m['name']),
                                    style: bodyStyle(context, weight: FontWeight.w600),
                                  ),
                                ),
                                Text(
                                  formatTime(str(m['created_at'])),
                                  style: bodyStyle(
                                    context,
                                    size: 11,
                                    color: subtleColor(context),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              str(m['comment']),
                              style: bodyStyle(context, size: 13.5, height: 1.45),
                            ),
                          ),
                          if (thread.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(left: 18, bottom: 8),
                              padding: const EdgeInsets.only(left: 12),
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: borderColor(context),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              child: Column(
                                children: thread
                                    .map(
                                      (r) => ListTile(
                                        dense: true,
                                        contentPadding: EdgeInsets.zero,
                                        leading: CircleAvatar(
                                          radius: 13,
                                          backgroundColor: softColor(context),
                                          foregroundColor: titleColor(context),
                                          child: const Icon(
                                            Icons.person_outline,
                                            size: 14,
                                          ),
                                        ),
                                        title: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                str(r['name']),
                                                style: bodyStyle(
                                                  context,
                                                  size: 13,
                                                  weight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              formatTime(str(r['created_at'])),
                                              style: bodyStyle(
                                                context,
                                                size: 11,
                                                color: subtleColor(context),
                                              ),
                                            ),
                                          ],
                                        ),
                                        subtitle: Text(
                                          str(r['comment']),
                                          style: bodyStyle(
                                            context,
                                            size: 13,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          const FDivider(),
                        ],
                      );
                    }),
                  ],
                ),
              ),
      );
    },
  );
}

class ArticleBody extends StatelessWidget {
  final Json a;
  final double? fontSize;
  const ArticleBody(this.a, {super.key, this.fontSize});

  @override
  Widget build(BuildContext context) {
    final content = str(a['content']);
    final views = number(a['views']);
    final meta = [
      str(a['author']),
      formatDateTime(str(a['created_at'])),
      '${estimateReadMinutes(content)} menit baca',
      if (views > 0) '$views dibaca',
    ].where((s) => s.trim().isNotEmpty).join(' • ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              str(a['category']).toUpperCase(),
              style: bodyStyle(
                context,
                size: 11,
                weight: FontWeight.w700,
                color: accentColor(context),
                letterSpacing: 1.1,
              ),
            ),
            if (isBreakingArticle(a)) breakingBadge(),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          str(a['title']),
          style: headingStyle(context, size: 26, height: 1.15, letterSpacing: -0.5),
        ),
        const SizedBox(height: 10),
        Text(
          meta,
          style: bodyStyle(context, size: 12.5, color: mutedColor(context)),
        ),
        const SizedBox(height: 18),
        NewsCarousel(articleImages(a), height: 220),
        const SizedBox(height: 22),
        ValueListenableBuilder<double>(
          valueListenable: readingFontSizeNotifier,
          builder: (_, prefSize, _) => Text(
            content,
            style: bodyStyle(
              context,
              size: fontSize ?? prefSize,
              height: 1.75,
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
