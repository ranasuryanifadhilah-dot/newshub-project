import 'package:material_ui/material_ui.dart';
import 'api.dart';
import 'ui.dart';
import 'reader.dart';

class InteractiveDetail extends StatefulWidget {
  final int id;
  final Future<bool> Function() login;
  const InteractiveDetail(this.id, {super.key, required this.login});
  @override
  State<InteractiveDetail> createState() => _InteractiveDetailState();
}

class _InteractiveDetailState extends State<InteractiveDetail> {
  final comment = TextEditingController();
  Json? article;
  List<Json> comments = [];
  bool loading = true, busy = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      final res = await Future.wait([
        api.detail(widget.id),
        api.list('comments', id: widget.id),
      ]);
      if (!mounted) return;
      setState(() {
        article = Map<String, dynamic>.from(res[0] as Map);
        comments = res[1] as List<Json>;
        loading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (silent) {
        notice(context, e);
      } else {
        setState(() {
          error = e;
          loading = false;
        });
      }
    }
  }

  void _toast(String msg) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<bool> _ensureMember(String actionText) async {
    if (api.member) return true;
    if (api.admin) {
      notice(context, 'Interaksi hanya tersedia untuk member.');
      return false;
    }
    final goLogin = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    color: Color(0x1A2563EB),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.lock_open_rounded, color: blue, size: 30),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Masuk untuk $actionText',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ink),
              ),
              const SizedBox(height: 6),
              const Text(
                'Login atau daftar akun NewsHub agar bisa menyukai, menyimpan berita, dan ikut berdiskusi.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, height: 1.4),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => Navigator.pop(sheet, true),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Masuk / Daftar'),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.pop(sheet, false),
                child: const Text('Nanti saja'),
              ),
            ],
          ),
        ),
      ),
    );
    if (goLogin == true && mounted) {
      final ok = await widget.login();
      if (ok && mounted) await load();
    }
    return false;
  }

  Future<void> _toggleReaction(String type) async {
    if (busy || article == null) return;
    final label = type == 'like' ? 'menyukai berita' : 'memberi reaksi';
    if (!await _ensureMember(label) || !mounted) return;

    final prev = str(article!['my_reaction']);
    final prevLikes = number(article!['likes']);
    final prevDislikes = number(article!['dislikes']);
    final next = prev == type ? 'none' : type;

    int likes = prevLikes, dislikes = prevDislikes;
    if (prev == 'like') likes = (likes - 1).clamp(0, 1 << 30);
    if (prev == 'dislike') dislikes = (dislikes - 1).clamp(0, 1 << 30);
    if (next == 'like') likes++;
    if (next == 'dislike') dislikes++;

    setState(() {
      busy = true;
      article!['my_reaction'] = next;
      article!['likes'] = likes;
      article!['dislikes'] = dislikes;
    });

    _toast(
      next == 'like'
          ? 'Berita disukai'
          : next == 'dislike'
          ? 'Berita ditandai tidak disukai'
          : (type == 'like' ? 'Like dibatalkan' : 'Dislike dibatalkan'),
    );

    try {
      await api.request(
        'PUT',
        'reactions',
        id: widget.id,
        body: {'reaction_type': next},
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        article!['my_reaction'] = prev;
        article!['likes'] = prevLikes;
        article!['dislikes'] = prevDislikes;
      });
      notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _toggleBookmark() async {
    if (busy || article == null) return;
    if (!await _ensureMember('menyimpan berita') || !mounted) return;

    final prevSaved = article!['bookmarked'] == true;
    final nextSaved = !prevSaved;

    setState(() {
      busy = true;
      article!['bookmarked'] = nextSaved;
    });
    _toast(nextSaved ? 'Berita disimpan ke koleksi' : 'Dihapus dari berita tersimpan');

    try {
      await api.request(nextSaved ? 'PUT' : 'DELETE', 'bookmarks', id: widget.id);
    } catch (e) {
      if (!mounted) return;
      setState(() => article!['bookmarked'] = prevSaved);
      notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _sendComment() async {
    if (busy) return;
    if (!await _ensureMember('berkomentar') || !mounted) return;
    final text = comment.text.trim();
    if (text.isEmpty) {
      _toast('Komentar tidak boleh kosong');
      return;
    }
    setState(() => busy = true);
    try {
      await api.request('POST', 'comments', id: widget.id, body: {'comment': text});
      if (!mounted) return;
      comment.clear();
      FocusScope.of(context).unfocus();
      _toast('Komentar terkirim');
      await load(silent: true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _deleteComment(Json m) async {
    if (busy) return;
    if (!await confirm(context, 'Hapus komentar?', 'Komentar Anda akan dihapus.') || !mounted) {
      return;
    }
    setState(() => busy = true);
    try {
      await api.request('DELETE', 'comments', id: number(m['id']));
      if (!mounted) return;
      _toast('Komentar dihapus');
      await load(silent: true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('NewsHub.')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null || article == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('NewsHub.')),
        body: LoadError(error ?? 'Gagal memuat berita', load),
      );
    }

    final a = article!;
    final reaction = str(a['my_reaction']);
    final isLiked = reaction == 'like';
    final isDisliked = reaction == 'dislike';
    final saved = a['bookmarked'] == true;

    const red = Color(0xFFDC2626);
    const amber = Color(0xFFD97706);

    return Scaffold(
      appBar: AppBar(title: const Text('NewsHub.')),
      body: RefreshIndicator(
        onRefresh: () => load(silent: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            ArticleBody(a),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  showCheckmark: false,
                  selected: isLiked,
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0x1F2563EB),
                  side: BorderSide(color: isLiked ? blue : Colors.black12),
                  avatar: Icon(
                    isLiked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                    size: 18,
                    color: isLiked ? blue : ink,
                  ),
                  label: Text(
                    '${a['likes']} Like',
                    style: TextStyle(
                      color: isLiked ? blue : ink,
                      fontWeight: isLiked ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  onSelected: (_) => _toggleReaction('like'),
                ),
                FilterChip(
                  showCheckmark: false,
                  selected: isDisliked,
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0x1ADC2626),
                  side: BorderSide(color: isDisliked ? red : Colors.black12),
                  avatar: Icon(
                    isDisliked ? Icons.thumb_down_alt_rounded : Icons.thumb_down_alt_outlined,
                    size: 18,
                    color: isDisliked ? red : ink,
                  ),
                  label: Text(
                    '${a['dislikes']} Dislike',
                    style: TextStyle(
                      color: isDisliked ? red : ink,
                      fontWeight: isDisliked ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  onSelected: (_) => _toggleReaction('dislike'),
                ),
                FilterChip(
                  showCheckmark: false,
                  selected: saved,
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0x1FD97706),
                  side: BorderSide(color: saved ? amber : Colors.black12),
                  avatar: Icon(
                    saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    size: 18,
                    color: saved ? amber : ink,
                  ),
                  label: Text(
                    saved ? 'Tersimpan' : 'Simpan',
                    style: TextStyle(
                      color: saved ? amber : ink,
                      fontWeight: saved ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  onSelected: (_) => _toggleBookmark(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(),
            Text(
              'Diskusi (${comments.length})',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: ink),
            ),
            const SizedBox(height: 12),
            if (api.member) ...[
              TextField(
                controller: comment,
                maxLength: 1000,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Tulis komentar Anda...'),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: busy ? null : _sendComment,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text('Kirim'),
                ),
              ),
            ] else if (!api.admin)
              OutlinedButton.icon(
                onPressed: () => _ensureMember('berkomentar'),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Masuk untuk berkomentar'),
              ),
            if (comments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text('Belum ada komentar. Jadilah yang pertama berkomentar!', style: TextStyle(color: Colors.black54)),
              ),
            ...comments.map(
              (m) => Card(
                color: Colors.white,
                elevation: 0.5,
                margin: const EdgeInsets.only(top: 10),
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(str(m['name']), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      Text(
                        formatTime(str(m['created_at'])),
                        style: const TextStyle(fontSize: 11, color: Colors.black45),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(str(m['comment'])),
                  ),
                  trailing: api.member && number(m['user_id']) == number(api.user?['id'])
                      ? IconButton(
                          tooltip: 'Hapus komentar',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: busy ? null : () => _deleteComment(m),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}