import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';
import 'read_tracker.dart';

// Palet Editorial Dark Plum & Dusty Rose (Light & Dark Mode)
const paper = Color(0xFFFCF7F8);
const surfaceLight = Color(0xFFFFFFFF);
const hairline = Color(0xFFE6D6DA);
const softSurface = Color(0xFFF1DDE0);
const ink = Color(0xFF1D1015);
const mutedInk = Color(0xFF6E5D63);
const plumDeep = Color(0xFF421B29);
const plumPrimary = Color(0xFF702B40);
const dustyRose = Color(0xFFA64C61);
const roseHighlight = Color(0xFFD28B96);
const editorialAccent = dustyRose;
const editorialRed = Color(0xFFB91C1C);

const darkPaper = Color(0xFF140B0E);
const darkSurface = Color(0xFF211318);
const darkSoft = Color(0xFF3A1D28);
const darkInk = Color(0xFFF9EFF1);
const darkMuted = Color(0xFFC4ACB3);
const darkBorder = Color(0xFF3D232C);
const darkAccent = roseHighlight;
const darkRed = Color(0xFFEF4444);

// Alias warna agar referensi lama tetap aman
const cherryDeep = plumDeep;
const cherryPrimary = plumPrimary;
const blue = dustyRose;
const cherryHighlight = roseHighlight;
const cherrySoft = softSurface;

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
    isDark(context) ? darkMuted : mutedInk;
Color subtleColor(BuildContext context) =>
    isDark(context) ? const Color(0xFF967B84) : const Color(0xFF9B878E);
Color cardColor(BuildContext context) =>
    isDark(context) ? darkSurface : surfaceLight;
Color paperColor(BuildContext context) => isDark(context) ? darkPaper : paper;
Color softColor(BuildContext context) =>
    isDark(context) ? darkSoft : softSurface;
Color accentColor(BuildContext context) =>
    isDark(context) ? darkAccent : editorialAccent;
Color dangerColor(BuildContext context) =>
    isDark(context) ? darkRed : editorialRed;
Color primaryActionColor(BuildContext context) =>
    isDark(context) ? roseHighlight : plumPrimary;
Color borderColor(BuildContext context) =>
    isDark(context) ? darkBorder : hairline;

TextStyle headingStyle(
  BuildContext context, {
  double size = 22,
  FontWeight weight = FontWeight.w800,
  Color? color,
  double height = 1.15,
  double letterSpacing = -0.5,
}) => GoogleFonts.plusJakartaSans(
  fontSize: size,
  fontWeight: weight,
  color: color ?? titleColor(context),
  height: height,
  letterSpacing: letterSpacing,
);

TextStyle bodyStyle(
  BuildContext context, {
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color? color,
  double? height,
  double? letterSpacing,
}) => GoogleFonts.inter(
  fontSize: size,
  fontWeight: weight,
  color: color ?? titleColor(context),
  height: height,
  letterSpacing: letterSpacing,
);

FThemeData _buildFTheme(bool dark) {
  final colors = dark
      ? FColors.neutralDark.copyWith(
          background: darkPaper,
          foreground: darkInk,
          primary: roseHighlight,
          primaryForeground: ink,
          secondary: darkSoft,
          secondaryForeground: darkInk,
          muted: darkSoft,
          mutedForeground: darkMuted,
          destructive: darkRed,
          destructiveForeground: Colors.white,
          error: darkRed,
          errorForeground: Colors.white,
          card: darkSurface,
          border: darkBorder,
        )
      : FColors.neutralLight.copyWith(
          background: paper,
          foreground: ink,
          primary: plumPrimary,
          primaryForeground: Colors.white,
          secondary: softSurface,
          secondaryForeground: plumPrimary,
          muted: softSurface,
          mutedForeground: mutedInk,
          destructive: editorialRed,
          destructiveForeground: Colors.white,
          error: editorialRed,
          errorForeground: Colors.white,
          card: surfaceLight,
          border: hairline,
        );
  final displayFamily =
      GoogleFonts.plusJakartaSans().fontFamily ?? FTypeface.defaultFontFamily;
  final bodyFamily =
      GoogleFonts.inter().fontFamily ?? FTypeface.defaultFontFamily;
  return FThemeData(
    touch: true,
    debugLabel: dark ? 'NewsHub Editorial Dark' : 'NewsHub Editorial Light',
    colors: colors,
    typography: FTypography(
      display: FTypeface.inherit(
        colors: colors,
        touch: true,
        fontFamily: displayFamily,
      ),
      body: FTypeface.inherit(
        colors: colors,
        touch: true,
        fontFamily: bodyFamily,
      ),
    ),
    dividerStyles: FVariants.from(
      FDividerStyle(color: colors.border, padding: EdgeInsets.zero, width: 1),
      variants: const {},
    ),
  );
}

final FThemeData newsFThemeLight = _buildFTheme(false);
final FThemeData newsFThemeDark = _buildFTheme(true);

ThemeData _buildMaterialTheme(bool dark) {
  final fTheme = dark ? newsFThemeDark : newsFThemeLight;
  final bg = dark ? darkPaper : paper;
  final card = dark ? darkSurface : surfaceLight;
  final fg = dark ? darkInk : ink;
  final primary = dark ? roseHighlight : plumPrimary;
  final muted = dark ? darkMuted : mutedInk;
  final soft = dark ? darkSoft : softSurface;
  final border = dark ? darkBorder : hairline;
  final accent = dark ? darkAccent : editorialAccent;
  final onPrimary = dark ? ink : Colors.white;
  final baseText = GoogleFonts.interTextTheme(
    dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
  ).apply(bodyColor: fg, displayColor: fg);

  return fTheme.toApproximateMaterialTheme().copyWith(
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: bg,
    cardColor: card,
    dividerColor: border,
    textTheme: baseText,
    colorScheme: ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: primary,
      onPrimary: onPrimary,
      secondary: accent,
      onSecondary: dark ? ink : Colors.white,
      secondaryContainer: soft,
      onSecondaryContainer: fg,
      error: dark ? darkRed : editorialRed,
      onError: Colors.white,
      surface: card,
      onSurface: fg,
      outline: border,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: card,
      foregroundColor: fg,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: GoogleFonts.plusJakartaSans(
        color: fg,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: border, width: 1),
      ),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: card,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border, width: 1),
      ),
      titleTextStyle: GoogleFonts.plusJakartaSans(
        color: fg,
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      contentTextStyle: GoogleFonts.inter(color: muted, fontSize: 14, height: 1.5),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: card,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: border,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        side: BorderSide(color: border, width: 1),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: card,
      elevation: 0,
      height: 64,
      surfaceTintColor: Colors.transparent,
      indicatorColor: soft,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 22,
          color: s.contains(WidgetState.selected) ? primary : muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => GoogleFonts.inter(
          fontSize: 11.5,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? primary : muted,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: card,
      selectedColor: primary,
      secondarySelectedColor: primary,
      checkmarkColor: onPrimary,
      showCheckmark: false,
      elevation: 0,
      pressElevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      labelStyle: GoogleFonts.inter(
        color: WidgetStateColor.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return muted;
          if (s.contains(WidgetState.selected)) return onPrimary;
          return fg;
        }),
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
      secondaryLabelStyle: GoogleFonts.inter(
        color: onPrimary,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
      side: WidgetStateBorderSide.resolveWith(
        (s) => BorderSide(
          color: s.contains(WidgetState.selected) ? primary : border,
          width: 1,
        ),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: GoogleFonts.inter(color: muted, fontSize: 13.5),
      labelStyle: GoogleFonts.inter(color: muted, fontSize: 13.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: primary, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: dark ? darkRed : editorialRed, width: 1),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 0,
        minimumSize: const Size(0, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        side: BorderSide(color: border, width: 1),
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        textStyle: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w600),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? onPrimary : muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? primary : soft,
      ),
      trackOutlineColor: WidgetStatePropertyAll(border),
    ),
  );
}

final ThemeData newsTheme = _buildMaterialTheme(false);
final ThemeData newsDarkTheme = _buildMaterialTheme(true);

class EditorialCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  const EditorialCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final card = FCard(
      clipBehavior: Clip.antiAlias,
      style: FCardStyleDelta.delta(
        decoration: DecorationDelta.value(
          BoxDecoration(
            color: color ?? cardColor(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor(context), width: 1),
          ),
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
    return margin == null ? card : Padding(padding: margin!, child: card);
  }
}

void notice(BuildContext c, Object x) {
  final messenger = ScaffoldMessenger.of(c);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: isDark(c) ? darkInk : ink,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      content: Text(
        '$x'.replaceFirst('Exception: ', ''),
        style: GoogleFonts.inter(
          color: isDark(c) ? ink : Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}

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
  if (diff.inHours >= 1 && diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays >= 1 && diff.inDays < 7) return '${diff.inDays} hari lalu';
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
  return (clean.split(RegExp(r'\s+')).length / 200).ceil().clamp(1, 99);
}

Widget breakingBadge() => FBadge(
  variant: FBadgeVariant.destructive,
  style: FBadgeStyleDelta.delta(
    padding: EdgeInsetsGeometryDelta.value(
      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    ),
    decoration: DecorationDelta.value(
      BoxDecoration(
        color: editorialRed,
        borderRadius: BorderRadius.circular(5),
      ),
    ),
  ),
  child: Text(
    'BREAKING',
    style: GoogleFonts.inter(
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
  final double radius;
  const NewsImage(this.url, {super.key, this.height = 180, this.radius = 12});

  @override
  Widget build(BuildContext context) {
    final resolved = api.resolveImage(url);
    Widget placeholder() => Container(
      height: height,
      color: softColor(context),
      alignment: Alignment.center,
      child: Icon(Icons.newspaper_outlined, color: subtleColor(context), size: 32),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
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
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  Widget _navButton(IconData icon, VoidCallback onTap) => Material(
    color: const Color(0x9909090B),
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 18, color: Colors.white),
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
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          children: [
            PageView.builder(
              controller: _ctrl,
              itemCount: imgs.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) =>
                  NewsImage(imgs[i], height: widget.height, radius: 0),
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xB309090B),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${_index + 1}/${imgs.length}',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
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
                    width: i == _index ? 16 : 6,
                    height: 5,
                    decoration: BoxDecoration(
                      color: i == _index ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(999),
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
          Icon(Icons.cloud_off_outlined, size: 36, color: mutedColor(context)),
          const SizedBox(height: 12),
          Text(
            '$error'.replaceFirst('Exception: ', ''),
            textAlign: TextAlign.center,
            style: bodyStyle(context, color: mutedColor(context), height: 1.4),
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: retry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}

class NewsCard extends StatelessWidget {
  final Json article;
  final VoidCallback onTap;
  final bool featured;
  final bool fullBleed;
  const NewsCard(
    this.article,
    this.onTap, {
    super.key,
    this.featured = false,
    this.fullBleed = false,
  });

  Widget _thumb(double height, {double radius = 10}) {
    final imgs = articleImages(article);
    final cover = imgs.isEmpty ? '' : imgs.first;
    final image = NewsImage(cover, height: height, radius: radius);
    if (imgs.length <= 1) return image;
    return Stack(
      children: [
        image,
        Positioned(
          right: 8,
          bottom: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xB309090B),
              borderRadius: BorderRadius.circular(6),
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
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 10,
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
  Widget build(BuildContext context) {
    final padX = fullBleed ? 18.0 : 0.0;
    if (featured) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _thumb(220, radius: 0),
                Padding(
                  padding: EdgeInsets.fromLTRB(padX, 14, padX, 18),
                  child: _info(context),
                ),
              ],
            ),
          ),
          const FDivider(),
        ],
      );
    }

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: padX, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _info(context)),
                const SizedBox(width: 14),
                SizedBox(width: 96, child: _thumb(96, radius: 8)),
              ],
            ),
          ),
        ),
        const FDivider(),
      ],
    );
  }

  Widget _info(BuildContext context) {
    final excerpt = str(article['content'])
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final time = formatTime(str(article['created_at']));
    final muted = mutedColor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    str(article['category']).toUpperCase(),
                    style: GoogleFonts.inter(
                      color: accentColor(context),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                  if (isBreakingArticle(article)) breakingBadge(),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Tooltip(
              message: 'Bagikan berita',
              child: InkWell(
                onTap: () => showShareSheet(context, article),
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Icon(Icons.share_outlined, size: 16, color: muted),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          str(article['title']),
          maxLines: featured ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: headingStyle(
            context,
            size: featured ? 22 : 16,
            weight: featured ? FontWeight.w800 : FontWeight.w700,
            height: featured ? 1.15 : 1.25,
            letterSpacing: featured ? -0.5 : -0.3,
          ),
        ),
        if (excerpt.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            excerpt,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: bodyStyle(
              context,
              size: featured ? 13.5 : 12.5,
              color: muted,
              height: 1.45,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                '${str(article['author'])} • $time',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: bodyStyle(context, size: 11.5, color: muted),
              ),
            ),
            const SizedBox(width: 6),
            ReadCheckIcon(newsId: article['id']),
            Icon(Icons.visibility_outlined, size: 13, color: muted),
            const SizedBox(width: 3),
            Text(
              '${number(article['views'])}',
              style: bodyStyle(context, size: 11.5, color: muted),
            ),
            const SizedBox(width: 7),
            Icon(Icons.thumb_up_alt_outlined, size: 13, color: muted),
            const SizedBox(width: 3),
            Text(
              '${article['likes'] ?? 0}',
              style: bodyStyle(context, size: 11.5, color: muted),
            ),
            const SizedBox(width: 7),
            Icon(Icons.chat_bubble_outline_rounded, size: 13, color: muted),
            const SizedBox(width: 3),
            Text(
              '${article['comment_count'] ?? 0}',
              style: bodyStyle(context, size: 11.5, color: muted),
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
  if (webBase.isNotEmpty) return id > 0 ? '$webBase/berita/$id' : webBase;
  return Uri.parse(Api.base)
      .replace(queryParameters: {'action': 'articles', if (id > 0) 'id': '$id'})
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
  final header = category.isNotEmpty ? '[${category.toUpperCase()}] $title' : title;
  final meta = [
    if (author.isNotEmpty) 'Oleh $author',
    if (date.isNotEmpty) date,
  ].join(' • ');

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

Future<void> _copyShareText(
  BuildContext context,
  String text,
  String label,
) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) notice(context, '$label disalin ke clipboard');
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
      if (context.mounted) {
        notice(context, '$appName tidak tersedia, teks disalin ke clipboard');
      }
    }
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: fallbackText));
    if (context.mounted) {
      notice(context, 'Gagal membuka $appName, teks disalin ke clipboard');
    }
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
    if (context.mounted) {
      notice(context, 'Share sistem gagal, teks disalin ke clipboard');
    }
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
  final fullWithLink = buildArticleShareText(article, full: true, includeLink: true);
  final fullNoLink = buildArticleShareText(article, full: true, includeLink: false);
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
                  child: Text('Bagikan berita', style: headingStyle(sheet, size: 19)),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.pop(sheet),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: paperColor(sheet),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor(sheet)),
              ),
              child: Row(
                children: [
                  SizedBox(width: 60, child: NewsImage(cover, height: 50, radius: 8)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (previewCategory.isNotEmpty) ...[
                          Text(
                            previewCategory.toUpperCase(),
                            style: GoogleFonts.inter(
                              color: accentColor(sheet),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 2),
                        ],
                        Text(
                          previewTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: headingStyle(sheet, size: 13.5, weight: FontWeight.w700, height: 1.25),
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
              style: bodyStyle(
                sheet,
                size: 12.5,
                weight: FontWeight.w600,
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
                    iconWidget: const _BrandBadge(
                      color: Color(0xFF25D366),
                      child: Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 22),
                    ),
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
                      child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _openExternalShare(
                        context,
                        Uri.https('t.me', '/share/url', {'url': link, 'text': summaryNoLink}),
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
                      child: Icon(Icons.facebook_rounded, color: Colors.white, size: 24),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _openExternalShare(
                        context,
                        Uri.https('www.facebook.com', '/sharer/sharer.php', {'u': link, 'quote': xHeader}),
                        appName: 'Facebook',
                        fallbackText: summaryWithLink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ShareAppItem(
                    label: 'X',
                    iconWidget: const _BrandBadge(
                      color: Color(0xFF09090B),
                      child: Text(
                        'X',
                        style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
                      ),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _openExternalShare(
                        context,
                        Uri.https('x.com', '/intent/tweet', {'text': xHeader, 'url': link}),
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
                      child: Icon(Icons.mail_outline_rounded, color: Colors.white, size: 21),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _openExternalShare(
                        context,
                        Uri(
                          scheme: 'mailto',
                          query: 'subject=${Uri.encodeComponent(previewTitle)}'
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
                    iconWidget: _BrandBadge(
                      color: softColor(sheet),
                      border: borderColor(sheet),
                      child: Icon(Icons.link_rounded, color: titleColor(sheet), size: 21),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _copyShareText(context, link, 'Link berita'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ShareAppItem(
                    label: 'Salin isi',
                    iconWidget: _BrandBadge(
                      color: softColor(sheet),
                      border: borderColor(sheet),
                      child: Icon(Icons.article_outlined, color: titleColor(sheet), size: 20),
                    ),
                    onTap: () => runAfterClose(
                      sheet,
                      () => _copyShareText(context, fullNoLink, 'Isi berita'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ShareAppItem(
                    label: 'Lainnya',
                    iconWidget: _BrandBadge(
                      color: titleColor(sheet),
                      child: Icon(
                        Icons.more_horiz_rounded,
                        color: isDark(sheet) ? ink : Colors.white,
                        size: 22,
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
  final Color? border;
  final Widget child;
  const _BrandBadge({required this.color, required this.child, this.border});

  @override
  Widget build(BuildContext context) => Container(
    width: 46,
    height: 46,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: border == null ? null : Border.all(color: border!),
    ),
    alignment: Alignment.center,
    child: child,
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
    width: 64,
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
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
              style: bodyStyle(context, size: 11, weight: FontWeight.w500),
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
    if (totalPages <= 5) return List.generate(totalPages, (i) => i + 1);
    if (currentPage <= 3) return [1, 2, 3, 4, null, totalPages];
    if (currentPage >= totalPages - 2) {
      return [1, null, totalPages - 3, totalPages - 2, totalPages - 1, totalPages];
    }
    return [1, null, currentPage - 1, currentPage, currentPage + 1, null, totalPages];
  }

  Widget _navButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? cardColor(context) : softColor(context),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor(context)),
            ),
            child: Icon(
              icon,
              size: 18,
              color: enabled ? titleColor(context) : subtleColor(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pageButton(BuildContext context, int page) {
    final active = page == currentPage;
    final fg = titleColor(context);
    final primary = primaryActionColor(context);
    final activeText = isDark(context) ? ink : Colors.white;
    return Material(
      color: active ? primary : cardColor(context),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: active ? null : () => onPageChanged(page),
        child: Container(
          constraints: const BoxConstraints(minWidth: 34),
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: active ? primary : borderColor(context)),
          ),
          child: Text(
            '$page',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? activeText : fg,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = _visiblePages();
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Menampilkan ${startIndex + 1}–$endIndex dari $totalItems $itemLabel',
            style: bodyStyle(
              context,
              size: 11.5,
              weight: FontWeight.w500,
              color: mutedColor(context),
            ),
          ),
          const SizedBox(height: 8),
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
                        style: bodyStyle(context, color: subtleColor(context)),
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
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: EditorialCard(padding: EdgeInsets.zero, child: content),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardColor(context),
        border: Border(top: BorderSide(color: borderColor(context))),
      ),
      child: SafeArea(top: false, child: content),
    );
  }
}
