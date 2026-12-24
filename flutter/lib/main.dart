import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'ui.dart';
import 'reader.dart';
import 'auth.dart';
import 'admin.dart';
import 'member.dart';
import 'read_tracker.dart';
import 'prefs.dart';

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
      builder: (_, mode, _) => MaterialApp(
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
        builder: isDesktop
            ? (context, child) =>
                  PhoneFrame(child: child ?? const SizedBox.shrink())
            : null,
        home: const Hub(),
      ),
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
    if (api.member) {
      await _refreshUnread();
    }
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

  @override
  Widget build(BuildContext context) {
    if (booting) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.newspaper_rounded,
                size: 52,
                color: titleColor(context),
              ),
              const SizedBox(height: 16),
              const CircularProgressIndicator(),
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
      add(const Dashboard(), Icons.dashboard_outlined, 'Dashboard');
      add(const ManagePage('articles'), Icons.newspaper, 'Berita');
      add(const ManagePage('categories'), Icons.category_outlined, 'Kategori');
      add(
        const ManagePage('moderation'),
        Icons.chat_bubble_outline,
        'Komentar',
      );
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
          ReaderPage(openArticle: openArticle, saved: true),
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
            child: FilledButton.icon(
              onPressed: login,
              icon: const Icon(Icons.login),
              label: const Text('Login / Register'),
            ),
          ),
          Icons.login,
          'Masuk',
        );
      }
    }

    final selected = tab < pages.length ? tab : 0;
    final dark = isDark(context);
    final memberName = str(api.user?['name']).trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'NewsHub.',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 28,
            letterSpacing: -1,
          ),
        ),
        actions: [
          if (api.member)
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: openNotifications,
              icon: Badge(
                isLabelVisible: unreadNotif > 0,
                backgroundColor: cherryPrimary,
                textColor: Colors.white,
                label: Text(unreadNotif > 99 ? '99+' : '$unreadNotif'),
                child: Icon(
                  unreadNotif > 0
                      ? Icons.notifications_rounded
                      : Icons.notifications_outlined,
                ),
              ),
            ),
          if (api.admin)
            IconButton(
              tooltip: 'Kelola member',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Member')),
                    body: const ManagePage('members'),
                  ),
                ),
              ),
              icon: const Icon(Icons.people_outline),
            ),
          IconButton(
            tooltip: dark ? 'Mode Terang' : 'Mode Gelap',
            onPressed: () => toggleThemeMode(),
            icon: Icon(
              dark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 14),
            child: Icon(Icons.newspaper_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          if (api.member && selected < 3 && memberName.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: softColor(context),
                border: Border(
                  bottom: BorderSide(color: borderColor(context)),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.waving_hand_rounded,
                    size: 18,
                    color: primaryActionColor(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Selamat datang, $memberName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: titleColor(context),
                      ),
                    ),
                  ),
                ],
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (i) {
          setState(() => tab = i);
          if (api.member) _refreshUnread();
        },
        destinations: destinations,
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
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF421B29),
                borderRadius: BorderRadius.circular(52),
                border: Border.all(
                  color: const Color(0x33D28B96),
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 40,
                    offset: Offset(0, 20),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(40),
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
                              width: 96,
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
                              width: 120,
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