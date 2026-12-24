import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'ui.dart';

const double minReadingFontSize = 14.0;
const double maxReadingFontSize = 22.0;
const double defaultReadingFontSize = 16.5;
const double readingFontStep = 1.5;

final ValueNotifier<double> readingFontSizeNotifier = ValueNotifier<double>(
  defaultReadingFontSize,
);

class AppPrefs {
  static const _fontKey = 'newshub_reading_font_size';
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs!.getDouble(_fontKey);
    if (saved != null) {
      readingFontSizeNotifier.value = saved.clamp(
        minReadingFontSize,
        maxReadingFontSize,
      );
    }
    InterestPrefs.syncCurrentUser();
  }

  static Future<SharedPreferences> get prefs async =>
      _prefs ??= await SharedPreferences.getInstance();

  static Future<void> setReadingFontSize(double size) async {
    final clamped = size.clamp(minReadingFontSize, maxReadingFontSize);
    readingFontSizeNotifier.value = clamped;
    await (await prefs).setDouble(_fontKey, clamped);
  }

  static Future<void> purgeUser(dynamic userId) async {
    if (userId == null) return;
    final p = await prefs;
    await p.remove('newshub_interests_$userId');
    await p.remove('newshub_onboarding_done_$userId');
    await p.remove('newshub_search_history_$userId');
    InterestPrefs.syncCurrentUser();
  }
}

class InterestPrefs {
  static final ValueNotifier<Set<int>> favoriteIds = ValueNotifier<Set<int>>(
    {},
  );

  static String? get _uid => api.member ? str(api.user?['id']) : null;
  static String _idsKey(String uid) => 'newshub_interests_$uid';
  static String _doneKey(String uid) => 'newshub_onboarding_done_$uid';

  static void syncCurrentUser() {
    final uid = _uid;
    final p = AppPrefs._prefs;
    if (uid == null || uid.isEmpty || p == null) {
      favoriteIds.value = {};
      return;
    }
    final raw = p.getStringList(_idsKey(uid)) ?? const <String>[];
    favoriteIds.value = raw.map(number).where((id) => id > 0).toSet();
  }

  static bool isDone() {
    final uid = _uid;
    final p = AppPrefs._prefs;
    if (uid == null || uid.isEmpty || p == null) return true;
    return p.getBool(_doneKey(uid)) ?? false;
  }

  static Future<void> markDone() async {
    final uid = _uid;
    if (uid == null || uid.isEmpty) return;
    await (await AppPrefs.prefs).setBool(_doneKey(uid), true);
  }

  static Future<void> save(Set<int> ids, {bool markOnboardingDone = true}) async {
    final uid = _uid;
    if (uid == null || uid.isEmpty) return;
    final clean = ids.where((id) => id > 0).toSet();
    final p = await AppPrefs.prefs;
    await p.setStringList(_idsKey(uid), clean.map((e) => '$e').toList());
    if (markOnboardingDone) await p.setBool(_doneKey(uid), true);
    favoriteIds.value = clean;
  }
}

class SearchHistoryPrefs {
  static const _maxItems = 8;

  static String _key() {
    final uid = str(api.user?['id']);
    return 'newshub_search_history_${uid.isEmpty ? 'guest' : uid}';
  }

  static List<String> get items {
    final p = AppPrefs._prefs;
    if (p == null) return const [];
    return p.getStringList(_key()) ?? const [];
  }

  static Future<List<String>> add(String raw) async {
    final q = raw.trim();
    if (q.isEmpty) return items;
    final p = await AppPrefs.prefs;
    final next = [
      q,
      ...items.where((e) => e.toLowerCase() != q.toLowerCase()),
    ].take(_maxItems).toList();
    await p.setStringList(_key(), next);
    return next;
  }

  static Future<List<String>> remove(String value) async {
    final p = await AppPrefs.prefs;
    final next = items.where((e) => e != value).toList();
    await p.setStringList(_key(), next);
    return next;
  }

  static Future<void> clear() async {
    await (await AppPrefs.prefs).remove(_key());
  }
}

class OnboardingTopicsPage extends StatefulWidget {
  final bool isOnboarding;
  const OnboardingTopicsPage({super.key, this.isOnboarding = true});

  @override
  State<OnboardingTopicsPage> createState() => _OnboardingTopicsPageState();
}

class _OnboardingTopicsPageState extends State<OnboardingTopicsPage> {
  late Future<List<Json>> future;
  late Set<int> selected;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    selected = Set<int>.from(InterestPrefs.favoriteIds.value);
    future = api.list('categories');
  }

  Future<void> _skip() async {
    await InterestPrefs.markDone();
    if (mounted) Navigator.pop(context, false);
  }

  Future<void> _submit(List<Json> cats) async {
    final validIds = cats.map((e) => number(e['id'])).toSet();
    final picked = selected.where(validIds.contains).toSet();
    if (widget.isOnboarding && picked.isEmpty) return;

    setState(() => busy = true);
    await InterestPrefs.save(picked);
    if (widget.isOnboarding && picked.isNotEmpty) {
      try {
        await api.saveNotificationPrefs(
          breakingEnabled: true,
          categoryIds: picked.toList(),
        );
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (!widget.isOnboarding) {
      notice(context, 'Topik favorit diperbarui');
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isOnboarding,
        title: Text(widget.isOnboarding ? 'Personalisasi' : 'Topik Favorit'),
        actions: [
          if (widget.isOnboarding)
            TextButton(
              onPressed: busy ? null : _skip,
              child: const Text('Lewati'),
            ),
        ],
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
              () => setState(() => future = api.list('categories')),
            );
          }

          final cats = s.data ?? const <Json>[];
          final validIds = cats.map((e) => number(e['id'])).toSet();
          final maxPick = math.min(5, cats.length);
          final pickedCount = selected.where(validIds.contains).length;
          final canSubmit = !busy && (!widget.isOnboarding || pickedCount > 0 || cats.isEmpty);

          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.isOnboarding
                        ? 'Pilih topik favoritmu'
                        : 'Atur ulang minat baca',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: titleColor(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    maxPick == 0
                        ? 'Belum ada kategori tersedia saat ini.'
                        : widget.isOnboarding
                        ? 'Pilih 1–$maxPick topik agar feed "Untuk Kamu" lebih relevan.'
                        : 'Pilih hingga $maxPick topik untuk diprioritaskan di chip "Untuk Kamu".',
                    style: TextStyle(color: mutedColor(context), height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: cats.map((cat) {
                          final id = number(cat['id']);
                          final isSelected = selected.contains(id);
                          return FilterChip(
                            label: Text(str(cat['name'])),
                            selected: isSelected,
                            onSelected: (val) {
                              setState(() {
                                if (val) {
                                  if (pickedCount >= maxPick) {
                                    notice(context, 'Maksimal $maxPick topik');
                                    return;
                                  }
                                  selected.add(id);
                                } else {
                                  selected.remove(id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  Text(
                    '$pickedCount/$maxPick topik dipilih',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: mutedColor(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: canSubmit
                        ? () => cats.isEmpty ? _skip() : _submit(cats)
                        : null,
                    child: busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(widget.isOnboarding ? 'Lanjutkan' : 'Simpan minat'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
