import 'package:forui/forui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'api.dart';
import 'member.dart';
import 'prefs.dart';
import 'read_tracker.dart';
import 'ui.dart';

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
      leading: IconButton(
        tooltip: 'Kembali',
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.pop(context, false),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: borderColor(context)),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    register ? 'REGISTRASI PEMBACA' : 'AKSES PEMBACA',
                    style: bodyStyle(
                      context,
                      size: 11,
                      weight: FontWeight.w700,
                      color: accentColor(context),
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(
                      text: 'NewsHub',
                      style: headingStyle(context, size: 34, letterSpacing: -1),
                      children: [
                        TextSpan(
                          text: '.',
                          style: headingStyle(
                            context,
                            size: 36,
                            color: accentColor(context),
                            letterSpacing: -1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 32,
                      height: 2,
                      color: titleColor(context),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    register ? 'Buat akun baru' : 'Masuk ke akun Anda',
                    style: headingStyle(context, size: 22),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    register
                        ? 'Mulai perjalanan membaca berita yang terkurasi.'
                        : 'Baca lebih luas, simpan artikel, dan ikut berdiskusi.',
                    style: bodyStyle(
                      context,
                      size: 13.5,
                      color: mutedColor(context),
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  EditorialCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (register) ...[
                          TextFormField(
                            controller: name,
                            decoration: const InputDecoration(
                              labelText: 'Nama lengkap',
                              prefixIcon: Icon(Icons.person_outline, size: 20),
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
                            prefixIcon: Icon(Icons.mail_outline, size: 20),
                          ),
                          validator: (s) => !(s ?? '').contains('@')
                              ? 'Masukkan email valid'
                              : null,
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
                            prefixIcon: const Icon(Icons.lock_outline, size: 20),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => hidden = !hidden),
                              icon: Icon(
                                hidden
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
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
                          const SizedBox(height: 10),
                          _PasswordRules(password: pass.text),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: confirmPass,
                            obscureText: hiddenConfirm,
                            decoration: InputDecoration(
                              labelText: 'Konfirmasi password',
                              prefixIcon: const Icon(
                                Icons.lock_reset_rounded,
                                size: 20,
                              ),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => hiddenConfirm = !hiddenConfirm,
                                ),
                                icon: Icon(
                                  hiddenConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                ),
                              ),
                            ),
                            validator: (s) {
                              final val = s ?? '';
                              if (val.isEmpty) {
                                return 'Masukkan konfirmasi password';
                              }
                              if (val != pass.text) {
                                return 'Konfirmasi password tidak cocok';
                              }
                              return null;
                            },
                          ),
                        ],
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: busy ? null : submit,
                          child: busy
                              ? SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: isDark(context) ? ink : Colors.white,
                                  ),
                                )
                              : Text(register ? 'Daftar sekarang' : 'Masuk'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: busy ? null : _toggleMode,
                    child: Text(
                      register
                          ? 'Sudah punya akun? Masuk'
                          : 'Belum punya akun? Daftar',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'NEWSHUB EDITORIAL  •  FLUTTER + MYSQL',
                    textAlign: TextAlign.center,
                    style: bodyStyle(
                      context,
                      size: 10,
                      color: subtleColor(context),
                      letterSpacing: 1.2,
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
        Expanded(
          child: Text(
            label,
            style: bodyStyle(
              context,
              size: 11.5,
              color: color,
              weight: ok ? FontWeight.w600 : FontWeight.w400,
            ),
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
        color: paperColor(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _rule(context, hasLen, 'Minimal 8 karakter'),
          const SizedBox(height: 4),
          _rule(context, hasCase, 'Mengandung huruf besar (A–Z) & kecil (a–z)'),
          const SizedBox(height: 4),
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

  Future<void> _openAccountSettings() async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AccountSettingsPage(
          profileUpdated: widget.profileUpdated,
        ),
      ),
    );
    if (!mounted) return;
    if (deleted == true) {
      widget.changed();
      return;
    }
    setState(() {});
    widget.profileUpdated?.call();
    if (api.member) _loadStats();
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

  @override
  Widget build(BuildContext context) {
    final nameStr = str(api.user?['name']);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
      children: [
        EditorialCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              _UserAvatar(radius: 28, onTap: _openAccountSettings),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nameStr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: headingStyle(context, size: 20),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      str(api.user?['email']),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: bodyStyle(context, size: 13, color: mutedColor(context)),
                    ),
                    const SizedBox(height: 8),
                    FBadge(
                      variant: FBadgeVariant.secondary,
                      child: Text(api.role.toUpperCase()),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (api.member) ...[
          ValueListenableBuilder<Set<String>>(
            valueListenable: ReadTracker.readIds,
            builder: (context, _, _) {
              final week = ReadTracker.readThisWeekCount();
              final total = ReadTracker.totalReadCount();
              final saved = _savedCount == null ? '–' : '$_savedCount';
              Widget stat(String value, String label) => Expanded(
                child: Column(
                  children: [
                    Text(value, style: headingStyle(context, size: 22)),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: bodyStyle(
                        context,
                        size: 11.5,
                        color: mutedColor(context),
                      ),
                    ),
                  ],
                ),
              );
              return EditorialCard(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      stat('$week', 'Minggu ini'),
                      VerticalDivider(color: borderColor(context), width: 1),
                      stat(saved, 'Tersimpan'),
                      VerticalDivider(color: borderColor(context), width: 1),
                      stat('$total', 'Total dibaca'),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
        EditorialCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (api.member) ...[
                ListTile(
                  leading: Icon(Icons.history_rounded, color: titleColor(context)),
                  title: Text(
                    'Riwayat Bacaan',
                    style: bodyStyle(context, weight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Lihat kembali berita yang pernah dibuka',
                    style: bodyStyle(context, size: 12, color: mutedColor(context)),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: mutedColor(context)),
                  onTap: _openHistory,
                ),
                const FDivider(),
                ListTile(
                  leading: Icon(Icons.tune_rounded, color: titleColor(context)),
                  title: Text(
                    'Topik Favorit',
                    style: bodyStyle(context, weight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Atur minat untuk feed "Untuk Kamu"',
                    style: bodyStyle(context, size: 12, color: mutedColor(context)),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: mutedColor(context)),
                  onTap: _openInterests,
                ),
                const FDivider(),
                ListTile(
                  leading: Icon(
                    Icons.notifications_none_rounded,
                    color: titleColor(context),
                  ),
                  title: Text(
                    'Notifikasi Minat',
                    style: bodyStyle(context, weight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Breaking News & berita kategori pilihan',
                    style: bodyStyle(context, size: 12, color: mutedColor(context)),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: mutedColor(context)),
                  onTap: _openNotifPrefs,
                ),
                const FDivider(),
              ],
              ListTile(
                leading: Icon(
                  Icons.manage_accounts_outlined,
                  color: titleColor(context),
                ),
                title: Text(
                  'Pengaturan Akun',
                  style: bodyStyle(context, weight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Nama, foto profil, password & keamanan',
                  style: bodyStyle(context, size: 12, color: mutedColor(context)),
                ),
                trailing: Icon(Icons.chevron_right_rounded, color: mutedColor(context)),
                onTap: _openAccountSettings,
              ),
              const FDivider(),
              ValueListenableBuilder<ThemeMode>(
                valueListenable: themeModeNotifier,
                builder: (context, mode, _) {
                  final dark = mode == ThemeMode.dark;
                  return SwitchListTile(
                    secondary: Icon(
                      dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                      color: titleColor(context),
                    ),
                    title: Text(
                      'Mode Gelap',
                      style: bodyStyle(context, weight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      dark ? 'Tema gelap aktif' : 'Tema terang aktif',
                      style: bodyStyle(context, size: 12, color: mutedColor(context)),
                    ),
                    value: dark,
                    onChanged: (val) => toggleThemeMode(val),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: busy ? null : logout,
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Keluar'),
        ),
      ],
    );
  }
}

class _UserAvatar extends StatelessWidget {
  final double radius;
  final bool showEditBadge;
  final VoidCallback? onTap;
  const _UserAvatar({
    required this.radius,
    this.showEditBadge = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nameStr = str(api.user?['name']).trim();
    final initial = nameStr.isNotEmpty ? nameStr[0].toUpperCase() : '?';
    final url = api.resolveImage(str(api.user?['avatar_url']));
    final size = radius * 2;
    Widget fallback() => CircleAvatar(
      radius: radius,
      backgroundColor: softColor(context),
      foregroundColor: titleColor(context),
      child: Text(initial, style: headingStyle(context, size: radius * 0.78)),
    );
    final circle = url.isEmpty
        ? fallback()
        : ClipOval(
            child: Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback(),
            ),
          );
    final content = showEditBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              circle,
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: primaryActionColor(context),
                    shape: BoxShape.circle,
                    border: Border.all(color: cardColor(context), width: 2),
                  ),
                  child: Icon(
                    Icons.camera_alt_outlined,
                    size: 14,
                    color: isDark(context) ? ink : Colors.white,
                  ),
                ),
              ),
            ],
          )
        : circle;
    return onTap == null
        ? content
        : InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: content,
          );
  }
}

String _formatIndoDate(String raw, {bool withTime = false}) {
  final dt = DateTime.tryParse(raw.trim().replaceFirst(' ', 'T'));
  if (dt == null) return '-';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  final base = '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  if (!withTime) return base;
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '$base $hh:$mm';
}

class AccountSettingsPage extends StatefulWidget {
  final VoidCallback? profileUpdated;
  const AccountSettingsPage({super.key, this.profileUpdated});
  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  final _picker = ImagePicker();
  bool busy = false;

  void _syncProfile() {
    widget.profileUpdated?.call();
    if (mounted) setState(() {});
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Text(
      text,
      style: bodyStyle(
        context,
        size: 11,
        weight: FontWeight.w700,
        color: mutedColor(context),
        letterSpacing: 1.1,
      ),
    ),
  );

  Future<void> _pickAvatar() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        if (mounted) notice(context, 'Ukuran foto maksimal 2 MB');
        return;
      }
      setState(() => busy = true);
      await api.uploadAvatar(bytes, picked.name);
      _syncProfile();
      if (mounted) notice(context, 'Foto profil diperbarui');
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _removeAvatar() async {
    final ok = await confirm(
      context,
      'Hapus foto profil?',
      'Avatar akan kembali menampilkan huruf inisial nama Anda.',
      confirmLabel: 'Hapus',
    );
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      await api.removeAvatar();
      _syncProfile();
      if (mounted) notice(context, 'Foto profil dihapus');
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _editName() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: str(api.user?['name'])),
    );
    if (value == null || !mounted) return;
    setState(() => busy = true);
    try {
      await api.updateName(value);
      _syncProfile();
      if (mounted) notice(context, 'Nama berhasil diperbarui');
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _changePassword() async {
    final res = await showDialog<({String current, String next})>(
      context: context,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (res == null || !mounted) return;
    setState(() => busy = true);
    try {
      final revoked = await api.changePassword(res.current, res.next);
      if (!mounted) return;
      notice(
        context,
        revoked > 0
            ? 'Password diperbarui ($revoked sesi perangkat lain diakhiri)'
            : 'Password berhasil diperbarui',
      );
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _logoutOthers() async {
    final ok = await confirm(
      context,
      'Keluar dari perangkat lain?',
      'Semua sesi login selain perangkat ini akan segera diakhiri.',
      confirmLabel: 'Akhiri sesi',
    );
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      final revoked = await api.logoutOtherSessions();
      if (!mounted) return;
      notice(
        context,
        revoked > 0
            ? '$revoked sesi perangkat lain berhasil diakhiri'
            : 'Tidak ada sesi aktif di perangkat lain',
      );
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _clearLocalData() async {
    final ok = await confirm(
      context,
      'Bersihkan data lokal?',
      'Riwayat pencarian dan daftar riwayat bacaan di perangkat ini akan dihapus.',
      confirmLabel: 'Bersihkan',
    );
    if (!ok || !mounted) return;
    await SearchHistoryPrefs.clear();
    await ReadTracker.clearCurrentUser();
    if (mounted) notice(context, 'Data lokal dibersihkan');
  }

  Future<void> _deleteAccount() async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _PasswordConfirmDialog(
        title: 'Hapus akun permanen?',
        message:
            'Seluruh komentar, reaksi, bookmark, dan notifikasi Anda akan dihapus permanen. Masukkan password untuk konfirmasi:',
        confirmLabel: 'Hapus akun',
        destructive: true,
      ),
    );
    if (password == null || !mounted) return;
    setState(() => busy = true);
    final uid = api.user?['id'];
    try {
      await api.deleteAccount(password);
      await ReadTracker.purgeUser(uid);
      await AppPrefs.purgeUser(uid);
      if (!mounted) return;
      notice(context, 'Akun berhasil dihapus');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = str(api.user?['name']);
    final email = str(api.user?['email']);
    final hasAvatar = str(api.user?['avatar_url']).trim().isNotEmpty;
    final mutedRaw = str(api.user?['muted_until']).trim();
    final mutedDt = mutedRaw.isEmpty
        ? null
        : DateTime.tryParse(mutedRaw.replaceFirst(' ', 'T'));
    final isMutedNow = mutedDt != null && mutedDt.isAfter(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Akun'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: borderColor(context)),
        ),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
            children: [
              EditorialCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                child: Column(
                  children: [
                    _UserAvatar(
                      radius: 40,
                      showEditBadge: true,
                      onTap: busy ? null : _pickAvatar,
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: busy ? null : _pickAvatar,
                          icon: const Icon(Icons.photo_library_outlined, size: 17),
                          label: const Text('Ganti foto'),
                        ),
                        if (hasAvatar)
                          TextButton.icon(
                            onPressed: busy ? null : _removeAvatar,
                            style: TextButton.styleFrom(
                              foregroundColor: dangerColor(context),
                            ),
                            icon: const Icon(Icons.delete_outline, size: 17),
                            label: const Text('Hapus foto'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Format JPG, PNG, atau WEBP • maks. 2 MB',
                      style: bodyStyle(context, size: 11.5, color: mutedColor(context)),
                    ),
                  ],
                ),
              ),
              _sectionLabel('INFORMASI AKUN'),
              EditorialCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.badge_outlined, color: titleColor(context)),
                      title: Text(
                        'Ganti nama',
                        style: bodyStyle(context, weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: bodyStyle(context, size: 12.5, color: mutedColor(context)),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: mutedColor(context)),
                      onTap: busy ? null : _editName,
                    ),
                    const FDivider(),
                    ListTile(
                      leading: Icon(Icons.mail_outline_rounded, color: titleColor(context)),
                      title: Text(
                        'Email',
                        style: bodyStyle(context, weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: bodyStyle(context, size: 12.5, color: mutedColor(context)),
                      ),
                    ),
                    if (isMutedNow) ...[
                      const FDivider(),
                      ListTile(
                        leading: Icon(Icons.volume_off_outlined, color: dangerColor(context)),
                        title: Text(
                          'Status komentar',
                          style: bodyStyle(
                            context,
                            weight: FontWeight.w600,
                            color: dangerColor(context),
                          ),
                        ),
                        subtitle: Text(
                          'Dibisukan hingga ${_formatIndoDate(mutedRaw, withTime: true)}',
                          style: bodyStyle(context, size: 12.5, color: dangerColor(context)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _sectionLabel('KEAMANAN'),
              EditorialCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.lock_reset_rounded, color: titleColor(context)),
                      title: Text(
                        'Ganti password',
                        style: bodyStyle(context, weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Perbarui sandi & amankan akun dari perangkat lain',
                        style: bodyStyle(context, size: 12, color: mutedColor(context)),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: mutedColor(context)),
                      onTap: busy ? null : _changePassword,
                    ),
                    const FDivider(),
                    ListTile(
                      leading: Icon(Icons.devices_rounded, color: titleColor(context)),
                      title: Text(
                        'Keluar dari perangkat lain',
                        style: bodyStyle(context, weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Akhiri semua sesi login kecuali perangkat ini',
                        style: bodyStyle(context, size: 12, color: mutedColor(context)),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: mutedColor(context)),
                      onTap: busy ? null : _logoutOthers,
                    ),
                  ],
                ),
              ),
              if (api.member) ...[
                _sectionLabel('DATA LOKAL'),
                EditorialCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: Icon(
                      Icons.cleaning_services_outlined,
                      color: titleColor(context),
                    ),
                    title: Text(
                      'Bersihkan data lokal',
                      style: bodyStyle(context, weight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Hapus riwayat pencarian & bacaan di perangkat ini',
                      style: bodyStyle(context, size: 12, color: mutedColor(context)),
                    ),
                    trailing: Icon(Icons.chevron_right_rounded, color: mutedColor(context)),
                    onTap: busy ? null : _clearLocalData,
                  ),
                ),
                _sectionLabel('ZONA BERBAHAYA'),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: dangerColor(context).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Menghapus akun akan menghilangkan seluruh komentar, reaksi, bookmark, dan notifikasi secara permanen.',
                        style: bodyStyle(
                          context,
                          size: 12.5,
                          color: mutedColor(context),
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: busy ? null : _deleteAccount,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: dangerColor(context),
                          side: BorderSide(
                            color: dangerColor(context).withValues(alpha: 0.5),
                          ),
                        ),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Hapus akun permanen'),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          if (busy)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  final String initial;
  const _NameDialog({required this.initial});
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _ctrl = TextEditingController(text: widget.initial);
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ganti nama'),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _ctrl,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Nama lengkap',
          prefixIcon: Icon(Icons.person_outline, size: 20),
        ),
        validator: (s) {
          final v = (s ?? '').trim();
          if (v.length < 2) return 'Minimal 2 karakter';
          if (v.length > 100) return 'Maksimal 100 karakter';
          return null;
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, _ctrl.text.trim());
          }
        },
        child: const Text('Simpan'),
      ),
    ],
  );
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();
  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _curCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _hideCur = true, _hideNew = true, _hideConfirm = true;

  @override
  void dispose() {
    _curCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ganti password'),
    content: SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _curCtrl,
              obscureText: _hideCur,
              decoration: InputDecoration(
                labelText: 'Password saat ini',
                prefixIcon: const Icon(Icons.lock_outline, size: 20),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _hideCur = !_hideCur),
                  icon: Icon(
                    _hideCur
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                ),
              ),
              validator: (s) =>
                  (s ?? '').isEmpty ? 'Password saat ini wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _newCtrl,
              obscureText: _hideNew,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Password baru',
                prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _hideNew = !_hideNew),
                  icon: Icon(
                    _hideNew
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                ),
              ),
              validator: (s) {
                final pw = s ?? '';
                if (pw.length < 8) return 'Minimal 8 karakter';
                if (pw.length > 72) return 'Maksimal 72 karakter';
                if (!RegExp(r'[A-Z]').hasMatch(pw)) return 'Wajib huruf besar';
                if (!RegExp(r'[a-z]').hasMatch(pw)) return 'Wajib huruf kecil';
                if (!RegExp(r'[0-9]').hasMatch(pw)) return 'Wajib angka';
                if (pw == _curCtrl.text) {
                  return 'Harus berbeda dari password saat ini';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            _PasswordRules(password: _newCtrl.text),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmCtrl,
              obscureText: _hideConfirm,
              decoration: InputDecoration(
                labelText: 'Konfirmasi password baru',
                prefixIcon: const Icon(Icons.verified_user_outlined, size: 20),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _hideConfirm = !_hideConfirm),
                  icon: Icon(
                    _hideConfirm
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                ),
              ),
              validator: (s) =>
                  s != _newCtrl.text ? 'Konfirmasi password tidak cocok' : null,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, (
              current: _curCtrl.text,
              next: _newCtrl.text,
            ));
          }
        },
        child: const Text('Simpan'),
      ),
    ],
  );
}

class _PasswordConfirmDialog extends StatefulWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final bool destructive;
  const _PasswordConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.destructive = false,
  });
  @override
  State<_PasswordConfirmDialog> createState() => _PasswordConfirmDialogState();
}

class _PasswordConfirmDialogState extends State<_PasswordConfirmDialog> {
  final _ctrl = TextEditingController();
  bool _hidePw = true;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.message),
        const SizedBox(height: 12),
        TextField(
          controller: _ctrl,
          obscureText: _hidePw,
          decoration: InputDecoration(
            labelText: 'Password saat ini',
            prefixIcon: const Icon(Icons.lock_outline, size: 20),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _hidePw = !_hidePw),
              icon: Icon(
                _hidePw
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        style: widget.destructive
            ? FilledButton.styleFrom(
                backgroundColor: dangerColor(context),
                foregroundColor: Colors.white,
              )
            : null,
        onPressed: () {
          if (_ctrl.text.isEmpty) {
            notice(context, 'Masukkan password untuk konfirmasi');
            return;
          }
          Navigator.pop(context, _ctrl.text);
        },
        child: Text(widget.confirmLabel),
      ),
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
                    icon: const Icon(Icons.delete_outline, size: 21),
                  ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: borderColor(context)),
        ),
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
                  child: Text(
                    'Belum ada riwayat bacaan.',
                    style: bodyStyle(context, color: mutedColor(context)),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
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
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Dibaca $when',
                          style: bodyStyle(
                            context,
                            size: 11.5,
                            weight: FontWeight.w500,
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
      appBar: AppBar(
        title: const Text('Notifikasi Minat'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: borderColor(context)),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? LoadError(error!, load)
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                EditorialCard(
                  padding: EdgeInsets.zero,
                  child: SwitchListTile(
                    secondary: Icon(Icons.bolt_rounded, color: dangerColor(context)),
                    title: Text(
                      'Breaking News',
                      style: bodyStyle(context, weight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Terima notifikasi in-app saat redaksi menerbitkan berita penting.',
                      style: bodyStyle(context, size: 12, color: mutedColor(context)),
                    ),
                    value: breakingEnabled,
                    onChanged: busy
                        ? null
                        : (v) => setState(() => breakingEnabled = v),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Kategori pilihan', style: headingStyle(context, size: 17)),
                const SizedBox(height: 4),
                Text(
                  'Pilih kategori yang ingin memicu notifikasi berita baru.',
                  style: bodyStyle(context, size: 12.5, color: mutedColor(context)),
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
