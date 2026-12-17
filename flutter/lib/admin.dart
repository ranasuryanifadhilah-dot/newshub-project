import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'api.dart';
import 'ui.dart';
import 'reader.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  late Future<Json> future;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = api.request('GET', 'stats');
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
    future: future,
    builder: (c, s) {
      if (s.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (s.hasError) return LoadError(s.error!, () => setState(reload));
      final data = s.data!['data'] as Map;
      const keys = ['articles', 'categories', 'members', 'comments', 'reactions'];
      const labels = ['Berita', 'Kategori', 'Member', 'Komentar', 'Reaksi'];
      const icons = [
        Icons.newspaper,
        Icons.category,
        Icons.people,
        Icons.chat_bubble_outline,
        Icons.thumb_up_alt_outlined,
      ];
      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'REDAKSI / CONTROL CENTER',
                    style: TextStyle(color: Colors.white70, letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Halo, ${api.user?['name']}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Kelola konten dan komunitas NewsHub.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ringkasan portal',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: () => setState(reload),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.2,
              children: List.generate(
                keys.length,
                (i) => Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icons[i], color: blue),
                        Text(
                          '${data[keys[i]]}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(labels[i]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class ManagePage extends StatefulWidget {
  final String type;
  const ManagePage(this.type, {super.key});
  @override
  State<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<ManagePage> {
  late Future<List<Json>> future;
  final searchCtrl = TextEditingController();
  String search = '';
  bool busy = false;

  bool get news => widget.type == 'articles';
  bool get cats => widget.type == 'categories';
  bool get moderation => widget.type == 'moderation';
  bool get members => widget.type == 'members';
  bool get searchable => news || moderation || members;
  String get label =>
      news ? 'Berita' : cats ? 'Kategori' : moderation ? 'Komentar' : 'Member';

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }

  void reload() {
    future = api.list(widget.type);
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  bool _matches(Json row, String query) {
    if (query.isEmpty) return true;
    final target = news
        ? '${row['title']} ${row['category']} ${row['author']} ${row['content']}'
        : moderation
        ? '${row['name']} ${row['title']} ${row['comment']}'
        : '${row['name']} ${row['email']}';
    return target.toLowerCase().contains(query);
  }

  Future<void> edit([Json? row]) async {
    if (news) {
      final changed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => ArticleEditor(row: row)),
      );
      if (changed == true && mounted) setState(reload);
      return;
    }
    if (!cats) return;
    final value = await showDialog<String>(
      context: context,
      builder: (_) => NameDialog(
        initial: str(row?['name']),
        title: row == null ? 'Kategori baru' : 'Edit kategori',
      ),
    );
    if (value == null || !mounted) return;
    setState(() => busy = true);
    try {
      await api.request(
        row == null ? 'POST' : 'PUT',
        'categories',
        id: row == null ? null : number(row['id']),
        body: {'name': value},
      );
      if (mounted) {
        notice(context, 'Kategori disimpan');
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(Json row) async {
    final detail = news
        ? 'Berita "${str(row['title'])}" beserta komentar dan reaksinya akan dihapus permanen. Lanjutkan?'
        : cats
        ? 'Kategori "${str(row['name'])}" akan dihapus permanen. Lanjutkan?'
        : moderation
        ? 'Komentar dari ${str(row['name'])} pada berita "${str(row['title'])}" akan dihapus permanen. Lanjutkan?'
        : 'Akun member "${str(row['name'])}" (${str(row['email'])}) akan dihapus permanen. Lanjutkan?';

    final ok = await confirm(context, 'Hapus $label?', detail);
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      await api.request(
        'DELETE',
        moderation ? 'comments' : widget.type,
        id: number(row['id']),
      );
      if (mounted) {
        notice(context, '$label berhasil dihapus');
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = search.trim().toLowerCase();
    final hint = news
        ? 'Cari judul atau kategori berita...'
        : moderation
        ? 'Cari pengirim, judul, atau isi komentar...'
        : 'Cari nama atau email member...';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kelola $label',
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                  ),
                  if (news || cats)
                    FilledButton.icon(
                      onPressed: busy ? null : () => edit(),
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah'),
                    ),
                ],
              ),
              if (searchable) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: searchCtrl,
                  onChanged: (v) => setState(() => search = v),
                  decoration: InputDecoration(
                    hintText: hint,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: search.isNotEmpty
                        ? IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              searchCtrl.clear();
                              setState(() => search = '');
                            },
                          )
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Json>>(
            future: future,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) {
                return LoadError(s.error!, () => setState(reload));
              }

              final all = s.data!;
              final rows = searchable
                  ? all.where((r) => _matches(r, query)).toList()
                  : all;

              if (all.isEmpty) {
                return RefreshIndicator(
                  onRefresh: refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 80),
                      Center(child: Text('Belum ada data ${label.toLowerCase()}.')),
                    ],
                  ),
                );
              }

              if (rows.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          size: 42,
                          color: Colors.black45,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '$label tidak ditemukan untuk "${search.trim()}"',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            searchCtrl.clear();
                            setState(() => search = '');
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Reset pencarian'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  itemCount: rows.length,
                  itemBuilder: (c, i) {
                    final row = rows[i];
                    final subtitleText = news
                        ? '${str(row['category'])} • ${formatTime(str(row['created_at']))}'
                        : moderation
                        ? '${str(row['title'])}\n${str(row['comment'])}'
                        : members
                        ? str(row['email'])
                        : '';

                    return Card(
                      color: Colors.white,
                      elevation: 0.5,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: news
                            ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BasicDetail(number(row['id'])),
                                ),
                              )
                            : null,
                        leading: Icon(
                          news
                              ? Icons.article_outlined
                              : cats
                              ? Icons.category_outlined
                              : moderation
                              ? Icons.chat_outlined
                              : Icons.person_outline,
                          color: blue,
                        ),
                        title: Text(
                          str(news ? row['title'] : row['name']),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: subtitleText.isEmpty
                            ? null
                            : Text(
                                subtitleText,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: PopupMenuButton<String>(
                          enabled: !busy,
                          onSelected: (v) {
                            if (v == 'edit') {
                              edit(row);
                            } else {
                              remove(row);
                            }
                          },
                          itemBuilder: (_) => [
                            if (news || cats)
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Hapus'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class NameDialog extends StatefulWidget {
  final String initial, title;
  const NameDialog({super.key, required this.initial, required this.title});
  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  late final ctrl = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: ctrl,
      maxLength: 60,
      decoration: const InputDecoration(labelText: 'Nama'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, ctrl.text),
        child: const Text('Simpan'),
      ),
    ],
  );
}

class ArticleEditor extends StatefulWidget {
  final Json? row;
  const ArticleEditor({super.key, this.row});
  @override
  State<ArticleEditor> createState() => _ArticleEditorState();
}

class _ArticleEditorState extends State<ArticleEditor> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: str(widget.row?['title']));
  late final content = TextEditingController(text: str(widget.row?['content']));
  late final image = TextEditingController(text: str(widget.row?['image_url']));
  late Future<List<Json>> cats;
  int? category;
  bool busy = false;
  bool uploading = false;

  @override
  void initState() {
    super.initState();
    category = widget.row == null ? null : number(widget.row!['category_id']);
    cats = api.list('categories');
  }

  @override
  void dispose() {
    title.dispose();
    content.dispose();
    image.dispose();
    super.dispose();
  }

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() => uploading = true);
    try {
      final bytes = await picked.readAsBytes();
      final path = await api.uploadImage(bytes, picked.name);
      if (!mounted) return;
      setState(() => image.text = path);
      notice(context, 'Gambar berhasil diunggah');
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  Future<void> preview(List<Json> rows) async {
    String categoryName = 'Tanpa kategori';
    for (final r in rows) {
      if (number(r['id']) == category) {
        categoryName = str(r['name']);
        break;
      }
    }

    final draft = <String, dynamic>{
      'category': categoryName,
      'title': title.text.trim().isEmpty
          ? '(Judul berita belum diisi)'
          : title.text.trim(),
      'author': str(api.user?['name']).isEmpty
          ? 'Redaksi'
          : str(api.user?['name']),
      'created_at': DateTime.now().toIso8601String(),
      'image_url': image.text.trim(),
      'content': content.text.trim().isEmpty
          ? '(Isi berita belum ditulis.)'
          : content.text.trim(),
    };

    final publishNow = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _ArticlePreviewPage(article: draft)),
    );
    if (publishNow == true && mounted) {
      await save();
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await api.request(
        widget.row == null ? 'POST' : 'PUT',
        'articles',
        id: widget.row == null ? null : number(widget.row!['id']),
        body: {
          'title': title.text,
          'content': content.text,
          'image_url': image.text,
          'category_id': category,
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Json>>(
    future: cats,
    builder: (c, s) {
      final rows = s.data ?? const <Json>[];
      final selected = rows.any((r) => number(r['id']) == category)
          ? category
          : null;

      return Scaffold(
        appBar: AppBar(
          title: Text(widget.row == null ? 'Tulis berita' : 'Edit berita'),
          actions: [
            if (s.connectionState == ConnectionState.done && !s.hasError)
              IconButton(
                tooltip: 'Preview berita',
                onPressed: (busy || uploading) ? null : () => preview(rows),
                icon: const Icon(Icons.visibility_outlined),
              ),
          ],
        ),
        body: s.connectionState != ConnectionState.done
            ? const Center(child: CircularProgressIndicator())
            : s.hasError
            ? LoadError(s.error!, () => setState(() => cats = api.list('categories')))
            : Form(
                key: form,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text(
                      'Ruang redaksi',
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: title,
                      maxLength: 180,
                      decoration: const InputDecoration(labelText: 'Judul berita'),
                      validator: (v) =>
                          (v ?? '').trim().length < 5 ? 'Minimal 5 karakter' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: selected,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: rows
                          .map(
                            (r) => DropdownMenuItem(
                              value: number(r['id']),
                              child: Text(str(r['name'])),
                            ),
                          )
                          .toList(),
                      onChanged: (busy || uploading)
                          ? null
                          : (v) => setState(() => category = v),
                      validator: (v) => v == null ? 'Pilih kategori' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: image,
                      decoration: const InputDecoration(
                        labelText: 'URL gambar HTTPS / hasil upload (opsional)',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: (busy || uploading) ? null : pickImage,
                      icon: uploading
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload_file),
                      label: Text(
                        uploading
                            ? 'Mengunggah gambar...'
                            : 'Pilih gambar dari direktori',
                      ),
                    ),
                    const SizedBox(height: 10),
                    NewsImage(image.text, height: 140),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: content,
                      minLines: 8,
                      maxLines: 15,
                      maxLength: 20000,
                      decoration: const InputDecoration(
                        labelText: 'Isi berita',
                        alignLabelWithHint: true,
                      ),
                      validator: (v) =>
                          (v ?? '').trim().length < 20 ? 'Minimal 20 karakter' : null,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: (busy || uploading)
                                ? null
                                : () => preview(rows),
                            icon: const Icon(Icons.visibility_outlined),
                            label: const Text('Preview'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: (busy || uploading) ? null : save,
                            icon: const Icon(Icons.publish),
                            label: Text(busy ? 'Menyimpan...' : 'Terbitkan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      );
    },
  );
}

class _ArticlePreviewPage extends StatelessWidget {
  final Json article;
  const _ArticlePreviewPage({required this.article});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pratinjau berita')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            color: const Color(0x1A2563EB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x332563EB)),
          ),
          child: const Row(
            children: [
              Icon(Icons.visibility_outlined, color: blue, size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Mode Pratinjau — Berita ini belum diterbitkan.',
                  style: TextStyle(
                    color: ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        ArticleBody(article),
      ],
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Kembali edit'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.publish),
                label: const Text('Terbitkan'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}