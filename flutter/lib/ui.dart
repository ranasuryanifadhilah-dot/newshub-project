import 'package:material_ui/material_ui.dart';
import 'api.dart';
import 'package:flutter/services.dart';

const ink = Color(0xFF14213D);
const blue = Color(0xFF2563EB);
const paper = Color(0xFFF1F5F9);

final newsTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: blue),
  scaffoldBackgroundColor: paper,
  appBarTheme: const AppBarTheme(backgroundColor: paper, foregroundColor: ink),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
  ),
);

void notice(BuildContext c, Object x) => ScaffoldMessenger.of(c).showSnackBar(
  SnackBar(content: Text('$x'.replaceFirst('Exception: ', ''))),
);

Future<bool> confirm(BuildContext c, String title, String text) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    ) ??
    false;

String formatTime(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return '';
  final dt = DateTime.tryParse(text.replaceFirst(' ', 'T'));
  if (dt == null) return text.split(' ').first;

  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds >= 0 && diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes >= 1 && diff.inMinutes < 60) {
    return '${diff.inMinutes} mnt lalu';
  }
  if (diff.inHours >= 1 && diff.inHours < 24) {
    return '${diff.inHours} jam lalu';
  }
  if (diff.inDays >= 1 && diff.inDays < 7) {
    return '${diff.inDays} hari lalu';
  }

  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}

List<String> articleImages(Json a) {
  final raw = a['images'];
  final list = <String>[];
  if (raw is List) {
    for (final item in raw) {
      final url = str(item).trim();
      if (url.isNotEmpty) list.add(url);
    }
  }
  if (list.isEmpty) {
    final single = str(a['image_url']).trim();
    if (single.isNotEmpty) list.add(single);
  }
  return list;
}

class NewsImage extends StatelessWidget {
  final String url;
  final double height;
  const NewsImage(this.url, {super.key, this.height = 180});

  @override
  Widget build(BuildContext context) {
    final resolved = api.resolveImage(url);
    Widget placeholder() => Container(
      height: height,
      color: ink,
      child: const Center(
        child: Icon(Icons.newspaper_rounded, color: Colors.white70, size: 42),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: resolved.isEmpty
          ? placeholder()
          : Image.network(
              resolved,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder(),
            ),
    );
  }
}

class NewsCarousel extends StatefulWidget {
  final List<String> images;
  final double height;
  const NewsCarousel(this.images, {super.key, this.height = 220});

  @override
  State<NewsCarousel> createState() => _NewsCarouselState();
}

class _NewsCarouselState extends State<NewsCarousel> {
  final _ctrl = PageController();
  int _index = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant NewsCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.images.isEmpty) {
      _index = 0;
    } else if (_index >= widget.images.length) {
      _index = widget.images.length - 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _ctrl.hasClients) _ctrl.jumpToPage(_index);
      });
    }
  }

  void _go(int page) {
    if (!_ctrl.hasClients || page < 0 || page >= widget.images.length) return;
    _ctrl.animateToPage(
      page,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  Widget _navButton(IconData icon, VoidCallback onTap) => Material(
    color: const Color(0x880F172A),
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 20, color: Colors.white),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final imgs = widget.images;
    if (imgs.length <= 1) {
      return NewsImage(imgs.isEmpty ? '' : imgs.first, height: widget.height);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          children: [
            PageView.builder(
              controller: _ctrl,
              itemCount: imgs.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => NewsImage(imgs[i], height: widget.height),
            ),
            if (_index > 0)
              Positioned(
                left: 8,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _navButton(
                    Icons.chevron_left_rounded,
                    () => _go(_index - 1),
                  ),
                ),
              ),
            if (_index < imgs.length - 1)
              Positioned(
                right: 8,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _navButton(
                    Icons.chevron_right_rounded,
                    () => _go(_index + 1),
                  ),
                ),
              ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0x990F172A),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_index + 1}/${imgs.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  imgs.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _index ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, blurRadius: 2),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LoadError extends StatelessWidget {
  final Object error;
  final VoidCallback retry;
  const LoadError(this.error, this.retry, {super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 42),
          const SizedBox(height: 12),
          Text('$error', textAlign: TextAlign.center),
          TextButton(onPressed: retry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}

class NewsCard extends StatelessWidget {
  final Json article;
  final VoidCallback onTap;
  final bool featured;
  const NewsCard(this.article, this.onTap, {super.key, this.featured = false});

  Widget _thumb(double height) {
    final imgs = articleImages(article);
    final cover = imgs.isEmpty ? '' : imgs.first;
    final image = NewsImage(cover, height: height);
    if (imgs.length <= 1) return image;
    return Stack(
      children: [
        image,
        Positioned(
          right: 6,
          bottom: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xAA0F172A),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.collections_outlined,
                  size: 11,
                  color: Colors.white,
                ),
                const SizedBox(width: 3),
                Text(
                  '${imgs.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    elevation: 0.5,
    margin: const EdgeInsets.only(bottom: 12),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: featured
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _thumb(200),
                  const SizedBox(height: 12),
                  info(),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 102, child: _thumb(112)),
                  const SizedBox(width: 12),
                  Expanded(child: info()),
                ],
              ),
      ),
    ),
  );

  Widget info() {
    final excerpt = str(article['content'])
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final time = formatTime(str(article['created_at']));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0x1A2563EB),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            str(article['category']).toUpperCase(),
            style: const TextStyle(
              color: blue,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          str(article['title']),
          maxLines: featured ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: featured ? 21 : 15.5,
            fontWeight: FontWeight.w800,
            color: ink,
            height: 1.25,
          ),
        ),
        if (excerpt.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            excerpt,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: featured ? 13.5 : 12.5,
              color: Colors.black54,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                '${str(article['author'])} • $time',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.thumb_up_alt_outlined,
              size: 13,
              color: Colors.black54,
            ),
            const SizedBox(width: 3),
            Text(
              '${article['likes'] ?? 0}',
              style: const TextStyle(fontSize: 11.5, color: Colors.black54),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 13,
              color: Colors.black54,
            ),
            const SizedBox(width: 3),
            Text(
              '${article['comment_count'] ?? 0}',
              style: const TextStyle(fontSize: 11.5, color: Colors.black54),
            ),
          ],
        ),
      ],
    );
  }
}
String formatShareDate(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return '';
  final dt = DateTime.tryParse(text.replaceFirst(' ', 'T'));
  if (dt == null) return text.split(' ').first;
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}

String buildArticleShareText(
  Json article, {
  bool full = false,
  bool titleOnly = false,
}) {
  final category = str(article['category']).trim();
  final title = str(article['title']).trim();
  final author = str(article['author']).trim();
  final date = formatShareDate(str(article['created_at']));

  final header = category.isNotEmpty ? '[${category.toUpperCase()}] $title' : title;
  final metaParts = [
    if (author.isNotEmpty) 'Oleh $author',
    if (date.isNotEmpty) date,
  ];
  final meta = metaParts.join(' • ');

  if (titleOnly) {
    return [header, if (meta.isNotEmpty) meta, '— NewsHub'].join('\n');
  }

  final rawContent = str(article['content']).trim();
  String body = rawContent;
  if (!full && rawContent.isNotEmpty) {
    final compact = rawContent.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length > 240) {
      final slice = compact.substring(0, 240);
      final cut = slice.lastIndexOf(' ');
      body = '${(cut > 160 ? slice.substring(0, cut) : slice).trim()}...';
    } else {
      body = compact;
    }
  }

  return [
    header,
    if (meta.isNotEmpty) meta,
    if (body.isNotEmpty) '',
    if (body.isNotEmpty) body,
    '',
    'Dibagikan dari NewsHub',
  ].join('\n');
}

Future<void> showShareSheet(BuildContext context, Json article) async {
  Future<void> copy(BuildContext sheet, String text, String label) async {
    Navigator.pop(sheet);
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('$label disalin ke clipboard'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (context.mounted) notice(context, 'Gagal menyalin teks: $e');
    }
  }

  final previewTitle = str(article['title']).trim();
  final previewCategory = str(article['category']).trim();

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Bagikan berita',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.black12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (previewCategory.isNotEmpty) ...[
                    Text(
                      previewCategory.toUpperCase(),
                      style: const TextStyle(
                        color: blue,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    previewTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _ShareOption(
              icon: Icons.short_text_rounded,
              title: 'Salin ringkasan berita',
              subtitle: 'Judul, info penulis, dan cuplikan singkat.',
              onTap: () => copy(
                sheet,
                buildArticleShareText(article),
                'Ringkasan berita',
              ),
            ),
            const SizedBox(height: 8),
            _ShareOption(
              icon: Icons.article_outlined,
              title: 'Salin teks lengkap',
              subtitle: 'Seluruh isi berita siap ditempel.',
              onTap: () => copy(
                sheet,
                buildArticleShareText(article, full: true),
                'Teks lengkap berita',
              ),
            ),
            const SizedBox(height: 8),
            _ShareOption(
              icon: Icons.title_rounded,
              title: 'Salin judul & penulis',
              subtitle: 'Format singkat untuk referensi cepat.',
              onTap: () => copy(
                sheet,
                buildArticleShareText(article, titleOnly: true),
                'Judul berita',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ShareOption extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;

  const _ShareOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: Colors.black12),
    ),
    child: ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: CircleAvatar(
        backgroundColor: const Color(0x1A2563EB),
        child: Icon(icon, color: blue, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: Colors.black54),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.black45),
      onTap: onTap,
    ),
  );
}