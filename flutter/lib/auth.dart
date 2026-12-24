import 'package:material_ui/material_ui.dart';
import 'api.dart';
import 'ui.dart';
import 'member.dart';
import 'read_tracker.dart';
import 'prefs.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      pass = TextEditingController(),
      confirmPass = TextEditingController();
  bool register = false, busy = false, hidden = true, hiddenConfirm = true;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    pass.dispose();
    confirmPass.dispose();
    super.dispose();
  }

  void _toggleMode() {
    setState(() {
      register = !register;
      pass.clear();
      confirmPass.clear();
      hidden = true;
      hiddenConfirm = true;
    });
    form.currentState?.reset();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      if (register) {
        await api.register(name.text.trim(), email.text.trim(), pass.text);
        if (!mounted) return;
        setState(() {
          register = false;
          pass.clear();
          confirmPass.clear();
          hidden = true;
          hiddenConfirm = true;
        });
        form.currentState?.reset();
        notice(context, 'Akun berhasil dibuat. Silakan masuk.');
      } else {
        await api.login(email.text.trim(), pass.text);
        if (!mounted) return;
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      scrolledUnderElevation: 0,
      leading: IconButton(
        tooltip: 'Kembali',
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.pop(context, false),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: const LinearGradient(
                        colors: [ink, cherryPrimary, blue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33702B40),
                          blurRadius: 20,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.newspaper_rounded,
                          size: 44,
                          color: Colors.white,
                        ),
                        SizedBox(height: 26),
                        Text(
                          'NewsHub.',
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -1.5,
                          ),
                        ),
                        SizedBox(height: 7),
                        Text(
                          'Baca lebih luas. Ceritakan lebih banyak.',
                          style: TextStyle(color: cherrySoft, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    register ? 'Buat akun baru' : 'Selamat datang',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: titleColor(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    register
                        ? 'Mulai perjalanan Anda sebagai pembaca aktif.'
                        : 'Masuk untuk menemukan berita dan berinteraksi dengan berita.',
                    style: TextStyle(color: mutedColor(context)),
                  ),
                  const SizedBox(height: 22),
                  if (register) ...[
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(
                        labelText: 'Nama lengkap',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (s) => (s ?? '').trim().length < 2
                          ? 'Masukkan nama lengkap'
                          : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: (s) =>
                        !(s ?? '').contains('@') ? 'Masukkan email valid' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: pass,
                    obscureText: hidden,
                    onChanged: (_) {
                      if (register) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => hidden = !hidden),
                        icon: Icon(
                          hidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (s) {
                      final pw = s ?? '';
                      if (pw.length < 8) return 'Minimal 8 karakter';
                      if (pw.length > 72) return 'Maksimal 72 karakter';
                      if (register) {
                        if (!RegExp(r'[A-Z]').hasMatch(pw)) {
                          return 'Harus mengandung minimal 1 huruf besar';
                        }
                        if (!RegExp(r'[a-z]').hasMatch(pw)) {
                          return 'Harus mengandung minimal 1 huruf kecil';
                        }
                        if (!RegExp(r'[0-9]').hasMatch(pw)) {
                          return 'Harus mengandung minimal 1 angka';
                        }
                      }
                      return null;
                    },
                  ),
                  if (register) ...[
                    const SizedBox(height: 8),
                    _PasswordRules(password: pass.text),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: confirmPass,
                      obscureText: hiddenConfirm,
                      decoration: InputDecoration(
                        labelText: 'Konfirmasi password',
                        prefixIcon: const Icon(Icons.lock_reset_rounded),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => hiddenConfirm = !hiddenConfirm),
                          icon: Icon(
                            hiddenConfirm
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (s) {
                        final val = s ?? '';
                        if (val.isEmpty) return 'Masukkan konfirmasi password';
                        if (val != pass.text) {
                          return 'Konfirmasi password tidak cocok';
                        }
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: busy
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(register ? 'Daftar sekarang' : 'Masuk'),
                  ),
                  TextButton(
                    onPressed: busy ? null : _toggleMode,
                    child: Text(
                      register
                          ? 'Sudah punya akun? Masuk'
                          : 'Belum punya akun? Daftar',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'PROYEK PRAKTIKUM  •  FLUTTER + MYSQL',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      color: mutedColor(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PasswordRules extends StatelessWidget {
  final String password;
  const _PasswordRules({required this.password});

  Widget _rule(BuildContext context, bool ok, String label) {
    final color = ok
        ? (isDark(context) ? const Color(0xFF4ADE80) : const Color(0xFF15803D))
        : mutedColor(context);
    return Row(
      children: [
        Icon(
          ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 14,
          color: color,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: color,
            fontWeight: ok ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasLen = password.length >= 8;
    final hasCase =
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password);
    final hasNum = RegExp(r'[0-9]').hasMatch(password);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: softColor(context).withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _rule(context, hasLen, 'Minimal 8 karakter'),
          const SizedBox(height: 3),
          _rule(context, hasCase, 'Mengandung huruf besar (A–Z) & kecil (a–z)'),
          const SizedBox(height: 3),
          _rule(context, hasNum, 'Mengandung minimal 1 angka (0–9)'),
        ],
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  final VoidCallback changed;
  final VoidCallback? profileUpdated;
  const ProfilePage({super.key, required this.changed, this.profileUpdated});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool busy = false;
  int? _savedCount;

  @override
  void initState() {
    super.initState();
    if (api.member) _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final rows = await api.list('bookmarks');
      if (mounted) setState(() => _savedCount = rows.length);
    } catch (_) {}
  }

  Future<void> _openHistory() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ReadingHistoryPage()),
    );
    if (mounted && api.member) _loadStats();
  }

  Future<void> _openInterests() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const OnboardingTopicsPage(isOnboarding: false),
      ),
    );
  }

  Future<void> _openNotifPrefs() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationPrefsPage()),
    );
  }

  Future<void> logout() async {
    final ok = await confirm(
      context,
      'Keluar dari akun?',
      'Anda harus masuk kembali untuk menggunakan fitur akun.',
      confirmLabel: 'Keluar',
    );
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      await api.logout();
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        widget.changed();
      }
    }
  }

  Future<void> deleteAccount() async {
    final ctrl = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (d) {
        bool hidePw = true;
        return StatefulBuilder(
          builder: (dCtx, setDialogState) => AlertDialog(
            title: const Text('Hapus akun permanen?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Seluruh komentar, reaksi, bookmark, dan notifikasi Anda akan dihapus permanen. Masukkan password untuk konfirmasi:',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  obscureText: hidePw,
                  decoration: InputDecoration(
                    labelText: 'Password saat ini',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () => setDialogState(() => hidePw = !hidePw),
                      icon: Icon(
                        hidePw
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(d, ctrl.text),
                child: const Text('Hapus akun'),
              ),
            ],
          ),
        );
      },
    );
    if (password == null || !mounted) return;
    if (password.isEmpty) {
      notice(context, 'Masukkan password untuk konfirmasi hapus akun');
      return;
    }
    setState(() => busy = true);
    final uid = api.user?['id'];
    try {
      await api.deleteAccount(password);
      await ReadTracker.purgeUser(uid);
      await AppPrefs.purgeUser(uid);
      if (!mounted) return;
      notice(context, 'Akun berhasil dihapus');
      widget.changed();
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit() async {
    final ctrl = TextEditingController(text: str(api.user?['name']));
    final value = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Edit nama'),
        content: TextField(controller: ctrl),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, ctrl.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (value == null || !mounted) return;
    setState(() => busy = true);
    try {
      final r = await api.request('PUT', 'profile', body: {'name': value});
      api.user = Map<String, dynamic>.from(r['data'] as Map);
      widget.profileUpdated?.call();
      if (mounted) notice(context, 'Profil diperbarui');
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Card(
        color: cardColor(context),
        elevation: 0.5,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              CircleAvatar(
                radius: 38,
                backgroundColor: softColor(context),
                foregroundColor: primaryActionColor(context),
                child: const Icon(Icons.person, size: 38),
              ),
              const SizedBox(height: 16),
              Text(
                str(api.user?['name']),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: titleColor(context),
                ),
              ),
              Text(
                str(api.user?['email']),
                style: TextStyle(color: mutedColor(context)),
              ),
              const SizedBox(height: 10),
              Chip(
                backgroundColor: softColor(context),
                side: BorderSide.none,
                label: Text(
                  api.role.toUpperCase(),
                  style: TextStyle(
                    color: accentColor(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (api.member) ...[
        ValueListenableBuilder<Set<String>>(
          valueListenable: ReadTracker.readIds,
          builder: (context, _, _) {
            final week = ReadTracker.readThisWeekCount();
            final total = ReadTracker.totalReadCount();
            final saved = _savedCount == null ? '-' : '$_savedCount';
            Widget stat(String value, String label) => Expanded(
              child: Column(
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: primaryActionColor(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: mutedColor(context),
                    ),
                  ),
                ],
              ),
            );
            return Card(
              color: cardColor(context),
              elevation: 0.5,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    stat('$week', 'Minggu ini'),
                    stat(saved, 'Tersimpan'),
                    stat('$total', 'Total dibaca'),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Card(
          color: cardColor(context),
          elevation: 0.5,
          child: Column(
            children: [
              ListTile(
                leading: Icon(
                  Icons.history_rounded,
                  color: primaryActionColor(context),
                ),
                title: const Text(
                  'Riwayat Bacaan',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Lihat kembali berita yang pernah dibuka',
                  style: TextStyle(fontSize: 12, color: mutedColor(context)),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _openHistory,
              ),
              Divider(height: 1, color: borderColor(context)),
              ListTile(
                leading: Icon(
                  Icons.tune_rounded,
                  color: primaryActionColor(context),
                ),
                title: const Text(
                  'Topik Favorit',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Atur minat untuk feed "Untuk Kamu"',
                  style: TextStyle(fontSize: 12, color: mutedColor(context)),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _openInterests,
              ),
              Divider(height: 1, color: borderColor(context)),
              ListTile(
                leading: Icon(
                  Icons.notifications_active_outlined,
                  color: primaryActionColor(context),
                ),
                title: const Text(
                  'Notifikasi Minat',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Breaking News & berita kategori pilihan',
                  style: TextStyle(fontSize: 12, color: mutedColor(context)),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _openNotifPrefs,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
      ValueListenableBuilder<ThemeMode>(
        valueListenable: themeModeNotifier,
        builder: (context, mode, _) {
          final dark = mode == ThemeMode.dark;
          return Card(
            color: cardColor(context),
            elevation: 0.5,
            child: SwitchListTile(
              secondary: Icon(
                dark ? Icons.dark_mode_rounded : Icons.light_mode_outlined,
                color: primaryActionColor(context),
              ),
              title: Text(
                'Mode Gelap',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: titleColor(context),
                ),
              ),
              subtitle: Text(
                dark ? 'Tema gelap aktif' : 'Tema terang aktif',
                style: TextStyle(fontSize: 12.5, color: mutedColor(context)),
              ),
              value: dark,
              onChanged: (val) => toggleThemeMode(val),
            ),
          );
        },
      ),
      const SizedBox(height: 14),
      OutlinedButton.icon(
        onPressed: busy ? null : edit,
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryActionColor(context),
          side: BorderSide(color: primaryActionColor(context)),
          minimumSize: const Size(0, 48),
        ),
        icon: const Icon(Icons.edit),
        label: const Text('Edit nama'),
      ),
      const SizedBox(height: 10),
      FilledButton.tonalIcon(
        onPressed: busy ? null : logout,
        style: FilledButton.styleFrom(
          backgroundColor: softColor(context),
          foregroundColor: primaryActionColor(context),
          minimumSize: const Size(0, 48),
        ),
        icon: const Icon(Icons.logout),
        label: const Text('Keluar'),
      ),
      if (api.member) ...[
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: busy ? null : deleteAccount,
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFDC2626),
            side: const BorderSide(color: Color(0x66DC2626)),
            minimumSize: const Size(0, 48),
          ),
          icon: const Icon(Icons.delete_forever_outlined),
          label: const Text('Hapus akun'),
        ),
      ],
    ],
  );
}

class ReadingHistoryPage extends StatefulWidget {
  const ReadingHistoryPage({super.key});
  @override
  State<ReadingHistoryPage> createState() => _ReadingHistoryPageState();
}

class _ReadingHistoryPageState extends State<ReadingHistoryPage> {
  late Future<List<Json>> future;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = api.list('articles');
  }

  Future<void> _clear() async {
    final ok = await confirm(
      context,
      'Hapus riwayat bacaan?',
      'Daftar riwayat dan tanda sudah dibaca di perangkat ini akan dibersihkan.',
    );
    if (!ok || !mounted) return;
    await ReadTracker.clearCurrentUser();
    if (mounted) notice(context, 'Riwayat bacaan dibersihkan');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Bacaan'),
        actions: [
          ValueListenableBuilder<Set<String>>(
            valueListenable: ReadTracker.readIds,
            builder: (_, _, _) => ReadTracker.totalReadCount() == 0
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Hapus riwayat',
                    onPressed: _clear,
                    icon: const Icon(Icons.delete_outline),
                  ),
          ),
        ],
      ),
      body: FutureBuilder<List<Json>>(
        future: future,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) return LoadError(s.error!, () => setState(reload));
          final byId = {for (final a in s.data!) number(a['id']): a};
          return ValueListenableBuilder<Set<String>>(
            valueListenable: ReadTracker.readIds,
            builder: (_, _, _) {
              final entries = ReadTracker.historyForCurrentUser()
                  .where((e) => byId.containsKey(e.id))
                  .toList();
              if (entries.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Belum ada riwayat bacaan.',
                      style: TextStyle(color: mutedColor(context)),
                    ),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: entries.length,
                itemBuilder: (_, i) {
                  final e = entries[i];
                  final a = byId[e.id]!;
                  final when = e.readAt == null
                      ? 'Sebelumnya'
                      : formatTime(e.readAt!.toIso8601String());
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 4),
                        child: Text(
                          'Dibaca $when',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: mutedColor(context),
                          ),
                        ),
                      ),
                      NewsCard(
                        a,
                        () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => InteractiveDetail(
                                e.id,
                                login: () async => false,
                              ),
                            ),
                          );
                          if (mounted) setState(reload);
                        },
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class NotificationPrefsPage extends StatefulWidget {
  const NotificationPrefsPage({super.key});
  @override
  State<NotificationPrefsPage> createState() => _NotificationPrefsPageState();
}

class _NotificationPrefsPageState extends State<NotificationPrefsPage> {
  bool loading = true, busy = false, breakingEnabled = true;
  Object? error;
  List<Json> cats = const [];
  Set<int> selected = {};

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final res = await Future.wait([
        api.list('categories'),
        api.notificationPrefs(),
      ]);
      if (!mounted) return;
      final p = res[1] as ({bool breakingEnabled, List<int> categoryIds});
      setState(() {
        cats = res[0] as List<Json>;
        breakingEnabled = p.breakingEnabled;
        selected = p.categoryIds.toSet();
        loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e;
          loading = false;
        });
      }
    }
  }

  Future<void> save() async {
    setState(() => busy = true);
    try {
      await api.saveNotificationPrefs(
        breakingEnabled: breakingEnabled,
        categoryIds: selected.toList(),
      );
      if (!mounted) return;
      notice(context, 'Pengaturan notifikasi disimpan');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi Minat')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? LoadError(error!, load)
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  color: cardColor(context),
                  elevation: 0.5,
                  child: SwitchListTile(
                    secondary: const Icon(
                      Icons.bolt_rounded,
                      color: Color(0xFFDC2626),
                    ),
                    title: const Text(
                      'Breaking News',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Terima notifikasi in-app saat redaksi menerbitkan berita penting.',
                      style: TextStyle(fontSize: 12, color: mutedColor(context)),
                    ),
                    value: breakingEnabled,
                    onChanged: busy
                        ? null
                        : (v) => setState(() => breakingEnabled = v),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Kategori pilihan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: titleColor(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih kategori yang ingin memicu notifikasi berita baru.',
                  style: TextStyle(fontSize: 12.5, color: mutedColor(context)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: cats.map((cat) {
                    final id = number(cat['id']);
                    return FilterChip(
                      label: Text(str(cat['name'])),
                      selected: selected.contains(id),
                      onSelected: busy
                          ? null
                          : (val) => setState(() {
                              if (val) {
                                selected.add(id);
                              } else {
                                selected.remove(id);
                              }
                            }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: busy ? null : save,
                  child: Text(busy ? 'Menyimpan...' : 'Simpan pengaturan'),
                ),
              ],
            ),
    );
  }
}