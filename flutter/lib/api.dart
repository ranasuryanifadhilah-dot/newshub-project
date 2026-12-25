import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef Json = Map<String, dynamic>;
int number(Object? x) => int.tryParse('$x') ?? 0;
String str(Object? x) => x?.toString() ?? '';

class Api {
  static const base = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2/newshub_api/index.php',
  );

  static const _tokenKey = 'newshub_auth_token';

  String? token;
  Json? user;
  String get role => str(user?['role']);
  bool get member => role == 'member';
  bool get admin => role == 'admin';

  String resolveImage(String url) {
    final clean = url.trim();
    if (clean.isEmpty ||
        clean.startsWith('http://') ||
        clean.startsWith('https://')) {
      return clean;
    }
    final root = base.replaceFirst(RegExp(r'index\.php$'), '');
    return '$root$clean';
  }

  Future<Json> _uploadFile(
    String action,
    List<int> bytes,
    String filename,
  ) async {
    final uri = Uri.parse(base).replace(queryParameters: {'action': action});
    final req = http.MultipartRequest('POST', uri);
    if (token != null) req.headers['X-Auth-Token'] = token!;
    req.files.add(
      http.MultipartFile.fromBytes('image', bytes, filename: filename),
    );
    final res = await (() async => http.Response.fromStream(
      await req.send(),
    ))().timeout(const Duration(seconds: 30));
    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw Exception('Respons upload bukan JSON. Periksa PHP.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Respons tidak valid');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}: ${decoded['message']}');
    }
    return decoded;
  }

  Future<String> uploadImage(List<int> bytes, String filename) async =>
      str((await _uploadFile('upload', bytes, filename))['url']);

  Future<void> uploadAvatar(List<int> bytes, String filename) async {
    final decoded = await _uploadFile('upload_avatar', bytes, filename);
    user = Map<String, dynamic>.from(decoded['data'] as Map);
  }

  Future<void> removeAvatar() async {
    final r = await request('DELETE', 'avatar');
    user = Map<String, dynamic>.from(r['data'] as Map);
  }

  Future<void> updateName(String name) async {
    final r = await request('PUT', 'profile', body: {'name': name});
    user = Map<String, dynamic>.from(r['data'] as Map);
  }

  Future<int> changePassword(String currentPassword, String newPassword) async {
    final r = await request(
      'PUT',
      'change_password',
      body: {'current_password': currentPassword, 'new_password': newPassword},
    );
    return number(r['revoked_sessions']);
  }

  Future<int> logoutOtherSessions() async {
    final r = await request('POST', 'logout_others');
    return number(r['revoked_sessions']);
  }

  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_tokenKey);
    if (saved == null || saved.isEmpty) return;

    token = saved;
    try {
      final r = await request('GET', 'profile');
      user = Map<String, dynamic>.from(r['data'] as Map);
    } catch (e) {
      token = null;
      user = null;
      if ('$e'.contains('HTTP 401')) {
        await prefs.remove(_tokenKey);
      }
    }
  }

  Future<Json> request(
    String method,
    String action, {
    int? id,
    Json? body,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse(base).replace(
      queryParameters: {
        'action': action,
        if (id != null) 'id': '$id',
        ...?query,
      },
    );
    final req = http.Request(method, uri);
    req.headers['Content-Type'] = 'application/json';
    if (token != null) req.headers['X-Auth-Token'] = token!;
    if (body != null) req.body = jsonEncode(body);
    final res = await (() async => http.Response.fromStream(
      await req.send(),
    ))().timeout(const Duration(seconds: 15));
    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw Exception('Respons bukan JSON. Periksa URL dan PHP.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Respons tidak valid');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}: ${decoded['message']}');
    }
    return decoded;
  }

  Future<List<Json>> list(String action, {int? id}) async {
    final r = await request('GET', action, id: id);
    return (r['data'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Json> detail(int id, {bool trackView = false}) async =>
      Map<String, dynamic>.from(
        (await request(
              'GET',
              'articles',
              id: id,
              query: trackView ? const {'track_view': '1'} : null,
            ))['data']
            as Map,
      );

  Future<void> login(String email, String password) async {
    final r = await request(
      'POST',
      'login',
      body: {'email': email, 'password': password},
    );
    user = Map<String, dynamic>.from(r['user'] as Map);
    token = r['token'] as String;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token!);
  }

  Future<void> register(String name, String email, String password) async {
    await request(
      'POST',
      'register',
      body: {'name': name, 'email': email, 'password': password},
    );
  }

  Future<void> logout() async {
    try {
      await request('POST', 'logout');
    } finally {
      token = null;
      user = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
    }
  }

  Future<void> deleteAccount(String password) async {
    await request('DELETE', 'profile', body: {'password': password});
    token = null;
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<({List<Json> items, int unreadCount})> notifications() async {
    final r = await request('GET', 'notifications');
    final items = (r['data'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return (items: items, unreadCount: number(r['unread_count']));
  }

  Future<int> markNotificationRead([int? id]) async {
    final r = await request('PUT', 'notifications', id: id);
    return number(r['unread_count']);
  }

  Future<Json> reportComment(int commentId, String reason, String note) async =>
      request(
        'POST',
        'comment_reports',
        id: commentId,
        body: {'reason': reason, 'note': note},
      );

  Future<List<Json>> commentReports() => list('comment_reports');

  Future<void> updateReportStatus(int commentId, String status) async {
    await request(
      'PUT',
      'comment_reports',
      id: commentId,
      body: {'status': status},
    );
  }

  Future<void> setCommentStatus(int commentId, String status) async {
    await request(
      'PUT',
      'comment_status',
      id: commentId,
      body: {'status': status},
    );
  }

  Future<void> updateMemberStatus(
    int userId, {
    int? muteHours,
    bool? isActive,
  }) async {
    await request(
      'PUT',
      'member_status',
      id: userId,
      body: {
        'mute_hours': ?muteHours,
        'is_active': ?isActive,
      },
    );
  }

  Future<({bool breakingEnabled, List<int> categoryIds})>
  notificationPrefs() async {
    final r = await request('GET', 'notification_prefs');
    final data = Map<String, dynamic>.from(r['data'] as Map);
    final raw = (data['category_ids'] as List?) ?? const [];
    return (
      breakingEnabled: data['breaking_enabled'] != false,
      categoryIds: raw.map(number).where((id) => id > 0).toList(),
    );
  }

  Future<void> saveNotificationPrefs({
    required bool breakingEnabled,
    required List<int> categoryIds,
  }) async {
    await request(
      'PUT',
      'notification_prefs',
      body: {'breaking_enabled': breakingEnabled, 'category_ids': categoryIds},
    );
  }
}

final api = Api();