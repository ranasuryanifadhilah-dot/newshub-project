import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'api.dart';
import 'ui.dart';
import 'reader.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  late Future<Json> future;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = api.request('GET', 'stats');
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
    future: future,
    builder: (c, s) {
      if (s.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (s.hasError) return LoadError(s.error!, () => setState(reload));
      final data = Map<String, dynamic>.from(s.data!['data'] as Map);
      const keys = ['articles', 'categories', 'members', 'comments', 'reactions'];
      const labels = ['Berita', 'Kategori', 'Member', 'Komentar', 'Reaksi'];
      const icons = [
        Icons.newspaper,
        Icons.category,
        Icons.people,
        Icons.chat_bubble_outline,
        Icons.thumb_up_alt_outlined,
      ];
      final barColors = [
        cherryPrimary,
        blue,
        const Color(0xFF0D9488),
        const Color(0xFFD97706),
        const Color(0xFF6366F1),
      ];
      final metrics = List.generate(
        keys.length,
        (i) => _ChartItem(
          label: labels[i],
          value: number(data[keys[i]]),
          color: barColors[i],
        ),
      );

      final rawCats = (data['by_category'] as List?) ?? const [];
      final catPalette = [
        cherryPrimary,
        blue,
        cherryHighlight,
        const Color(0xFF0D9488),
        const Color(0xFFD97706),
        const Color(0xFF6366F1),
        const Color(0xFFEC4899),
      ];
      final catItems = <_ChartItem>[];
      for (var i = 0; i < rawCats.length; i++) {
        final row = Map<String, dynamic>.from(rawCats[i] as Map);
        catItems.add(
          _ChartItem(
            label: str(row['name']),
            value: number(row['total']),
            color: catPalette[i % catPalette.length],
          ),
        );
      }

      final topArticles = ((data['top_articles'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark(context) ? darkSoft : ink,
                borderRadius: BorderRadius.circular(24),
                border: isDark(context)
                    ? Border.all(color: darkBorder)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'REDAKSI / CONTROL CENTER',
                    style: TextStyle(color: Colors.white70, letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Halo, ${api.user?['name']}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Kelola konten dan komunitas NewsHub.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Ringkasan portal',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: titleColor(context),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: () => setState(reload),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _PortalBarChartCard(items: metrics),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.25,
              children: List.generate(
                keys.length,
                (i) => Card(
                  color: cardColor(context),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icons[i], color: barColors[i]),
                        Text(
                          '${data[keys[i]]}',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: titleColor(context),
                          ),
                        ),
                        Text(
                          labels[i],
                          style: TextStyle(color: mutedColor(context)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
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
            if (number(data['open_reports']) > 0) ...[
              const SizedBox(height: 12),
              Card(
                color: cardColor(context),
                elevation: 0.5,
                child: ListTile(
                  leading: const Icon(
                    Icons.flag_rounded,
                    color: Color(0xFFDC2626),
                  ),
                  title: Text(
                    '${number(data['open_reports'])} laporan komentar perlu ditinjau',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Buka tab Komentar lalu pilih filter Dilaporkan.',
                    style: TextStyle(fontSize: 12, color: mutedColor(context)),
                  ),
                ),
              ),
            ],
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

class _PortalBarChartCard extends StatelessWidget {
  final List<_ChartItem> items;
  const _PortalBarChartCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final maxVal = items.fold<int>(
      1,
      (prev, e) => e.value > prev ? e.value : prev,
    );
    final muted = mutedColor(context);
    final titleInk = titleColor(context);

    return Card(
      color: cardColor(context),
      elevation: 0.5,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.bar_chart_rounded,
                  size: 20,
                  color: accentColor(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Grafik Ringkasan Portal',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: titleInk,
                    ),
                  ),
                ),
                Text(
                  'Total entitas',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => SizedBox(
                height: 168,
                child: Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _BarGridPainter(
                                gridColor: borderColor(context),
                              ),
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: items.map((item) {
                              final ratio = (item.value / maxVal) * t;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${item.value}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: titleInk,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Flexible(
                                        child: LayoutBuilder(
                                          builder: (_, box) {
                                            final maxH = box.maxHeight;
                                            final barH = item.value == 0
                                                ? 4.0
                                                : math.max(8.0, maxH * ratio);
                                            return Align(
                                              alignment: Alignment.bottomCenter,
                                              child: Container(
                                                width: 28,
                                                height: barH,
                                                decoration: BoxDecoration(
                                                  color: item.value == 0
                                                      ? item.color.withValues(
                                                          alpha: 0.25,
                                                        )
                                                      : item.color,
                                                  borderRadius:
                                                      const BorderRadius.vertical(
                                                        top: Radius.circular(8),
                                                      ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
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
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: muted,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarGridPainter extends CustomPainter {
  final Color gridColor;
  const _BarGridPainter({required this.gridColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    const steps = 4;
    for (var i = 0; i <= steps; i++) {
      final y = (size.height / steps) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BarGridPainter oldDelegate) =>
      oldDelegate.gridColor != gridColor;
}

class _CategoryDonutCard extends StatelessWidget {
  final List<_ChartItem> items;
  final int totalArticles;
  const _CategoryDonutCard({required this.items, required this.totalArticles});

  @override
  Widget build(BuildContext context) {
    final titleInk = titleColor(context);
    final muted = mutedColor(context);
    final sum = items.fold<int>(0, (p, e) => p + e.value);

    return Card(
      color: cardColor(context),
      elevation: 0.5,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.pie_chart_rounded,
                  size: 20,
                  color: accentColor(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Distribusi Berita per Kategori',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: titleInk,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (items.isEmpty || sum == 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada artikel pada kategori mana pun.',
                  style: TextStyle(color: muted),
                ),
              )
            else
              Row(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, _) => SizedBox(
                      width: 118,
                      height: 118,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size.square(118),
                            painter: _DonutPainter(
                              items: items,
                              total: sum,
                              progress: t,
                              trackColor: softColor(context),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$totalArticles',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: titleInk,
                                ),
                              ),
                              Text(
                                'Berita',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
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
                                width: 10,
                                height: 10,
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
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: titleInk,
                                  ),
                                ),
                              ),
                              Text(
                                '${item.value} ($pct%)',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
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
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<_ChartItem> items;
  final int total;
  final double progress;
  final Color trackColor;
  const _DonutPainter({
    required this.items,
    required this.total,
    required this.progress,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = 18.0;
    final radius = (math.min(size.width, size.height) - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    if (total <= 0) return;
    var startAngle = -math.pi / 2;
    final totalSweep = math.pi * 2 * progress;
    var drawn = 0.0;

    for (final item in items) {
      if (item.value <= 0) continue;
      final fullSlice = (item.value / total) * math.pi * 2;
      final remaining = totalSweep - drawn;
      if (remaining <= 0) break;
      final sweep = math.min(fullSlice, remaining);
      final paint = Paint()
        ..color = item.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
      drawn += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.total != total ||
      oldDelegate.trackColor != trackColor;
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
    final titleInk = titleColor(context);
    final muted = mutedColor(context);
    final segments = [
      _ChartItem(label: 'Like', value: likes, color: const Color(0xFF2563EB)),
      _ChartItem(
        label: 'Dislike',
        value: dislikes,
        color: const Color(0xFFDC2626),
      ),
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

    return Card(
      color: cardColor(context),
      elevation: 0.5,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.insights_rounded,
                  size: 20,
                  color: accentColor(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Interaksi Komunitas & Berita Populer',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: titleInk,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 12,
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
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: s.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${s.label}: ${s.value}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
            if (topArticles.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Text(
                'Top Interaksi Berita',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: titleInk,
                ),
              ),
              const SizedBox(height: 8),
              ...topArticles.map((a) {
                final aViews = number(a['views']);
                final aLikes = number(a['likes']);
                final aComments = number(a['comments']);
                final score = aViews + aLikes * 2 + aComments * 2;
                final ratio = score / maxScore;
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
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
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: titleInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$aViews view • $aLikes like • $aComments kom',
                              style: TextStyle(fontSize: 11, color: muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: score == 0 ? 0.04 : ratio,
                            minHeight: 7,
                            backgroundColor: softColor(context),
                            valueColor: AlwaysStoppedAnimation(
                              accentColor(context),
                            ),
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
        notice(
          context,
          hide ? 'Komentar disembunyikan' : 'Komentar dipulihkan',
        );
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

    final ok = await confirm(context, 'Hapus $label?', detail);
    if (!ok || !mounted) return;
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
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kelola $label',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: titleColor(context),
                      ),
                    ),
                  ),
                  if (news || cats)
                    FilledButton.icon(
                      onPressed: busy ? null : () => edit(),
                      icon: const Icon(Icons.add),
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
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: search.isNotEmpty
                        ? IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.close_rounded),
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
              ? (() {
                  final filteredReps = query.isEmpty
                      ? _reports
                      : _reports
                            .where((rep) {
                              final reasonsText = ((rep['reasons'] as List?) ??
                                      const [])
                                  .map(
                                    (e) =>
                                        '${e['reason']} ${e['reporter_name']} ${e['note']}',
                                  )
                                  .join(' ');
                              return '${rep['comment_author']} ${rep['article_title']} ${rep['comment_text']} $reasonsText'
                                  .toLowerCase()
                                  .contains(query);
                            })
                            .toList();
                  if (filteredReps.isEmpty) {
                    return Center(
                      child: Text(
                        _reports.isEmpty
                            ? 'Tidak ada laporan komentar terbuka.'
                            : 'Laporan tidak ditemukan untuk "${search.trim()}"',
                        style: TextStyle(color: mutedColor(context)),
                      ),
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: refresh,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      itemCount: filteredReps.length,
                      itemBuilder: (_, i) {
                        final rep = filteredReps[i];
                        final commentId = number(rep['comment_id']);
                        final authorId = number(rep['comment_user_id']);
                        final authorName = str(rep['comment_author']);
                        final count = number(rep['report_count']);
                        final isHidden =
                            str(rep['comment_status']) == 'hidden';
                        final authorActive = rep['author_is_active'] != false;
                        final authorMuted =
                            _isMuted(rep, 'author_muted_until');
                        final reasons = ((rep['reasons'] as List?) ?? const [])
                            .map((e) => Map<String, dynamic>.from(e as Map))
                            .toList();
                        return Card(
                          color: cardColor(context),
                          elevation: 0.5,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0x1ADC2626),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.flag_rounded,
                                            size: 13,
                                            color: Color(0xFFDC2626),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '$count laporan',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFFDC2626),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isHidden) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0x1FD97706),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          str(rep['hidden_reason']) == 'auto'
                                              ? 'Auto-hide'
                                              : 'Disembunyikan',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFFD97706),
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (!authorActive || authorMuted) ...[
                                      const SizedBox(width: 6),
                                      Text(
                                        !authorActive ? 'Nonaktif' : 'Mute',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                    const Spacer(),
                                    PopupMenuButton<String>(
                                      enabled: !busy,
                                      padding: EdgeInsets.zero,
                                      onSelected: (v) {
                                        if (v == 'mute') {
                                          _setMemberMute(
                                            authorId,
                                            authorName,
                                            authorMuted ? 0 : 24,
                                          );
                                        } else if (v == 'active') {
                                          _setMemberActive(
                                            authorId,
                                            authorName,
                                            !authorActive,
                                          );
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        PopupMenuItem(
                                          value: 'mute',
                                          child: Text(
                                            authorMuted
                                                ? 'Buka mute akun'
                                                : 'Mute komentar 24 jam',
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'active',
                                          child: Text(
                                            authorActive
                                                ? 'Nonaktifkan akun'
                                                : 'Aktifkan akun',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '$authorName • ${str(rep['article_title'])}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: mutedColor(context),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(str(rep['comment_text'])),
                                const SizedBox(height: 6),
                                ...reasons.map((item) {
                                  final note = str(item['note']).trim();
                                  return Text(
                                    '• ${str(item['reason'])} (${str(item['reporter_name'])})${note.isEmpty ? '' : ': "$note"'}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: mutedColor(context),
                                    ),
                                  );
                                }),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed: busy
                                          ? null
                                          : () => _dismissReport(rep),
                                      child: const Text('Tandai aman'),
                                    ),
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 36),
                                      ),
                                      onPressed: busy
                                          ? null
                                          : () => _setCommentVisibility(
                                              commentId,
                                              !isHidden,
                                            ),
                                      child: Text(
                                        isHidden ? 'Pulihkan' : 'Sembunyikan',
                                      ),
                                    ),
                                    FilledButton.tonal(
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            const Color(0x1ADC2626),
                                        foregroundColor:
                                            const Color(0xFFDC2626),
                                        minimumSize: const Size(0, 36),
                                      ),
                                      onPressed: busy
                                          ? null
                                          : () => _deleteReportedComment(rep),
                                      child: const Text('Hapus'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                })()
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
                      Center(child: Text('Belum ada data ${label.toLowerCase()}.')),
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
                          size: 42,
                          color: subtleColor(context),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '$label tidak ditemukan untuk "${search.trim()}"',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: mutedColor(context)),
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
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Reset pencarian'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final totalPages = paginated
                  ? (rows.length / _itemsPerPage).ceil()
                  : 1;
              final currentPage = paginated ? _page.clamp(1, totalPages) : 1;
              final startIndex =
                  paginated ? (currentPage - 1) * _itemsPerPage : 0;
              final endIndex = paginated
                  ? (startIndex + _itemsPerPage).clamp(0, rows.length)
                  : rows.length;
              final visibleRows =
                  paginated ? rows.sublist(startIndex, endIndex) : rows;

              final list = RefreshIndicator(
                onRefresh: refresh,
                child: ListView.builder(
                  controller: paginated ? _scrollCtrl : null,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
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

                    return Card(
                      color: cardColor(context),
                      elevation: 0.5,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: news
                            ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BasicDetail(number(row['id'])),
                                ),
                              )
                            : null,
                        leading: Icon(
                          news
                              ? Icons.article_outlined
                              : cats
                              ? Icons.category_outlined
                              : moderation
                              ? Icons.chat_outlined
                              : Icons.person_outline,
                          color: accentColor(context),
                        ),
                        title: Text(
                          str(news ? row['title'] : row['name']),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: subtitleText.isEmpty
                            ? null
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    subtitleText,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (moderation &&
                                      (row['is_hidden'] == true ||
                                          str(row['status']) == 'hidden'))
                                    const Padding(
                                      padding: EdgeInsets.only(top: 4),
                                      child: Text(
                                        'Disembunyikan dari pembaca',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFD97706),
                                        ),
                                      ),
                                    ),
                                  if (moderation &&
                                      number(row['report_count']) > 0)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        '${number(row['report_count'])} laporan terbuka',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFDC2626),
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
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFDC2626),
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
                              _setCommentVisibility(number(row['id']), !hidden);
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

  void removeSlide(int index) {
    setState(() => _slides.removeAt(index));
  }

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
    if (publishNow == true && mounted) {
      await save();
    }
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
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  children: [
                    const Text(
                      'Ruang redaksi',
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                    ),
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
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(
                        Icons.bolt_rounded,
                        color: Color(0xFFDC2626),
                      ),
                      title: const Text(
                        'Tandai sebagai Breaking News',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Kirim notifikasi in-app ke member yang mengaktifkan Breaking News.',
                        style: TextStyle(
                          fontSize: 12,
                          color: mutedColor(context),
                        ),
                      ),
                      value: isBreaking,
                      onChanged: (busy || uploading)
                          ? null
                          : (v) => setState(() => isBreaking = v),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Slide gambar',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: titleColor(context),
                            ),
                          ),
                        ),
                        Text(
                          '${_slides.length}/$_maxSlides',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: mutedColor(context),
                            fontWeight: FontWeight.w600,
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
                        FilledButton.tonalIcon(
                          onPressed: (busy || uploading) ? null : addImageUrl,
                          icon: const Icon(Icons.add_link_rounded),
                          label: const Text('Tambah'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: (busy || uploading) ? null : pickImages,
                      icon: uploading
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_photo_alternate_outlined),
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
                        final label = url.startsWith('uploads/')
                            ? 'Upload lokal • ${url.split('/').last}'
                            : url;
                        return Card(
                          key: ValueKey('slide-$i-$url'),
                          color: cardColor(context),
                          elevation: 0.5,
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 68,
                                  child: NewsImage(url, height: 50),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        i == 0
                                            ? 'Slide 1 • Sampul'
                                            : 'Slide ${i + 1}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: i == 0
                                              ? accentColor(context)
                                              : titleColor(context),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: mutedColor(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Geser ke atas',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.arrow_upward_rounded,
                                    size: 19,
                                  ),
                                  onPressed: (busy || uploading || i == 0)
                                      ? null
                                      : () => moveSlide(i, -1),
                                ),
                                IconButton(
                                  tooltip: 'Geser ke bawah',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.arrow_downward_rounded,
                                    size: 19,
                                  ),
                                  onPressed:
                                      (busy ||
                                          uploading ||
                                          i == _slides.length - 1)
                                      ? null
                                      : () => moveSlide(i, 1),
                                ),
                                IconButton(
                                  tooltip: 'Hapus slide',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 19,
                                  ),
                                  onPressed: (busy || uploading)
                                      ? null
                                      : () => removeSlide(i),
                                ),
                              ],
                            ),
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
                  color: paperColor(context),
                  border: Border(top: BorderSide(color: borderColor(context))),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                            ),
                            onPressed: (busy || uploading)
                                ? null
                                : () => preview(rows),
                            icon: const Icon(Icons.visibility_outlined),
                            label: const Text('Preview'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: (busy || uploading) ? null : save,
                            icon: const Icon(Icons.publish),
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
    appBar: AppBar(title: const Text('Pratinjau berita')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            color: softColor(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor(context)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.visibility_outlined,
                color: accentColor(context),
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Mode Pratinjau — Berita ini belum diterbitkan.',
                  style: TextStyle(
                    color: titleColor(context),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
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
        color: paperColor(context),
        border: Border(top: BorderSide(color: borderColor(context))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Kembali edit'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.publish),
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