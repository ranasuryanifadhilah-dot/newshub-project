import 'package:material_ui/material_ui.dart';
import 'api.dart';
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
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    register
                        ? 'Mulai perjalanan Anda sebagai pembaca aktif.'
                        : 'Masuk untuk menemukan berita dan berinteraksi dengan berita.',
                    style: const TextStyle(color: Colors.black54),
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
                    validator: (s) =>
                        (s ?? '').length < 8 ? 'Minimal 8 karakter' : null,
                  ),
                  if (register) ...[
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
                  const Text(
                    'PROYEK PRAKTIKUM  •  FLUTTER + MYSQL',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      color: Colors.black54,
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

class ProfilePage extends StatefulWidget {
  final VoidCallback changed;
  const ProfilePage({super.key, required this.changed});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool busy = false;

  Future<void> logout() async {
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
        color: Colors.white,
        elevation: 0.5,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 38,
                backgroundColor: cherrySoft,
                foregroundColor: cherryPrimary,
                child: Icon(Icons.person, size: 38),
              ),
              const SizedBox(height: 16),
              Text(
                str(api.user?['name']),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: ink,
                ),
              ),
              Text(
                str(api.user?['email']),
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 10),
              Chip(
                backgroundColor: cherrySoft,
                side: BorderSide.none,
                label: Text(
                  api.role.toUpperCase(),
                  style: const TextStyle(
                    color: blue,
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
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: busy ? null : edit,
        style: OutlinedButton.styleFrom(
          foregroundColor: cherryPrimary,
          side: const BorderSide(color: cherryPrimary),
          minimumSize: const Size(0, 48),
        ),
        icon: const Icon(Icons.edit),
        label: const Text('Edit nama'),
      ),
      const SizedBox(height: 10),
      FilledButton.tonalIcon(
        onPressed: busy ? null : logout,
        style: FilledButton.styleFrom(
          backgroundColor: cherrySoft,
          foregroundColor: cherryPrimary,
          minimumSize: const Size(0, 48),
        ),
        icon: const Icon(Icons.logout),
        label: const Text('Keluar'),
      ),
    ],
  );
}