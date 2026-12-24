import 'package:material_ui/material_ui.dart';
import 'api.dart';
import 'read_tracker.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// Palet Dark Plum & Dusty Rose (Light & Dark Mode)
const ink = Color(0xFF1D1015);
const cherryDeep = Color(0xFF421B29);
const cherryPrimary = Color(0xFF702B40);
const blue = Color(0xFFA64C61);
const cherryHighlight = Color(0xFFD28B96);
const cherrySoft = Color(0xFFF1DDE0);
const paper = Color(0xFFFCF7F8);

const darkPaper = Color(0xFF140B0E);
const darkSurface = Color(0xFF211318);
const darkSoft = Color(0xFF3A1D28);
const darkInk = Color(0xFFF9EFF1);
const darkMuted = Color(0xFFC4ACB3);
const darkBorder = Color(0x44D28B96);

const _themeKey = 'newshub_dark_mode';
final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(
  ThemeMode.light,
);

Future<void> loadThemeMode() async {
  final prefs = await SharedPreferences.getInstance();
  final dark = prefs.getBool(_themeKey) ?? false;
  themeModeNotifier.value = dark ? ThemeMode.dark : ThemeMode.light;
}

Future<void> toggleThemeMode([bool? forceDark]) async {
  final nextDark = forceDark ?? (themeModeNotifier.value != ThemeMode.dark);
  themeModeNotifier.value = nextDark ? ThemeMode.dark : ThemeMode.light;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(_themeKey, nextDark);
}

bool isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;
Color titleColor(BuildContext context) => isDark(context) ? darkInk : ink;
Color mutedColor(BuildContext context) =>
    isDark(context) ? darkMuted : Colors.black54;
Color subtleColor(BuildContext context) =>
    isDark(context) ? const Color(0xFF9E878E) : Colors.black45;
Color cardColor(BuildContext context) =>
    isDark(context) ? darkSurface : Colors.white;
Color paperColor(BuildContext context) =>
    isDark(context) ? darkPaper : paper;
Color softColor(BuildContext context) =>
    isDark(context) ? darkSoft : cherrySoft;
Color accentColor(BuildContext context) =>
    isDark(context) ? cherryHighlight : blue;
Color primaryActionColor(BuildContext context) =>
    isDark(context) ? cherryHighlight : cherryPrimary;
Color borderColor(BuildContext context) =>
    isDark(context) ? darkBorder : const Color(0x26702B40);

ThemeData get newsTheme => ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  colorScheme: ColorScheme.fromSeed(
    seedColor: cherryPrimary,
    brightness: Brightness.light,
    primary: cherryPrimary,
    onPrimary: Colors.white,
    secondary: blue,
    onSecondary: Colors.white,
    secondaryContainer: cherrySoft,
    onSecondaryContainer: ink,
    surface: Colors.white,
    onSurface: ink,
  ),
  scaffoldBackgroundColor: paper,
  appBarTheme: const AppBarTheme(
    backgroundColor: paper,
    foregroundColor: ink,
    surfaceTintColor: Colors.transparent,
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: Color(0xFFFAF1F3),
    indicatorColor: cherrySoft,
    iconTheme: WidgetStatePropertyAll(IconThemeData(color: ink)),
    labelTextStyle: WidgetStatePropertyAll(
      TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: Colors.white,
    selectedColor: cherrySoft,
    checkmarkColor: cherryPrimary,
    labelStyle: const TextStyle(color: ink),
    secondaryLabelStyle: const TextStyle(
      color: cherryPrimary,
      fontWeight: FontWeight.w600,
    ),
    side: const BorderSide(color: Color(0x33702B40)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0x44421B29)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0x44421B29)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: cherryHighlight, width: 1.8),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: cherryPrimary,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 48),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: cherryPrimary),
  ),
);

ThemeData get newsDarkTheme => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  colorScheme: ColorScheme.fromSeed(
    seedColor: cherryPrimary,
    brightness: Brightness.dark,
    primary: cherryHighlight,
    onPrimary: ink,
    secondary: cherryHighlight,
    onSecondary: ink,
    secondaryContainer: darkSoft,
    onSecondaryContainer: darkInk,
    surface: darkSurface,
    onSurface: darkInk,
  ),
  scaffoldBackgroundColor: darkPaper,
  cardColor: darkSurface,
  dividerColor: darkBorder,
  dialogTheme: const DialogThemeData(
    backgroundColor: darkSurface,
    titleTextStyle: TextStyle(
      color: darkInk,
      fontSize: 20,
      fontWeight: FontWeight.w700,
    ),
    contentTextStyle: TextStyle(color: darkMuted, fontSize: 14),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: darkSurface,
    dragHandleColor: darkMuted,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: darkPaper,
    foregroundColor: darkInk,
    surfaceTintColor: Colors.transparent,
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: Color(0xFF1C0F14),
    indicatorColor: Color(0xFF4B2130),
    iconTheme: WidgetStatePropertyAll(IconThemeData(color: darkInk)),
    labelTextStyle: WidgetStatePropertyAll(
      TextStyle(color: darkInk, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: darkSurface,
    selectedColor: darkSoft,
    checkmarkColor: cherryHighlight,
    labelStyle: const TextStyle(color: darkInk),
    secondaryLabelStyle: const TextStyle(
      color: cherryHighlight,
      fontWeight: FontWeight.w600,
    ),
    side: const BorderSide(color: darkBorder),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: darkSurface,
    hintStyle: const TextStyle(color: darkMuted),
    labelStyle: const TextStyle(color: darkMuted),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: darkBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: darkBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: cherryHighlight, width: 1.8),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: cherryPrimary,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 48),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: cherryHighlight,
      side: const BorderSide(color: darkBorder),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: cherryHighlight),
  ),
);

void notice(BuildContext c, Object x) => ScaffoldMessenger.of(c).showSnackBar(
  SnackBar(
    backgroundColor: isDark(c) ? darkSoft : ink,
    content: Text(
      '$x'.replaceFirst('Exception: ', ''),
      style: const TextStyle(color: Colors.white),
    ),
  ),
);

Future<bool> confirm(
  BuildContext c,
  String title,
  String text, {
  String confirmLabel = 'Hapus',
}) async =>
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
            child: Text(confirmLabel),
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

String formatDateTime(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return '';
  final dt = DateTime.tryParse(text.replaceFirst(' ', 'T'));
  if (dt == null) return text;

  final local = dt.toLocal();
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${months[local.month - 1]} ${local.year}, $hh:$mm';
}

bool isBreakingArticle(Json a) =>
    a['is_breaking'] == true || str(a['is_breaking']) == '1';

int estimateReadMinutes(String content) {
  final clean = content.trim();
  if (clean.isEmpty) return 1;
  final words = clean.split(RegExp(r'\s+')).length;
  return (words / 200).ceil().clamp(1, 99);
}

Widget breakingBadge() => Container(
  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
  decoration: BoxDecoration(
    color: const Color(0xFFDC2626),
    borderRadius: BorderRadius.circular(999),
  ),
  child: const Text(
    'BREAKING',
    style: TextStyle(
      color: Colors.white,
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.7,
    ),
  ),
);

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
      color: cherryDeep,
      child: const Center(
        child: Icon(Icons.newspaper_rounded, color: cherrySoft, size: 42),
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
    color: const Color(0x881D1015),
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
                  color: const Color(0x991D1015),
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
          Icon(Icons.cloud_off, size: 42, color: primaryActionColor(context)),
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
              color: const Color(0xAA1D1015),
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
    color: cardColor(context),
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
                  info(context),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 102, child: _thumb(112)),
                  const SizedBox(width: 12),
                  Expanded(child: info(context)),
                ],
              ),
      ),
    ),
  );

  Widget info(BuildContext context) {
    final excerpt = str(article['content'])
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final time = formatTime(str(article['created_at']));
    final muted = mutedColor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: softColor(context),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                str(article['category']).toUpperCase(),
                style: TextStyle(
                  color: accentColor(context),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            if (isBreakingArticle(article)) breakingBadge(),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          str(article['title']),
          maxLines: featured ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: featured ? 21 : 15.5,
            fontWeight: FontWeight.w800,
            color: titleColor(context),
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
              color: muted,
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
                style: TextStyle(fontSize: 11, color: muted),
              ),
            ),
            const SizedBox(width: 8),
            ReadCheckIcon(newsId: article['id']),
            Icon(Icons.visibility_outlined, size: 13, color: muted),
            const SizedBox(width: 3),
            Text(
              '${number(article['views'])}',
              style: TextStyle(fontSize: 11.5, color: muted),
            ),
            const SizedBox(width: 7),
            Icon(Icons.thumb_up_alt_outlined, size: 13, color: muted),
            const SizedBox(width: 3),
            Text(
              '${article['likes'] ?? 0}',
              style: TextStyle(fontSize: 11.5, color: muted),
            ),
            const SizedBox(width: 7),
            Icon(Icons.chat_bubble_outline_rounded, size: 13, color: muted),
            const SizedBox(width: 3),
            Text(
              '${article['comment_count'] ?? 0}',
              style: TextStyle(fontSize: 11.5, color: muted),
            ),
          ],
        ),
      ],
    );
  }
}

const _shareWebBase = String.fromEnvironment('WEB_URL', defaultValue: '');

String buildArticleLink(Json article) {
  final id = number(article['id']);
  final webBase = _shareWebBase.trim().replaceAll(RegExp(r'/+$'), '');
  if (webBase.isNotEmpty) {
    return id > 0 ? '$webBase/berita/$id' : webBase;
  }
  return Uri.parse(Api.base)
      .replace(
        queryParameters: {
          'action': 'articles',
          if (id > 0) 'id': '$id',
        },
      )
      .toString();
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
  bool includeLink = false,
}) {
  final category = str(article['category']).trim();
  final title = str(article['title']).trim();
  final author = str(article['author']).trim();
  final date = formatShareDate(str(article['created_at']));
  final link = buildArticleLink(article);

  final header = category.isNotEmpty
      ? '[${category.toUpperCase()}] $title'
      : title;
  final metaParts = [
    if (author.isNotEmpty) 'Oleh $author',
    if (date.isNotEmpty) date,
  ];
  final meta = metaParts.join(' • ');

  final rawContent = str(article['content']).trim();
  String body = rawContent;
  if (!full && rawContent.isNotEmpty) {
    final compact = rawContent.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length > 220) {
      final slice = compact.substring(0, 220);
      final cut = slice.lastIndexOf(' ');
      body = '${(cut > 140 ? slice.substring(0, cut) : slice).trim()}...';
    } else {
      body = compact;
    }
  }

  return [
    header,
    if (meta.isNotEmpty) meta,
    if (body.isNotEmpty) '',
    if (body.isNotEmpty) body,
    if (includeLink) '',
    if (includeLink) 'Baca selengkapnya: $link',
    '',
    'Dibagikan dari NewsHub',
  ].join('\n');
}

void _showShareToast(BuildContext context, String msg) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: isDark(context) ? darkSoft : ink,
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

Future<void> _copyShareText(
  BuildContext context,
  String text,
  String label,
) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    _showShareToast(context, '$label disalin ke clipboard');
  } catch (e) {
    if (context.mounted) notice(context, 'Gagal menyalin teks: $e');
  }
}

Future<void> _openExternalShare(
  BuildContext context,
  Uri uri, {
  required String appName,
  required String fallbackText,
}) async {
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      await Clipboard.setData(ClipboardData(text: fallbackText));
      if (!context.mounted) return;
      _showShareToast(
        context,
        '$appName tidak tersedia, teks disalin ke clipboard',
      );
    }
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: fallbackText));
    if (!context.mounted) return;
    _showShareToast(
      context,
      'Gagal membuka $appName, teks disalin ke clipboard',
    );
  }
}

Future<void> _shareSystem(BuildContext context, Json article) async {
  final text = buildArticleShareText(article, includeLink: true);
  final title = str(article['title']).trim();
  try {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: title.isEmpty ? null : title),
    );
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    _showShareToast(context, 'Share sistem gagal, teks disalin ke clipboard');
  }
}

Future<void> showShareSheet(BuildContext context, Json article) async {
  final previewTitle = str(article['title']).trim();
  final previewCategory = str(article['category']).trim();
  final imgs = articleImages(article);
  final cover = imgs.isEmpty ? '' : imgs.first;
  final link = buildArticleLink(article);
  final summaryWithLink = buildArticleShareText(article, includeLink: true);
  final summaryNoLink = buildArticleShareText(article, includeLink: false);
  final fullWithLink = buildArticleShareText(
    article,
    full: true,
    includeLink: true,
  );
  final fullNoLink = buildArticleShareText(
    article,
    full: true,
    includeLink: false,
  );
  final xHeader = previewCategory.isNotEmpty
      ? '[${previewCategory.toUpperCase()}] $previewTitle'
      : previewTitle;

  void runAfterClose(BuildContext sheet, VoidCallback action) {
    Navigator.pop(sheet);
    action();
  }

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Bagikan berita',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: titleColor(sheet),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.pop(sheet),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: paperColor(sheet),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor(sheet)),
              ),
              child: Row(
                children: [
                  SizedBox(width: 64, child: NewsImage(cover, height: 52)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (previewCategory.isNotEmpty) ...[
                          Text(
                            previewCategory.toUpperCase(),
                            style: TextStyle(
                              color: accentColor(sheet),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 3),
                        ],
                        Text(
                          previewTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: titleColor(sheet),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Bagikan ke',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: mutedColor(sheet),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ShareAppItem(
                    label: 'WhatsApp',
                    iconWidget: const _WhatsAppBadge(),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _openExternalShare(
                        context,
                        Uri.https('wa.me', '/', {'text': summaryWithLink}),
                        appName: 'WhatsApp',
                        fallbackText: summaryWithLink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ShareAppItem(
                    label: 'Telegram',
                    iconWidget: const _BrandBadge(
                      color: Color(0xFF229ED9),
                      child: Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _openExternalShare(
                        context,
                        Uri.https('t.me', '/share/url', {
                          'url': link,
                          'text': summaryNoLink,
                        }),
                        appName: 'Telegram',
                        fallbackText: summaryWithLink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ShareAppItem(
                    label: 'Facebook',
                    iconWidget: const _BrandBadge(
                      color: Color(0xFF1877F2),
                      child: Icon(
                        Icons.facebook_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _openExternalShare(
                        context,
                        Uri.https('www.facebook.com', '/sharer/sharer.php', {
                          'u': link,
                          'quote': xHeader,
                        }),
                        appName: 'Facebook',
                        fallbackText: summaryWithLink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ShareAppItem(
                    label: 'X',
                    iconWidget: const _BrandBadge(
                      color: Color(0xFF0F172A),
                      child: Text(
                        'X',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _openExternalShare(
                        context,
                        Uri.https('x.com', '/intent/tweet', {
                          'text': xHeader,
                          'url': link,
                        }),
                        appName: 'X',
                        fallbackText: summaryWithLink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ShareAppItem(
                    label: 'Email',
                    iconWidget: const _BrandBadge(
                      color: Color(0xFFEA4335),
                      child: Icon(
                        Icons.mail_outline_rounded,
                        color: Colors.white,
                        size: 23,
                      ),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _openExternalShare(
                        context,
                        Uri(
                          scheme: 'mailto',
                          query:
                              'subject=${Uri.encodeComponent(previewTitle)}'
                              '&body=${Uri.encodeComponent(fullWithLink)}',
                        ),
                        appName: 'Email',
                        fallbackText: fullWithLink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ShareAppItem(
                    label: 'Salin link',
                    iconWidget: const _BrandBadge(
                      color: cherrySoft,
                      child: Icon(
                        Icons.link_rounded,
                        color: blue,
                        size: 24,
                      ),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _copyShareText(context, link, 'Link berita'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ShareAppItem(
                    label: 'Salin isi',
                    iconWidget: const _BrandBadge(
                      color: cherrySoft,
                      child: Icon(
                        Icons.article_outlined,
                        color: blue,
                        size: 23,
                      ),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _copyShareText(context, fullNoLink, 'Isi berita'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ShareAppItem(
                    label: 'Lainnya',
                    iconWidget: const _BrandBadge(
                      color: cherryDeep,
                      child: Icon(
                        Icons.more_horiz_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _shareSystem(context, article),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BrandBadge extends StatelessWidget {
  final Color color;
  final Widget child;
  const _BrandBadge({required this.color, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: 50,
    height: 50,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: child,
  );
}

class _WhatsAppBadge extends StatelessWidget {
  const _WhatsAppBadge();

  @override
  Widget build(BuildContext context) => const _BrandBadge(
    color: Color(0xFF25D366),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 25),
        Padding(
          padding: EdgeInsets.only(bottom: 3),
          child: Icon(Icons.phone_rounded, color: Color(0xFF25D366), size: 12),
        ),
      ],
    ),
  );
}

class _ShareAppItem extends StatelessWidget {
  final String label;
  final Widget iconWidget;
  final VoidCallback onTap;

  const _ShareAppItem({
    required this.label,
    required this.iconWidget,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 68,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget,
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: titleColor(context),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class PaginationBar extends StatelessWidget {
  final int currentPage, totalPages, startIndex, endIndex, totalItems;
  final String itemLabel;
  final ValueChanged<int> onPageChanged;
  final bool pinned;

  const PaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.startIndex,
    required this.endIndex,
    required this.totalItems,
    required this.onPageChanged,
    this.itemLabel = 'item',
    this.pinned = true,
  });

  List<int?> _visiblePages() {
    if (totalPages <= 5) {
      return List.generate(totalPages, (i) => i + 1);
    }
    if (currentPage <= 3) {
      return [1, 2, 3, 4, null, totalPages];
    }
    if (currentPage >= totalPages - 2) {
      return [
        1,
        null,
        totalPages - 3,
        totalPages - 2,
        totalPages - 1,
        totalPages,
      ];
    }
    return [
      1,
      null,
      currentPage - 1,
      currentPage,
      currentPage + 1,
      null,
      totalPages,
    ];
  }

  Widget _navButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    final dark = isDark(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled
            ? cardColor(context)
            : (dark ? darkPaper : const Color(0xFFF3ECEE)),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor(context)),
            ),
            child: Icon(
              icon,
              size: 20,
              color: enabled
                  ? primaryActionColor(context)
                  : subtleColor(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pageButton(BuildContext context, int page) {
    final active = page == currentPage;
    return Material(
      color: active ? cherryPrimary : cardColor(context),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: active ? null : () => onPageChanged(page),
        child: Container(
          constraints: const BoxConstraints(minWidth: 34),
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? cherryPrimary : borderColor(context),
            ),
          ),
          child: Text(
            '$page',
            style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? Colors.white : titleColor(context),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = _visiblePages();
    final dark = isDark(context);
    final barBg = dark ? const Color(0xFF1C0F14) : const Color(0xFFFAF1F3);
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Menampilkan ${startIndex + 1}–$endIndex dari $totalItems $itemLabel',
            style: TextStyle(
              fontSize: 11.5,
              color: mutedColor(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _navButton(
                  context,
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Halaman sebelumnya',
                  onTap: currentPage > 1
                      ? () => onPageChanged(currentPage - 1)
                      : null,
                ),
                const SizedBox(width: 4),
                for (var i = 0; i < pages.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  if (pages[i] == null)
                    SizedBox(
                      width: 18,
                      child: Text(
                        '...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: subtleColor(context),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    _pageButton(context, pages[i]!),
                ],
                const SizedBox(width: 4),
                _navButton(
                  context,
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'Halaman berikutnya',
                  onTap: currentPage < totalPages
                      ? () => onPageChanged(currentPage + 1)
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (!pinned) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10),
        decoration: BoxDecoration(
          color: barBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor(context)),
        ),
        child: content,
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: barBg,
        border: Border(top: BorderSide(color: borderColor(context))),
      ),
      child: SafeArea(top: false, child: content),
    );
  }
}