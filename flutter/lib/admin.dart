import 'dart:math' as math;
import 'package:forui/forui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'api.dart';
import 'reader.dart';
import 'ui.dart';

class Dashboard extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;
  final VoidCallback? onOpenMembers;
  const Dashboard({super.key, this.onNavigateTab, this.onOpenMembers});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  late Future<List<dynamic>> future;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = Future.wait([
      api.request('GET', 'stats'),
      api.list('articles'),
    ]);
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  List<_ChartItem> _last7Days(List<Json> articles, Color barColor) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final counts = List<int>.filled(7, 0);
    for (final a in articles) {
      final dt = DateTime.tryParse(str(a['created_at']).replaceFirst(' ', 'T'));
      if (dt == null) continue;
      final local = dt.toLocal();
      final d = DateTime(local.year, local.month, local.day);
      final diff = start.difference(d).inDays;
      if (diff >= 0 && diff < 7) counts[6 - diff]++;
    }
    return List.generate(7, (i) {
      final day = start.subtract(Duration(days: 6 - i));
      return _ChartItem(
        label: days[day.weekday - 1],
        value: counts[i],
        color: barColor,
      );
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
    future: future,
    builder: (c, s) {
      if (s.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (s.hasError) return LoadError(s.error!, () => setState(reload));
      final statsResp = s.data![0] as Json;
      final articles = s.data![1] as List<Json>;
      final data = Map<String, dynamic>.from(statsResp['data'] as Map);

      const keys = ['articles', 'categories', 'members', 'comments'];
      const labels = ['Berita', 'Kategori', 'Member', 'Komentar'];
      const icons = [
        Icons.article_outlined,
        Icons.tag_outlined,
        Icons.people_outline,
        Icons.chat_bubble_outline,
      ];
      final taps = <VoidCallback?>[
        widget.onNavigateTab == null ? null : () => widget.onNavigateTab!(1),
        widget.onNavigateTab == null ? null : () => widget.onNavigateTab!(2),
        widget.onOpenMembers,
        widget.onNavigateTab == null ? null : () => widget.onNavigateTab!(3),
      ];
      final palette = [
        titleColor(context),
        accentColor(context),
        const Color(0xFF0D9488),
        const Color(0xFFD97706),
        dangerColor(context),
        const Color(0xFF6366F1),
        mutedColor(context),
      ];

      final rawCats = (data['by_category'] as List?) ?? const [];
      final catItems = List.generate(rawCats.length, (i) {
        final row = Map<String, dynamic>.from(rawCats[i] as Map);
        return _ChartItem(
          label: str(row['name']),
          value: number(row['total']),
          color: palette[i % palette.length],
        );
      });
      final weeklyItems = _last7Days(articles, accentColor(context));
      final topArticles = ((data['top_articles'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final openReports = number(data['open_reports']);

      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
          children: [
            EditorialCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'REDAKSI / CONTROL CENTER',
                    style: bodyStyle(
                      context,
                      size: 10.5,
                      weight: FontWeight.w700,
                      color: accentColor(context),
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Halo, ${api.user?['name']}',
                    style: headingStyle(context, size: 24),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pantau performa konten dan moderasi komunitas NewsHub.',
                    style: bodyStyle(
                      context,
                      size: 13,
                      color: mutedColor(context),
                    ),
                  ),
                ],
              ),
            ),
            if (openReports > 0) ...[
              const SizedBox(height: 12),
              EditorialCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                color: dangerColor(context).withValues(alpha: 0.06),
                child: Row(
                  children: [
                    Icon(Icons.flag_rounded, color: dangerColor(context), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$openReports komentar dilaporkan perlu ditinjau',
                            style: bodyStyle(
                              context,
                              size: 13,
                              weight: FontWeight.w700,
                              color: dangerColor(context),
                            ),
                          ),
                          Text(
                            'Buka tab Komentar lalu pilih filter Dilaporkan.',
                            style: bodyStyle(
                              context,
                              size: 11.5,
                              color: mutedColor(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text('Ringkasan portal', style: headingStyle(context, size: 18)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.55,
              children: List.generate(
                keys.length,
                (i) => EditorialCard(
                  padding: EdgeInsets.zero,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: taps[i],
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  labels[i],
                                  style: bodyStyle(
                                    context,
                                    size: 12,
                                    weight: FontWeight.w500,
                                    color: mutedColor(context),
                                  ),
                                ),
                              ),
                              Icon(
                                icons[i],
                                size: 17,
                                color: mutedColor(context),
                              ),
                            ],
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text(
                                  '${data[keys[i]]}',
                                  style: headingStyle(context, size: 26),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: subtleColor(context),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _BarChartCard(
              title: 'Berita 7 Hari Terakhir',
              subtitle:
                  '${weeklyItems.fold<int>(0, (p, e) => p + e.value)} berita baru',
              icon: Icons.calendar_today_outlined,
              items: weeklyItems,
            ),
            const SizedBox(height: 12),
            _CategoryDonutCard(
              items: catItems,
              totalArticles: number(data['articles']),
            ),
            const SizedBox(height: 12),
            _EngagementCard(
              likes: number(data['likes']),
              dislikes: number(data['dislikes']),
              comments: number(data['comments']),
              bookmarks: number(data['bookmarks']),
              topArticles: topArticles,
              onOpenArticle: (id) => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => BasicDetail(id)),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _ChartItem {
  final String label;
  final int value;
  final Color color;
  const _ChartItem({
    required this.label,
    required this.value,
    required this.color,
  });
}

class _BarChartCard extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final List<_ChartItem> items;
  const _BarChartCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = items.fold<int>(1, (p, e) => e.value > p ? e.value : p);
    final muted = mutedColor(context);
    return EditorialCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title, style: headingStyle(context, size: 15.5)),
              ),
              Text(subtitle, style: bodyStyle(context, size: 11.5, color: muted)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 146,
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _BarGridPainter(borderColor(context)),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: items.map((item) {
                          final ratio = item.value / maxVal;
                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  '${item.value}',
                                  style: bodyStyle(
                                    context,
                                    size: 11,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Flexible(
                                  child: LayoutBuilder(
                                    builder: (_, box) {
                                      final h = item.value == 0
                                          ? 3.0
                                          : math.max(8.0, box.maxHeight * ratio);
                                      return Align(
                                        alignment: Alignment.bottomCenter,
                                        child: Container(
                                          width: 22,
                                          height: h,
                                          decoration: BoxDecoration(
                                            color: item.value == 0
                                                ? borderColor(context)
                                                : item.color,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                                  top: Radius.circular(5),
                                                ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: items
                      .map(
                        (item) => Expanded(
                          child: Text(
                            item.label,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: bodyStyle(context, size: 11, color: muted),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BarGridPainter extends CustomPainter {
  final Color color;
  const _BarGridPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = (size.height / 3) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BarGridPainter old) => old.color != color;
}

class _CategoryDonutCard extends StatelessWidget {
  final List<_ChartItem> items;
  final int totalArticles;
  const _CategoryDonutCard({required this.items, required this.totalArticles});

  @override
  Widget build(BuildContext context) {
    final muted = mutedColor(context);
    final sum = items.fold<int>(0, (p, e) => p + e.value);

    return EditorialCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.pie_chart_outline_rounded, size: 18, color: muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Berita per Kategori',
                  style: headingStyle(context, size: 15.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty || sum == 0)
            Text(
              'Belum ada artikel pada kategori mana pun.',
              style: bodyStyle(context, color: muted),
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 110,
                  height: 110,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size.square(110),
                        painter: _DonutPainter(
                          items: items,
                          total: sum,
                          trackColor: softColor(context),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$totalArticles',
                            style: headingStyle(context, size: 21),
                          ),
                          Text(
                            'Berita',
                            style: bodyStyle(context, size: 11, color: muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: items.map((item) {
                      final pct = ((item.value / sum) * 100).round();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: item.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: bodyStyle(
                                  context,
                                  size: 12.5,
                                  weight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              '${item.value} ($pct%)',
                              style: bodyStyle(
                                context,
                                size: 11.5,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<_ChartItem> items;
  final int total;
  final Color trackColor;
  const _DonutPainter({
    required this.items,
    required this.total,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 16) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14,
    );
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (final item in items) {
      if (item.value <= 0) continue;
      final sweep = (item.value / total) * (2 * math.pi);
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = item.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.total != total || old.trackColor != trackColor;
}

class _EngagementCard extends StatelessWidget {
  final int likes, dislikes, comments, bookmarks;
  final List<Json> topArticles;
  final ValueChanged<int> onOpenArticle;
  const _EngagementCard({
    required this.likes,
    required this.dislikes,
    required this.comments,
    required this.bookmarks,
    required this.topArticles,
    required this.onOpenArticle,
  });

  @override
  Widget build(BuildContext context) {
    final muted = mutedColor(context);
    final segments = [
      _ChartItem(label: 'Like', value: likes, color: accentColor(context)),
      _ChartItem(label: 'Dislike', value: dislikes, color: dangerColor(context)),
      _ChartItem(
        label: 'Komentar',
        value: comments,
        color: const Color(0xFF0D9488),
      ),
      _ChartItem(
        label: 'Tersimpan',
        value: bookmarks,
        color: const Color(0xFFD97706),
      ),
    ];
    final total = segments.fold<int>(0, (p, e) => p + e.value);
    final maxScore = topArticles.fold<int>(1, (p, a) {
      final score =
          number(a['views']) +
          number(a['likes']) * 2 +
          number(a['comments']) * 2;
      return score > p ? score : p;
    });

    return EditorialCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_rounded, size: 18, color: muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Interaksi & Berita Populer',
                  style: headingStyle(context, size: 15.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 10,
              child: total == 0
                  ? ColoredBox(color: softColor(context))
                  : Row(
                      children: segments
                          .where((s) => s.value > 0)
                          .map(
                            (s) => Expanded(
                              flex: s.value,
                              child: ColoredBox(
                                color: s.color,
                                child: const SizedBox.expand(),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: segments
                .map(
                  (s) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: s.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${s.label}: ${s.value}',
                        style: bodyStyle(context, size: 11.5, color: muted),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
          if (topArticles.isNotEmpty) ...[
            const SizedBox(height: 14),
            const FDivider(),
            const SizedBox(height: 12),
            Text(
              'Top Interaksi Berita',
              style: bodyStyle(context, size: 12.5, weight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...topArticles.map((a) {
              final aViews = number(a['views']);
              final aLikes = number(a['likes']);
              final aComments = number(a['comments']);
              final score = aViews + aLikes * 2 + aComments * 2;
              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => onOpenArticle(number(a['id'])),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              str(a['title']),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: bodyStyle(
                                context,
                                size: 12.5,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$aViews view • $aLikes like • $aComments kom',
                            style: bodyStyle(context, size: 11, color: muted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: score == 0 ? 0.04 : score / maxScore,
                          minHeight: 5,
                          backgroundColor: softColor(context),
                          valueColor: AlwaysStoppedAnimation(accentColor(context)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class ManagePage extends StatefulWidget {
  final String type;
  const ManagePage(this.type, {super.key});
  @override
  State<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<ManagePage> {
  static const _itemsPerPage = 5;
  static const _articlesPerPage = 8;

  late Future<List<Json>> future;
  List<Json> _reports = const [];
  final searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  String search = '';
  String _modFilter = 'all';
  int _page = 1;
  bool busy = false;

  bool get news => widget.type == 'articles';
  bool get cats => widget.type == 'categories';
  bool get moderation => widget.type == 'moderation';
  bool get members => widget.type == 'members';
  bool get paginated => members || news;
  bool get searchable => news || moderation || members;
  String get label =>
      news ? 'Berita' : cats ? 'Kategori' : moderation ? 'Komentar' : 'Member';

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    if (page == _page) return;
    setState(() => _page = page);
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  void reload() {
    future = api.list(widget.type);
    if (moderation) {
      api.commentReports().then((rows) {
        if (mounted) setState(() => _reports = rows);
      }).catchError((_) {});
    }
  }

  bool _isMuted(Json row, String key) {
    final dt = DateTime.tryParse(str(row[key]).replaceFirst(' ', 'T'));
    return dt != null && dt.isAfter(DateTime.now());
  }

  Future<void> _dismissReport(Json rep) async {
    setState(() => busy = true);
    try {
      await api.updateReportStatus(number(rep['comment_id']), 'dismissed');
      if (mounted) {
        notice(context, 'Laporan ditandai aman & komentar dipulihkan');
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _setCommentVisibility(int commentId, bool hide) async {
    setState(() => busy = true);
    try {
      await api.setCommentStatus(commentId, hide ? 'hidden' : 'visible');
      if (mounted) {
        notice(context, hide ? 'Komentar disembunyikan' : 'Komentar dipulihkan');
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _setMemberMute(int userId, String name, int hours) async {
    setState(() => busy = true);
    try {
      await api.updateMemberStatus(userId, muteHours: hours);
      if (mounted) {
        notice(
          context,
          hours > 0
              ? '$name dibisukan selama $hours jam'
              : 'Mute komentar $name dicabut',
        );
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _setMemberActive(int userId, String name, bool active) async {
    if (!active) {
      final ok = await confirm(
        context,
        'Nonaktifkan akun?',
        'Akun "$name" akan dikeluarkan dan tidak bisa login sampai diaktifkan kembali.',
        confirmLabel: 'Nonaktifkan',
      );
      if (!ok || !mounted) return;
    }
    setState(() => busy = true);
    try {
      await api.updateMemberStatus(userId, isActive: active);
      if (mounted) {
        notice(
          context,
          active ? 'Akun $name diaktifkan' : 'Akun $name dinonaktifkan',
        );
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _deleteReportedComment(Json rep) async {
    final ok = await confirm(
      context,
      'Hapus komentar?',
      'Komentar dari ${str(rep['comment_author'])} pada berita "${str(rep['article_title'])}" akan dihapus permanen.',
    );
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      await api.request('DELETE', 'comments', id: number(rep['comment_id']));
      if (mounted) {
        notice(context, 'Komentar berhasil dihapus');
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  bool _matches(Json row, String query) {
    if (query.isEmpty) return true;
    final target = news
        ? '${row['title']} ${row['category']} ${row['author']} ${row['content']}'
        : moderation
        ? '${row['name']} ${row['title']} ${row['comment']}'
        : '${row['name']} ${row['email']}';
    return target.toLowerCase().contains(query);
  }

  Future<void> edit([Json? row]) async {
    if (news) {
      final changed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => ArticleEditor(row: row)),
      );
      if (changed == true && mounted) setState(reload);
      return;
    }
    if (!cats) return;
    final value = await showDialog<String>(
      context: context,
      builder: (_) => NameDialog(
        initial: str(row?['name']),
        title: row == null ? 'Kategori baru' : 'Edit kategori',
      ),
    );
    if (value == null || !mounted) return;
    setState(() => busy = true);
    try {
      await api.request(
        row == null ? 'POST' : 'PUT',
        'categories',
        id: row == null ? null : number(row['id']),
        body: {'name': value},
      );
      if (mounted) {
        notice(context, 'Kategori disimpan');
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(Json row) async {
    final detail = news
        ? 'Berita "${str(row['title'])}" beserta komentar dan reaksinya akan dihapus permanen. Lanjutkan?'
        : cats
        ? 'Kategori "${str(row['name'])}" akan dihapus permanen. Lanjutkan?'
        : moderation
        ? 'Komentar dari ${str(row['name'])} pada berita "${str(row['title'])}" akan dihapus permanen. Lanjutkan?'
        : 'Akun member "${str(row['name'])}" (${str(row['email'])}) akan dihapus permanen. Lanjutkan?';
    if (!await confirm(context, 'Hapus $label?', detail) || !mounted) return;
    setState(() => busy = true);
    try {
      await api.request(
        'DELETE',
        moderation ? 'comments' : widget.type,
        id: number(row['id']),
      );
      if (mounted) {
        notice(context, '$label berhasil dihapus');
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = search.trim().toLowerCase();
    final hint = news
        ? 'Cari judul atau kategori berita...'
        : moderation
        ? 'Cari pengirim, judul, atau isi komentar...'
        : 'Cari nama atau email member...';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kelola $label',
                      style: headingStyle(context, size: 23),
                    ),
                  ),
                  if (news || cats)
                    FilledButton.icon(
                      onPressed: busy ? null : () => edit(),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah'),
                    ),
                ],
              ),
              if (searchable) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: searchCtrl,
                  onChanged: (v) => setState(() {
                    search = v;
                    _page = 1;
                  }),
                  decoration: InputDecoration(
                    hintText: hint,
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
              ],
              if (moderation) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: _modFilter == 'all',
                      onSelected: (_) => setState(() => _modFilter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(
                        _reports.isEmpty
                            ? 'Dilaporkan'
                            : 'Dilaporkan (${_reports.length})',
                      ),
                      selected: _modFilter == 'reported',
                      onSelected: (_) => setState(() => _modFilter = 'reported'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: moderation && _modFilter == 'reported'
              ? _buildReportsQueue(context, query)
              : FutureBuilder<List<Json>>(
                  future: future,
                  builder: (c, s) {
                    if (s.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (s.hasError) {
                      return LoadError(s.error!, () => setState(reload));
                    }

                    final all = s.data!;
                    final rows = searchable
                        ? all.where((r) => _matches(r, query)).toList()
                        : all;

                    if (all.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: refresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 80),
                            Center(
                              child: Text(
                                'Belum ada data ${label.toLowerCase()}.',
                                style: bodyStyle(context, color: mutedColor(context)),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (rows.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 36,
                                color: subtleColor(context),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '$label tidak ditemukan untuk "${search.trim()}"',
                                textAlign: TextAlign.center,
                                style: bodyStyle(context, color: mutedColor(context)),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () {
                                  searchCtrl.clear();
                                  setState(() {
                                    search = '';
                                    _page = 1;
                                  });
                                },
                                icon: const Icon(Icons.refresh_rounded, size: 17),
                                label: const Text('Reset pencarian'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final perPage = news ? _articlesPerPage : _itemsPerPage;
                    final totalPages =
                        paginated ? (rows.length / perPage).ceil() : 1;
                    final currentPage =
                        paginated ? _page.clamp(1, totalPages) : 1;
                    final startIndex =
                        paginated ? (currentPage - 1) * perPage : 0;
                    final endIndex = paginated
                        ? (startIndex + perPage).clamp(0, rows.length)
                        : rows.length;
                    final visibleRows =
                        paginated ? rows.sublist(startIndex, endIndex) : rows;

                    final list = RefreshIndicator(
                      onRefresh: refresh,
                      child: ListView.builder(
                        controller: paginated ? _scrollCtrl : null,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: visibleRows.length,
                        itemBuilder: (c, i) {
                          final row = visibleRows[i];
                          final subtitleText = news
                              ? '${str(row['category'])} • ${formatDateTime(str(row['created_at']))}'
                              : moderation
                              ? '${str(row['title'])}\n${str(row['comment'])}'
                              : members
                              ? str(row['email'])
                              : '';

                          return EditorialCard(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: EdgeInsets.zero,
                            child: ListTile(
                              onTap: news
                                  ? () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            BasicDetail(number(row['id'])),
                                      ),
                                    )
                                  : null,
                              leading: Icon(
                                news
                                    ? Icons.article_outlined
                                    : cats
                                    ? Icons.tag_outlined
                                    : moderation
                                    ? Icons.chat_bubble_outline
                                    : Icons.person_outline,
                                size: 20,
                                color: mutedColor(context),
                              ),
                              title: Text(
                                str(news ? row['title'] : row['name']),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: bodyStyle(context, weight: FontWeight.w600),
                              ),
                              subtitle: subtitleText.isEmpty
                                  ? null
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          subtitleText,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: bodyStyle(
                                            context,
                                            size: 12.5,
                                            color: mutedColor(context),
                                          ),
                                        ),
                                        if (moderation &&
                                            (row['is_hidden'] == true ||
                                                str(row['status']) == 'hidden'))
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Text(
                                              'Disembunyikan dari pembaca',
                                              style: bodyStyle(
                                                context,
                                                size: 11.5,
                                                weight: FontWeight.w700,
                                                color: const Color(0xFFD97706),
                                              ),
                                            ),
                                          ),
                                        if (moderation &&
                                            number(row['report_count']) > 0)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Text(
                                              '${number(row['report_count'])} laporan terbuka',
                                              style: bodyStyle(
                                                context,
                                                size: 11.5,
                                                weight: FontWeight.w700,
                                                color: dangerColor(context),
                                              ),
                                            ),
                                          ),
                                        if (members &&
                                            (row['is_active'] == false ||
                                                _isMuted(row, 'muted_until') ||
                                                number(row['report_count']) > 0))
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Text(
                                              [
                                                if (row['is_active'] == false)
                                                  'Nonaktif',
                                                if (_isMuted(row, 'muted_until'))
                                                  'Mute hingga ${formatDateTime(str(row['muted_until']))}',
                                                if (number(row['report_count']) > 0)
                                                  '${number(row['report_count'])} laporan',
                                              ].join(' • '),
                                              style: bodyStyle(
                                                context,
                                                size: 11.5,
                                                weight: FontWeight.w700,
                                                color: dangerColor(context),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                              trailing: PopupMenuButton<String>(
                                enabled: !busy,
                                onSelected: (v) {
                                  if (v == 'edit') {
                                    edit(row);
                                  } else if (v == 'toggle_hide') {
                                    final hidden =
                                        row['is_hidden'] == true ||
                                        str(row['status']) == 'hidden';
                                    _setCommentVisibility(
                                      number(row['id']),
                                      !hidden,
                                    );
                                  } else if (v == 'mute') {
                                    _setMemberMute(
                                      number(row['id']),
                                      str(row['name']),
                                      _isMuted(row, 'muted_until') ? 0 : 24,
                                    );
                                  } else if (v == 'active') {
                                    _setMemberActive(
                                      number(row['id']),
                                      str(row['name']),
                                      row['is_active'] == false,
                                    );
                                  } else {
                                    remove(row);
                                  }
                                },
                                itemBuilder: (_) => [
                                  if (news || cats)
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit'),
                                    ),
                                  if (moderation)
                                    PopupMenuItem(
                                      value: 'toggle_hide',
                                      child: Text(
                                        (row['is_hidden'] == true ||
                                                str(row['status']) == 'hidden')
                                            ? 'Pulihkan'
                                            : 'Sembunyikan',
                                      ),
                                    ),
                                  if (members) ...[
                                    PopupMenuItem(
                                      value: 'mute',
                                      child: Text(
                                        _isMuted(row, 'muted_until')
                                            ? 'Buka mute'
                                            : 'Mute 24 jam',
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'active',
                                      child: Text(
                                        row['is_active'] == false
                                            ? 'Aktifkan akun'
                                            : 'Nonaktifkan akun',
                                      ),
                                    ),
                                  ],
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Hapus'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );

                    if (!paginated) return list;
                    return Column(
                      children: [
                        Expanded(child: list),
                        PaginationBar(
                          currentPage: currentPage,
                          totalPages: totalPages,
                          startIndex: startIndex,
                          endIndex: endIndex,
                          totalItems: rows.length,
                          itemLabel: news ? 'berita' : 'member',
                          onPageChanged: _goToPage,
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildReportsQueue(BuildContext context, String query) {
    final filteredReps = query.isEmpty
        ? _reports
        : _reports.where((rep) {
            final reasonsText = ((rep['reasons'] as List?) ?? const [])
                .map((e) => '${e['reason']} ${e['reporter_name']} ${e['note']}')
                .join(' ');
            return '${rep['comment_author']} ${rep['article_title']} ${rep['comment_text']} $reasonsText'
                .toLowerCase()
                .contains(query);
          }).toList();

    if (filteredReps.isEmpty) {
      return Center(
        child: Text(
          _reports.isEmpty
              ? 'Tidak ada laporan komentar terbuka.'
              : 'Laporan tidak ditemukan untuk "${search.trim()}"',
          style: bodyStyle(context, color: mutedColor(context)),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: filteredReps.length,
        itemBuilder: (_, i) {
          final rep = filteredReps[i];
          final commentId = number(rep['comment_id']);
          final authorId = number(rep['comment_user_id']);
          final authorName = str(rep['comment_author']);
          final count = number(rep['report_count']);
          final isHidden = str(rep['comment_status']) == 'hidden';
          final authorActive = rep['author_is_active'] != false;
          final authorMuted = _isMuted(rep, 'author_muted_until');
          final reasons = ((rep['reasons'] as List?) ?? const [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();

          return EditorialCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    FBadge(
                      variant: FBadgeVariant.destructive,
                      child: Text('$count laporan'),
                    ),
                    if (isHidden) ...[
                      const SizedBox(width: 6),
                      FBadge(
                        variant: FBadgeVariant.secondary,
                        child: Text(
                          str(rep['hidden_reason']) == 'auto'
                              ? 'Auto-hide'
                              : 'Disembunyikan',
                        ),
                      ),
                    ],
                    if (!authorActive || authorMuted) ...[
                      const SizedBox(width: 6),
                      Text(
                        !authorActive ? 'Nonaktif' : 'Mute',
                        style: bodyStyle(
                          context,
                          size: 11,
                          weight: FontWeight.w700,
                          color: mutedColor(context),
                        ),
                      ),
                    ],
                    const Spacer(),
                    PopupMenuButton<String>(
                      enabled: !busy,
                      padding: EdgeInsets.zero,
                      onSelected: (v) {
                        if (v == 'mute') {
                          _setMemberMute(authorId, authorName, authorMuted ? 0 : 24);
                        } else if (v == 'active') {
                          _setMemberActive(authorId, authorName, !authorActive);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'mute',
                          child: Text(
                            authorMuted ? 'Buka mute akun' : 'Mute komentar 24 jam',
                          ),
                        ),
                        PopupMenuItem(
                          value: 'active',
                          child: Text(
                            authorActive ? 'Nonaktifkan akun' : 'Aktifkan akun',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$authorName • ${str(rep['article_title'])}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bodyStyle(
                    context,
                    size: 12,
                    weight: FontWeight.w600,
                    color: mutedColor(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  str(rep['comment_text']),
                  style: bodyStyle(context, size: 13.5, height: 1.45),
                ),
                const SizedBox(height: 8),
                ...reasons.map((item) {
                  final note = str(item['note']).trim();
                  return Text(
                    '• ${str(item['reason'])} (${str(item['reporter_name'])})${note.isEmpty ? '' : ': "$note"'}',
                    style: bodyStyle(context, size: 11.5, color: mutedColor(context)),
                  );
                }),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton(
                      onPressed: busy ? null : () => _dismissReport(rep),
                      child: const Text('Tandai aman'),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                      ),
                      onPressed: busy
                          ? null
                          : () => _setCommentVisibility(commentId, !isHidden),
                      child: Text(isHidden ? 'Pulihkan' : 'Sembunyikan'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: dangerColor(context),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 36),
                      ),
                      onPressed: busy ? null : () => _deleteReportedComment(rep),
                      child: const Text('Hapus'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class NameDialog extends StatefulWidget {
  final String initial, title;
  const NameDialog({super.key, required this.initial, required this.title});
  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  late final ctrl = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: ctrl,
      maxLength: 60,
      decoration: const InputDecoration(labelText: 'Nama'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, ctrl.text),
        child: const Text('Simpan'),
      ),
    ],
  );
}

class ArticleEditor extends StatefulWidget {
  final Json? row;
  const ArticleEditor({super.key, this.row});
  @override
  State<ArticleEditor> createState() => _ArticleEditorState();
}

class _ArticleEditorState extends State<ArticleEditor> {
  static const _maxSlides = 10;
  static final _localImageRe = RegExp(
    r'^uploads\/[a-zA-Z0-9_-]+\.(jpg|jpeg|png|webp)$',
  );

  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: str(widget.row?['title']));
  late final content = TextEditingController(text: str(widget.row?['content']));
  final urlCtrl = TextEditingController();
  late final List<String> _slides = widget.row == null
      ? <String>[]
      : List<String>.from(articleImages(widget.row!));
  late Future<List<Json>> cats;
  int? category;
  bool isBreaking = false;
  bool busy = false;
  bool uploading = false;
  String uploadStatus = '';

  @override
  void initState() {
    super.initState();
    category = widget.row == null ? null : number(widget.row!['category_id']);
    isBreaking = widget.row != null && isBreakingArticle(widget.row!);
    cats = api.list('categories');
  }

  @override
  void dispose() {
    title.dispose();
    content.dispose();
    urlCtrl.dispose();
    super.dispose();
  }

  bool _isValidImageUrl(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty || clean.length > 500) return false;
    if (_localImageRe.hasMatch(clean)) return true;
    final uri = Uri.tryParse(clean);
    return uri != null &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.hasAuthority;
  }

  Future<void> pickImages() async {
    final remaining = _maxSlides - _slides.length;
    if (remaining <= 0) {
      notice(context, 'Maksimal $_maxSlides slide gambar per berita.');
      return;
    }
    final picked = await ImagePicker().pickMultiImage(
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked.isEmpty || !mounted) return;
    final targets = picked.take(remaining).toList();
    if (picked.length > remaining) {
      notice(
        context,
        'Hanya $remaining gambar pertama yang diunggah (maks. $_maxSlides slide).',
      );
    }
    setState(() {
      uploading = true;
      uploadStatus = 'Mengunggah 1/${targets.length}...';
    });
    int okCount = 0;
    Object? lastError;
    for (var i = 0; i < targets.length; i++) {
      if (!mounted) return;
      setState(() => uploadStatus = 'Mengunggah ${i + 1}/${targets.length}...');
      try {
        final bytes = await targets[i].readAsBytes();
        final path = await api.uploadImage(bytes, targets[i].name);
        if (!mounted) return;
        setState(() => _slides.add(path));
        okCount++;
      } catch (e) {
        lastError = e;
      }
    }
    if (!mounted) return;
    setState(() {
      uploading = false;
      uploadStatus = '';
    });
    if (okCount > 0 && lastError == null) {
      notice(context, '$okCount gambar berhasil ditambahkan ke slide');
    } else if (okCount > 0) {
      notice(
        context,
        '$okCount berhasil, sebagian gagal: ${'$lastError'.replaceFirst('Exception: ', '')}',
      );
    } else if (lastError != null) {
      notice(context, lastError);
    }
  }

  void addImageUrl() {
    if (_slides.length >= _maxSlides) {
      notice(context, 'Maksimal $_maxSlides slide gambar per berita.');
      return;
    }
    final url = urlCtrl.text.trim();
    if (!_isValidImageUrl(url)) {
      notice(context, 'Masukkan URL gambar HTTPS atau path uploads/... yang valid');
      return;
    }
    setState(() {
      _slides.add(url);
      urlCtrl.clear();
    });
  }

  void moveSlide(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _slides.length) return;
    setState(() {
      final item = _slides.removeAt(index);
      _slides.insert(target, item);
    });
  }

  void removeSlide(int index) => setState(() => _slides.removeAt(index));

  Future<void> preview(List<Json> rows) async {
    String categoryName = 'Tanpa kategori';
    for (final r in rows) {
      if (number(r['id']) == category) {
        categoryName = str(r['name']);
        break;
      }
    }
    final draft = <String, dynamic>{
      'category': categoryName,
      'title': title.text.trim().isEmpty
          ? '(Judul berita belum diisi)'
          : title.text.trim(),
      'author': str(api.user?['name']).isEmpty
          ? 'Redaksi'
          : str(api.user?['name']),
      'created_at': DateTime.now().toIso8601String(),
      'is_breaking': isBreaking,
      'image_url': _slides.isEmpty ? '' : _slides.first,
      'images': List<String>.from(_slides),
      'content': content.text.trim().isEmpty
          ? '(Isi berita belum ditulis.)'
          : content.text.trim(),
    };
    final publishNow = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _ArticlePreviewPage(article: draft)),
    );
    if (publishNow == true && mounted) await save();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await api.request(
        widget.row == null ? 'POST' : 'PUT',
        'articles',
        id: widget.row == null ? null : number(widget.row!['id']),
        body: {
          'title': title.text,
          'content': content.text,
          'image_url': _slides.isEmpty ? '' : _slides.first,
          'images': _slides,
          'category_id': category,
          'is_breaking': isBreaking,
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Json>>(
    future: cats,
    builder: (c, s) {
      final rows = s.data ?? const <Json>[];
      final selected = rows.any((r) => number(r['id']) == category)
          ? category
          : null;
      final ready = s.connectionState == ConnectionState.done && !s.hasError;

      return Scaffold(
        appBar: AppBar(
          title: Text(widget.row == null ? 'Tulis berita' : 'Edit berita'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: borderColor(context)),
          ),
        ),
        body: s.connectionState != ConnectionState.done
            ? const Center(child: CircularProgressIndicator())
            : s.hasError
            ? LoadError(
                s.error!,
                () => setState(() => cats = api.list('categories')),
              )
            : Form(
                key: form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                  children: [
                    Text('Ruang redaksi', style: headingStyle(context, size: 24)),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: title,
                      maxLength: 180,
                      decoration: const InputDecoration(labelText: 'Judul berita'),
                      validator: (v) => (v ?? '').trim().length < 5
                          ? 'Minimal 5 karakter'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: selected,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: rows
                          .map(
                            (r) => DropdownMenuItem(
                              value: number(r['id']),
                              child: Text(str(r['name'])),
                            ),
                          )
                          .toList(),
                      onChanged: (busy || uploading)
                          ? null
                          : (v) => setState(() => category = v),
                      validator: (v) => v == null ? 'Pilih kategori' : null,
                    ),
                    const SizedBox(height: 12),
                    EditorialCard(
                      padding: EdgeInsets.zero,
                      child: SwitchListTile(
                        secondary: Icon(
                          Icons.bolt_rounded,
                          color: dangerColor(context),
                        ),
                        title: Text(
                          'Tandai sebagai Breaking News',
                          style: bodyStyle(context, weight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Kirim notifikasi in-app ke member yang mengaktifkan Breaking News.',
                          style: bodyStyle(
                            context,
                            size: 12,
                            color: mutedColor(context),
                          ),
                        ),
                        value: isBreaking,
                        onChanged: (busy || uploading)
                            ? null
                            : (v) => setState(() => isBreaking = v),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Slide gambar',
                            style: headingStyle(context, size: 15.5),
                          ),
                        ),
                        Text(
                          '${_slides.length}/$_maxSlides',
                          style: bodyStyle(
                            context,
                            size: 12,
                            color: mutedColor(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    NewsCarousel(_slides, height: 180),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: urlCtrl,
                            enabled: !busy && !uploading,
                            decoration: const InputDecoration(
                              hintText: 'Tempel URL gambar HTTPS...',
                            ),
                            onSubmitted: (_) => addImageUrl(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: (busy || uploading) ? null : addImageUrl,
                          icon: const Icon(Icons.add_link_rounded, size: 18),
                          label: const Text('Tambah'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: (busy || uploading) ? null : pickImages,
                      icon: uploading
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_photo_alternate_outlined, size: 18),
                      label: Text(
                        uploading
                            ? uploadStatus
                            : 'Pilih gambar dari galeri / direktori',
                      ),
                    ),
                    if (_slides.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ...List.generate(_slides.length, (i) {
                        final url = _slides[i];
                        final slideLabel = url.startsWith('uploads/')
                            ? 'Upload lokal • ${url.split('/').last}'
                            : url;
                        return EditorialCard(
                          key: ValueKey('slide-$i-$url'),
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 64,
                                child: NewsImage(url, height: 48, radius: 8),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      i == 0 ? 'Slide 1 • Sampul' : 'Slide ${i + 1}',
                                      style: bodyStyle(
                                        context,
                                        size: 12.5,
                                        weight: FontWeight.w700,
                                        color: i == 0
                                            ? accentColor(context)
                                            : titleColor(context),
                                      ),
                                    ),
                                    Text(
                                      slideLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: bodyStyle(
                                        context,
                                        size: 11.5,
                                        color: mutedColor(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Geser ke atas',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                                onPressed: (busy || uploading || i == 0)
                                    ? null
                                    : () => moveSlide(i, -1),
                              ),
                              IconButton(
                                tooltip: 'Geser ke bawah',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                                onPressed:
                                    (busy || uploading || i == _slides.length - 1)
                                    ? null
                                    : () => moveSlide(i, 1),
                              ),
                              IconButton(
                                tooltip: 'Hapus slide',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete_outline, size: 18),
                                onPressed: (busy || uploading)
                                    ? null
                                    : () => removeSlide(i),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: content,
                      minLines: 8,
                      maxLines: 15,
                      maxLength: 20000,
                      decoration: const InputDecoration(
                        labelText: 'Isi berita',
                        alignLabelWithHint: true,
                      ),
                      validator: (v) => (v ?? '').trim().length < 20
                          ? 'Minimal 20 karakter'
                          : null,
                    ),
                  ],
                ),
              ),
        bottomNavigationBar: ready
            ? Container(
                decoration: BoxDecoration(
                  color: cardColor(context),
                  border: Border(top: BorderSide(color: borderColor(context))),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: (busy || uploading)
                                ? null
                                : () => preview(rows),
                            icon: const Icon(Icons.visibility_outlined, size: 18),
                            label: const Text('Preview'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: (busy || uploading) ? null : save,
                            icon: const Icon(Icons.publish_rounded, size: 18),
                            label: Text(busy ? 'Menyimpan...' : 'Terbitkan'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : null,
      );
    },
  );
}

class _ArticlePreviewPage extends StatelessWidget {
  final Json article;
  const _ArticlePreviewPage({required this.article});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Pratinjau berita'),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: borderColor(context)),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        EditorialCard(
          margin: const EdgeInsets.only(bottom: 18),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          color: softColor(context),
          child: Row(
            children: [
              Icon(Icons.visibility_outlined, color: accentColor(context), size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Mode Pratinjau — Berita ini belum diterbitkan.',
                  style: bodyStyle(context, size: 12.5, weight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        ArticleBody(article),
      ],
    ),
    bottomNavigationBar: Container(
      decoration: BoxDecoration(
        color: cardColor(context),
        border: Border(top: BorderSide(color: borderColor(context))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Kembali edit'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.publish_rounded, size: 18),
                  label: const Text('Terbitkan'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
