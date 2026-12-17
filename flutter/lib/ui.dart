import 'package:material_ui/material_ui.dart';
import 'api.dart';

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
                  NewsImage(str(article['image_url']), height: 200),
                  const SizedBox(height: 12),
                  info(),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 102,
                    child: NewsImage(str(article['image_url']), height: 112),
                  ),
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