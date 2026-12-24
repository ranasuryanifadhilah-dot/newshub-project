import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

class ReadTracker {
  static const String _legacyKey = 'newshub_read_news_ids';
  static const String _storageKey = 'newshub_read_history_v2';
  static final ValueNotifier<Set<String>> readIds = ValueNotifier<Set<String>>(
    {},
  );
  static Map<String, String> _history = {};

  static String? _entryKey(dynamic newsId) {
    final userId = api.user?['id'];
    if (userId == null || newsId == null) return null;
    return '$userId:$newsId';
  }

  static Future<void> _persist() async {
    readIds.value = _history.keys.toSet();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_history));
  }

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, String>{};
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((k, v) => map['$k'] = str(v));
        }
      } catch (_) {}
    }
    final legacy = prefs.getStringList(_legacyKey) ?? const <String>[];
    var migrated = false;
    for (final key in legacy) {
      if (!map.containsKey(key)) {
        map[key] = '';
        migrated = true;
      }
    }
    _history = map;
    readIds.value = _history.keys.toSet();
    if (migrated) {
      await prefs.setString(_storageKey, jsonEncode(_history));
      await prefs.remove(_legacyKey);
    }
  }

  static bool isRead(dynamic newsId) {
    final key = _entryKey(newsId);
    return key != null && _history.containsKey(key);
  }

  static Future<void> markAsRead(dynamic newsId) async {
    final key = _entryKey(newsId);
    if (key == null) return;
    final now = DateTime.now();
    final prev = DateTime.tryParse(_history[key] ?? '');
    if (prev != null && now.difference(prev).inSeconds < 60) return;
    _history = {..._history, key: now.toIso8601String()};
    await _persist();
  }

  static List<({int id, DateTime? readAt})> historyForCurrentUser() {
    final uid = api.user?['id'];
    if (uid == null) return const [];
    final prefix = '$uid:';
    final items = <({int id, DateTime? readAt})>[];
    _history.forEach((key, ts) {
      if (!key.startsWith(prefix)) return;
      final id = number(key.substring(prefix.length));
      if (id > 0) items.add((id: id, readAt: DateTime.tryParse(ts)));
    });
    items.sort((a, b) {
      if (a.readAt == null && b.readAt == null) return b.id.compareTo(a.id);
      if (a.readAt == null) return 1;
      if (b.readAt == null) return -1;
      return b.readAt!.compareTo(a.readAt!);
    });
    return items;
  }

  static int totalReadCount() => historyForCurrentUser().length;

  static int readThisWeekCount() {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return historyForCurrentUser()
        .where((e) => e.readAt != null && e.readAt!.isAfter(cutoff))
        .length;
  }

  static Future<void> clearCurrentUser() async {
    final uid = api.user?['id'];
    if (uid == null) return;
    await purgeUser(uid);
  }

  static Future<void> purgeUser(dynamic userId) async {
    if (userId == null) return;
    final prefix = '$userId:';
    final next = Map<String, String>.from(_history)
      ..removeWhere((k, _) => k.startsWith(prefix));
    if (next.length == _history.length) return;
    _history = next;
    await _persist();
  }
}

class ReadCheckIcon extends StatelessWidget {
  final dynamic newsId;
  final double size;

  const ReadCheckIcon({
    super.key,
    required this.newsId,
    this.size = 15,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<String>>(
      valueListenable: ReadTracker.readIds,
      builder: (context, ids, _) {
        final key = ReadTracker._entryKey(newsId);
        if (key == null || !ids.contains(key)) {
          return const SizedBox.shrink();
        }
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Tooltip(
            message: 'Sudah dibaca',
            child: Icon(
              Icons.done_all_rounded,
              size: size,
              color: isDark
                  ? const Color(0xFFD28B96)
                  : const Color(0xFF702B40),
            ),
          ),
        );
      },
    );
  }
}

class ReadBadge extends StatelessWidget {
  final dynamic newsId;
  final bool compact;

  const ReadBadge({
    super.key,
    required this.newsId,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<String>>(
      valueListenable: ReadTracker.readIds,
      builder: (context, ids, _) {
        final key = ReadTracker._entryKey(newsId);
        if (key == null || !ids.contains(key)) {
          return const SizedBox.shrink();
        }
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final accent = isDark
            ? const Color(0xFFD28B96)
            : const Color(0xFF702B40);
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 6 : 8,
            vertical: compact ? 2 : 3,
          ),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF3A1D28)
                : const Color(0xFFF1DDE0),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark
                  ? const Color(0x44D28B96)
                  : const Color(0xFFD9A7B2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.done_all_rounded,
                size: compact ? 12 : 13,
                color: accent,
              ),
              const SizedBox(width: 4),
              Text(
                'Sudah dibaca',
                style: TextStyle(
                  fontSize: compact ? 10 : 11,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}