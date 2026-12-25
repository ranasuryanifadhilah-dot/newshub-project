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
  final searchCtrl = TextEditingController();
  final searchFocus = FocusNode();
  final _scrollCtrl = ScrollController();
  String search = '', category = 'Semua', sortBy = 'latest';
  int _page = 1;
  bool _categoryPicked = false;
  List<String> _searchHistory = const [];

  @override
  void initState() {
    super.initState();
    _searchHistory = SearchHistoryPrefs.items;
    searchFocus.addListener(() {
      if (mounted) setState(() {});
    });
    reload();
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    searchFocus.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSearch(String raw) async {
    final next = await SearchHistoryPrefs.add(raw);
    if (mounted) setState(() => _searchHistory = next);
  }

  List<String> _trendingTopics(List<Json> all) {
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
    return entries.take(4).map((e) => e.key).toList();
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
    searchCtrl.clear();
    setState(() {
      search = '';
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
        final query = search.trim().toLowerCase();

        final rows = all
            .where(
              (a) =>
                  (chosen == 'Semua' ||
                      (chosen == _forYouLabel
                          ? activeFavIds.contains(number(a['category_id']))
                          : a['category'] == chosen)) &&
                  (query.isEmpty ||
                      '${a['title']} ${a['content']}'.toLowerCase().contains(
                        query,
                      )) &&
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

        final isFiltered =
            query.isNotEmpty || (chosen != 'Semua' && chosen != _forYouLabel);
        final showTopStory =
            visibleRows.isNotEmpty &&
            currentPage == 1 &&
            !widget.explore &&
            !widget.saved &&
            !isFiltered &&
            sortBy == 'latest';
        final trending = !widget.saved ? _trendingTopics(all) : const <String>[];
        final showSearchPanel =
            !widget.saved &&
            searchFocus.hasFocus &&
            (_searchHistory.isNotEmpty || trending.isNotEmpty);

        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            controller: _scrollCtrl,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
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
                style: bodyStyle(context, size: 13.5, color: mutedColor(context)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: searchCtrl,
                focusNode: searchFocus,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) {
                  _saveSearch(v);
                  searchFocus.unfocus();
                },
                onChanged: (v) => setState(() {
                  search = v;
                  _page = 1;
                }),
                decoration: InputDecoration(
                  hintText: widget.saved
                      ? 'Cari di berita tersimpan...'
                      : 'Cari berita...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: mutedColor(context),
                  ),
                  suffixIcon: search.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close_rounded, size: 19),
                          onPressed: () {
                            searchCtrl.clear();
                            setState(() {
                              search = '';
                              _page = 1;
                            });
                          },
                        )
                      : null,
                ),
              ),
              if (showSearchPanel)
                EditorialCard(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_searchHistory.isNotEmpty) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Pencarian terakhir',
                                style: bodyStyle(
                                  context,
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: mutedColor(context),
                                ),
                              ),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () async {
                                await SearchHistoryPrefs.clear();
                                if (mounted) {
                                  setState(() => _searchHistory = const []);
                                }
                              },
                              child: const Text('Hapus', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _searchHistory
                              .map(
                                (kw) => InputChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(Icons.history, size: 14),
                                  label: Text(kw),
                                  onPressed: () {
                                    searchCtrl.text = kw;
                                    setState(() {
                                      search = kw;
                                      _page = 1;
                                    });
                                    _saveSearch(kw);
                                    searchFocus.unfocus();
                                  },
                                  onDeleted: () async {
                                    final next =
                                        await SearchHistoryPrefs.remove(kw);
                                    if (mounted) {
                                      setState(() => _searchHistory = next);
                                    }
                                  },
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      if (_searchHistory.isNotEmpty && trending.isNotEmpty)
                        const SizedBox(height: 10),
                      if (trending.isNotEmpty) ...[
                        Text(
                          'Topik tren',
                          style: bodyStyle(
                            context,
                            size: 12,
                            weight: FontWeight.w600,
                            color: mutedColor(context),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: trending
                              .map(
                                (t) => ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: Icon(
                                    Icons.trending_up_rounded,
                                    size: 14,
                                    color: accentColor(context),
                                  ),
                                  label: Text(t),
                                  onPressed: () {
                                    setState(() {
                                      category = t;
                                      _categoryPicked = true;
                                      _page = 1;
                                    });
                                    searchFocus.unfocus();
                                  },
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: names
                      .map(
                        (n) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(n),
                            selected: chosen == n,
                            onSelected: (_) => setState(() {
                              category = n;
                              _categoryPicked = true;
                              _page = 1;
                            }),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 16),
              if (rows.isEmpty) _buildEmptyState(all.isEmpty, isFiltered, chosen),
              if (showTopStory) ...[
                Text(
                  chosen == _forYouLabel ? 'PILIHAN UNTUK KAMU' : 'TOP STORY',
                  style: bodyStyle(
                    context,
                    size: 11,
                    weight: FontWeight.w700,
                    color: accentColor(context),
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                NewsCard(
                  visibleRows.first,
                  () => open(visibleRows.first),
                  featured: true,
                ),
                if (visibleRows.length > 1) ...[
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Text('Berita lainnya', style: headingStyle(context, size: 18)),
                      const SizedBox(width: 12),
                      const Expanded(child: FDivider()),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
              ],
              ...visibleRows
                  .skip(showTopStory ? 1 : 0)
                  .map((a) => NewsCard(a, () => open(a))),
              if (rows.isNotEmpty)
                PaginationBar(
                  currentPage: currentPage,
                  totalPages: totalPages,
                  startIndex: startIndex,
                  endIndex: endIndex,
                  totalItems: rows.length,
                  itemLabel: 'berita',
                  pinned: false,
                  onPageChanged: _goToPage,
                ),
            ],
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
      final keyword = search.trim();
      final detail = keyword.isNotEmpty
          ? 'Tidak ada berita yang cocok dengan "$keyword"${chosen != 'Semua' ? ' di kategori $chosen' : ''}.'
          : 'Belum ada berita di kategori $chosen.';
      return _EmptyBox(
        icon: Icons.search_off_rounded,
        title: 'Berita tidak ditemukan',
        subtitle: detail,
        actionLabel: 'Reset pencarian',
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
    if (search.trim().isNotEmpty && !widget.saved) await _saveSearch(search);
    if (!mounted) return;
    await widget.openArticle(context, number(a['id']));
    if (mounted) await refresh();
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
