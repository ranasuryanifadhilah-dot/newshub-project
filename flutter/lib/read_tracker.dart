import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

class ReadTracker {
  static const String _storageKey = 'newshub_read_news_ids';
  static final ValueNotifier<Set<String>> readIds = ValueNotifier<Set<String>>(
    {},
  );

  static String? _entryKey(dynamic newsId) {
    final userId = api.user?['id'];
    if (userId == null || newsId == null) return null;
    return '$userId:$newsId';
  }

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_storageKey) ?? <String>[];
    readIds.value = saved.toSet();
  }

  static bool isRead(dynamic newsId) {
    final key = _entryKey(newsId);
    if (key == null) return false;
    return readIds.value.contains(key);
  }

  static Future<void> markAsRead(dynamic newsId) async {
    final key = _entryKey(newsId);
    if (key == null || readIds.value.contains(key)) return;

    final updated = {...readIds.value, key};
    readIds.value = updated;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, updated.toList());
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