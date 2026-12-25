import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'admin.dart';
import 'api.dart';
import 'auth.dart';
import 'member.dart';
import 'prefs.dart';
import 'read_tracker.dart';
import 'reader.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadThemeMode();
  await ReadTracker.init();
  await AppPrefs.init();
  runApp(const NewsHub());
}

class NewsHub extends StatelessWidget {
  const NewsHub({super.key});

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (_, mode, _) {
        final fTheme =
            mode == ThemeMode.dark ? newsFThemeDark : newsFThemeLight;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'NewsHub',
          theme: newsTheme,
          darkTheme: newsDarkTheme,
          themeMode: mode,
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
            },
          ),
          builder: (context, child) {
            final themed = FTheme(
              data: fTheme,
              child: child ?? const SizedBox.shrink(),
            );
            return isDesktop ? PhoneFrame(child: themed) : themed;
          },
          home: const Hub(),
        );
      },
    );
  }
}

class Hub extends StatefulWidget {
  const Hub({super.key});
  @override
  State<Hub> createState() => _HubState();
}

class _HubState extends State<Hub> {
  int tab = 0;
  int unreadNotif = 0;
  bool booting = true;

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  Future<void> _refreshUnread() async {
    if (!api.member) {
      if (mounted && unreadNotif != 0) setState(() => unreadNotif = 0);
      return;
    }
    try {
      final res = await api.notifications();
      if (mounted) setState(() => unreadNotif = res.unreadCount);
    } catch (_) {}
  }

  Future<void> _initSession() async {
    await api.restoreSession();
    InterestPrefs.syncCurrentUser();
    if (api.member) await _refreshUnread();
    if (mounted) setState(() => booting = false);
  }

  void changed() {
    InterestPrefs.syncCurrentUser();
    if (mounted) setState(() => tab = 0);
    _refreshUnread();
  }

  Future<bool> login() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
    );
    if (ok == true) {
      changed();
      if (mounted && api.member && !InterestPrefs.isDone()) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const OnboardingTopicsPage(isOnboarding: true),
          ),
        );
      }
      return true;
    }
    return false;
  }

  Future<void> openArticle(BuildContext c, int id) async {
    await Navigator.push(
      c,
      MaterialPageRoute(builder: (_) => InteractiveDetail(id, login: login)),
    );
    if (mounted) {
      setState(() {});
      _refreshUnread();
    }
  }

  Future<void> openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationsPage(openArticle: openArticle),
      ),
    );
    if (mounted) {
      setState(() {});
      _refreshUnread();
    }
  }

  void _openMembers() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: const Text('Member'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: borderColor(context)),
            ),
          ),
          body: const ManagePage('members'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (booting) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('NewsHub.', style: headingStyle(context, size: 28)),
              const SizedBox(height: 16),
              const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ),
        ),
      );
    }

    final pages = <Widget>[];
    final destinations = <NavigationDestination>[];
    void add(Widget page, IconData icon, String label) {
      pages.add(page);
      destinations.add(NavigationDestination(icon: Icon(icon), label: label));
    }

    if (api.admin) {
      add(
        Dashboard(
          onNavigateTab: (i) => setState(() => tab = i),
          onOpenMembers: _openMembers,
        ),
        Icons.dashboard_outlined,
        'Dashboard',
      );
      add(const ManagePage('articles'), Icons.article_outlined, 'Berita');
      add(const ManagePage('categories'), Icons.tag_outlined, 'Kategori');
      add(const ManagePage('moderation'), Icons.chat_bubble_outline, 'Komentar');
      add(
        ProfilePage(
          changed: changed,
          profileUpdated: () {
            if (mounted) setState(() {});
          },
        ),
        Icons.person_outline,
        'Profil',
      );
    } else {
      add(ReaderPage(openArticle: openArticle), Icons.home_outlined, 'Beranda');
      add(
        ReaderPage(openArticle: openArticle, explore: true),
        Icons.explore_outlined,
        'Eksplorasi',
      );
      if (api.member) {
        add(
          ReaderPage(
            openArticle: openArticle,
            saved: true,
            onExplore: () => setState(() => tab = 1),
          ),
          Icons.bookmark_border,
          'Tersimpan',
        );
      }
      if (api.user != null) {
        add(
          ProfilePage(
            changed: changed,
            profileUpdated: () {
              if (mounted) setState(() {});
            },
          ),
          Icons.person_outline,
          'Profil',
        );
      } else {
        add(
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: EditorialCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Masuk ke NewsHub', style: headingStyle(context, size: 20)),
                    const SizedBox(height: 6),
                    Text(
                      'Simpan berita pilihan, atur topik favorit, dan ikut berdiskusi.',
                      textAlign: TextAlign.center,
                      style: bodyStyle(context, color: mutedColor(context), height: 1.45),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: login,
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const Text('Login / Register'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Icons.login_rounded,
          'Masuk',
        );
      }
    }

    final selected = tab < pages.length ? tab : 0;
    final dark = isDark(context);
    final memberName = str(api.user?['name']).trim();
    final isReaderTab = !api.admin && (selected < 2 || (api.member && selected == 2));
    final showGreeting = api.member && selected < 3 && memberName.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: showGreeting ? 44 : kToolbarHeight,
        titleSpacing: 18,
        title: Text.rich(
          TextSpan(
            text: 'NewsHub',
            style: headingStyle(context, size: 23, letterSpacing: -0.7),
            children: [
              TextSpan(
                text: '.',
                style: headingStyle(
                  context,
                  size: 25,
                  color: accentColor(context),
                  letterSpacing: -0.7,
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (isReaderTab)
            IconButton(
              tooltip: 'Cari berita',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ArticleSearchPage(
                    openArticle: openArticle,
                    savedOnly: api.member && selected == 2,
                  ),
                ),
              ),
              icon: const Icon(Icons.search_rounded, size: 22),
            ),
          IconButton(
            tooltip: dark ? 'Mode Terang' : 'Mode Gelap',
            onPressed: () => toggleThemeMode(),
            icon: Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 21,
            ),
          ),
          if (!api.admin)
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: () async {
                if (api.member) {
                  await openNotifications();
                } else {
                  final ok = await login();
                  if (ok && mounted && api.member) await openNotifications();
                }
              },
              icon: Badge(
                isLabelVisible: api.member && unreadNotif > 0,
                backgroundColor: dangerColor(context),
                textColor: Colors.white,
                label: Text(unreadNotif > 99 ? '99+' : '$unreadNotif'),
                child: Icon(
                  api.member && unreadNotif > 0
                      ? Icons.notifications_rounded
                      : Icons.notifications_outlined,
                  size: 22,
                ),
              ),
            ),
          if (api.admin)
            IconButton(
              tooltip: 'Kelola member',
              onPressed: _openMembers,
              icon: const Icon(Icons.people_outline, size: 22),
            ),
          const SizedBox(width: 6),
        ],
        bottom: showGreeting
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(height: 1, color: borderColor(context)),
              ),
      ),
      body: Column(
        children: [
          if (showGreeting)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              decoration: BoxDecoration(
                color: cardColor(context),
                border: Border(bottom: BorderSide(color: borderColor(context))),
              ),
              child: Text(
                'Selamat datang, $memberName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: bodyStyle(
                  context,
                  size: 12.5,
                  weight: FontWeight.w500,
                  color: mutedColor(context),
                ),
              ),
            ),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey('${api.role}-$selected'),
              child: pages[selected],
            ),
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: borderColor(context))),
        ),
        child: NavigationBar(
          selectedIndex: selected,
          onDestinationSelected: (i) {
            setState(() => tab = i);
            if (api.member) _refreshUnread();
          },
          destinations: destinations,
        ),
      ),
    );
  }
}

class PhoneFrame extends StatelessWidget {
  final Widget child;
  const PhoneFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    const phoneSize = Size(390, 844);
    final mq = MediaQuery.of(context);

    return ColoredBox(
      color: const Color(0xFF1D1015),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: FittedBox(
            fit: BoxFit.contain,
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFF2B151D),
                borderRadius: BorderRadius.circular(50),
                border: Border.all(color: const Color(0xFF4A2533), width: 1.5),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(38),
                child: SizedBox(
                  width: phoneSize.width,
                  height: phoneSize.height,
                  child: Stack(
                    children: [
                      MediaQuery(
                        data: mq.copyWith(
                          size: phoneSize,
                          padding: const EdgeInsets.only(top: 34, bottom: 20),
                          viewPadding: const EdgeInsets.only(
                            top: 34,
                            bottom: 20,
                          ),
                        ),
                        child: child,
                      ),
                      Positioned(
                        top: 10,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: Center(
                            child: Container(
                              width: 92,
                              height: 22,
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 7,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: Center(
                            child: Container(
                              width: 118,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.black38,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
