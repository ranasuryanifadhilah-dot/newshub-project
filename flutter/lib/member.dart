import 'package:material_ui/material_ui.dart';
import 'api.dart';
import 'ui.dart';
import 'reader.dart';
import 'read_tracker.dart';

class InteractiveDetail extends StatefulWidget {
  final int id;
  final Future<bool> Function() login;
  const InteractiveDetail(this.id, {super.key, required this.login});
  @override
  State<InteractiveDetail> createState() => _InteractiveDetailState();
}

class _InteractiveDetailState extends State<InteractiveDetail> {
  final comment = TextEditingController();
  final commentFocus = FocusNode();
  final _inputKey = GlobalKey();
  final Set<int> _likingComments = {};
  Json? article;
  Json? replyTo;
  List<Json> comments = [];
  bool loading = true, busy = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    ReadTracker.markAsRead(widget.id);
    load();
  }

  @override
  void dispose() {
    comment.dispose();
    commentFocus.dispose();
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
      final loadedComments = res[1] as List<Json>;
      final targetStillExists = replyTo == null ||
          loadedComments.any(
            (m) => number(m['id']) == number(replyTo!['root_id']),
          );
      setState(() {
        article = Map<String, dynamic>.from(res[0] as Map);
        comments = loadedComments;
        if (!targetStillExists) replyTo = null;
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
        backgroundColor: isDark(context) ? darkSoft : ink,
        content: Text(msg, style: const TextStyle(color: Colors.white)),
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
                  decoration: BoxDecoration(
                    color: softColor(sheet),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_open_rounded,
                    color: accentColor(sheet),
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Masuk untuk $actionText',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: titleColor(sheet),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Login atau daftar akun NewsHub agar bisa menyukai, menyimpan berita, dan ikut berdiskusi.',
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedColor(sheet), height: 1.4),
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
    _toast(
      nextSaved ? 'Berita disimpan ke koleksi' : 'Dihapus dari berita tersimpan',
    );

    try {
      await api.request(
        nextSaved ? 'PUT' : 'DELETE',
        'bookmarks',
        id: widget.id,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => article!['bookmarked'] = prevSaved);
      notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _toggleCommentLike(Json m) async {
    final commentId = number(m['id']);
    if (commentId < 1 || _likingComments.contains(commentId)) return;
    if (!await _ensureMember('menyukai komentar') || !mounted) return;

    final index = comments.indexWhere((c) => number(c['id']) == commentId);
    if (index == -1) return;

    final target = comments[index];
    final prevLiked =
        target['liked_by_me'] == true || str(target['liked_by_me']) == '1';
    final prevCount = number(target['like_count']);
    final nextLiked = !prevLiked;
    final nextCount =
        nextLiked ? prevCount + 1 : (prevCount - 1).clamp(0, 1 << 30);

    setState(() {
      _likingComments.add(commentId);
      target['liked_by_me'] = nextLiked;
      target['like_count'] = nextCount;
    });
    _toast(nextLiked ? 'Komentar disukai' : 'Like komentar dibatalkan');

    try {
      await api.request(
        nextLiked ? 'PUT' : 'DELETE',
        'comment_likes',
        id: commentId,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        final idx = comments.indexWhere((c) => number(c['id']) == commentId);
        if (idx != -1) {
          comments[idx]['liked_by_me'] = prevLiked;
          comments[idx]['like_count'] = prevCount;
        }
      });
      notice(context, e);
    } finally {
      if (mounted) setState(() => _likingComments.remove(commentId));
    }
  }

  Future<void> _startReply(Json target) async {
    if (busy) return;
    if (!await _ensureMember('membalas komentar') || !mounted) return;

    final targetId = number(target['id']);
    final parentId = number(target['parent_id']);
    final rootId = parentId > 0 ? parentId : targetId;
    final targetName = str(target['name']);

    setState(() {
      replyTo = {
        'id': targetId,
        'root_id': rootId,
        'name': targetName,
        'comment': str(target['comment']),
      };
      if (parentId > 0 && comment.text.trim().isEmpty && targetName.isNotEmpty) {
        final mention = '@$targetName ';
        comment.value = TextEditingValue(
          text: mention,
          selection: TextSelection.collapsed(offset: mention.length),
        );
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _inputKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          alignment: 0.2,
        );
      }
      commentFocus.requestFocus();
    });
  }

  void _cancelReply() {
    setState(() => replyTo = null);
  }

  Future<void> _sendComment() async {
    if (busy) return;
    if (!await _ensureMember('berkomentar') || !mounted) return;
    final text = comment.text.trim();
    if (text.isEmpty) {
      _toast('Komentar tidak boleh kosong');
      return;
    }
    final target = replyTo;
    final body = <String, dynamic>{
      'comment': text,
      if (target != null) 'parent_id': number(target['root_id']),
      if (target != null) 'reply_to_id': number(target['id']),
    };
    setState(() => busy = true);
    try {
      await api.request('POST', 'comments', id: widget.id, body: body);
      if (!mounted) return;
      comment.clear();
      setState(() => replyTo = null);
      FocusScope.of(context).unfocus();
      _toast(target != null ? 'Balasan terkirim' : 'Komentar terkirim');
      await load(silent: true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _editComment(Json m) async {
    if (busy) return;
    final commentId = number(m['id']);
    final original = str(m['comment']);
    final ctrl = TextEditingController(text: original);
    final updated = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Edit komentar'),
        content: TextField(
          controller: ctrl,
          maxLength: 1000,
          minLines: 2,
          maxLines: 5,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Tulis komentar Anda...'),
        ),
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
    if (updated == null || !mounted) return;
    final trimmed = updated.trim();
    if (trimmed.isEmpty) {
      _toast('Komentar tidak boleh kosong');
      return;
    }
    if (trimmed == original.trim()) return;
    setState(() => busy = true);
    try {
      await api.request(
        'PUT',
        'comments',
        id: commentId,
        body: {'comment': trimmed},
      );
      if (!mounted) return;
      _toast('Komentar diperbarui');
      await load(silent: true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _deleteComment(Json m, {int replyCount = 0}) async {
    if (busy) return;
    final message = replyCount > 0
        ? 'Komentar Anda beserta $replyCount balasan akan dihapus.'
        : 'Komentar Anda akan dihapus.';
    if (!await confirm(context, 'Hapus komentar?', message) || !mounted) {
      return;
    }
    final deletedId = number(m['id']);
    setState(() => busy = true);
    try {
      await api.request('DELETE', 'comments', id: deletedId);
      if (!mounted) return;
      if (replyTo != null &&
          (number(replyTo!['root_id']) == deletedId ||
              number(replyTo!['id']) == deletedId)) {
        setState(() => replyTo = null);
      }
      _toast('Komentar dihapus');
      await load(silent: true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _commentTile(
    Json m, {
    bool isReply = false,
    int replyCount = 0,
  }) {
    final commentId = number(m['id']);
    final canDelete =
        api.member && number(m['user_id']) == number(api.user?['id']);
    final liked = m['liked_by_me'] == true || str(m['liked_by_me']) == '1';
    final likeCount = number(m['like_count']);
    final isLiking = _likingComments.contains(commentId);

    final muted = mutedColor(context);
    final subtle = subtleColor(context);
    final accent = accentColor(context);
    final primaryAct = primaryActionColor(context);

    return Card(
      color: isReply ? paperColor(context) : cardColor(context),
      elevation: isReply ? 0 : 0.5,
      margin: EdgeInsets.only(top: isReply ? 6 : 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isReply
            ? BorderSide(color: borderColor(context))
            : BorderSide.none,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isReply ? 10 : 12,
          10,
          isReply ? 8 : 10,
          6,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: isReply ? 14 : 18,
              backgroundColor: softColor(context),
              foregroundColor: primaryAct,
              child: Icon(
                Icons.person_outline,
                size: isReply ? 16 : 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          str(m['name']),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: isReply ? 13.5 : 14.5,
                            color: titleColor(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formatTime(str(m['created_at'])),
                        style: TextStyle(fontSize: 11, color: subtle),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    str(m['comment']),
                    style: const TextStyle(height: 1.4),
                  ),
                  if (!api.admin || canDelete || likeCount > 0) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (!api.admin) ...[
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: liked ? accent : muted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: isLiking
                                ? null
                                : () => _toggleCommentLike(m),
                            icon: Icon(
                              liked
                                  ? Icons.thumb_up_alt_rounded
                                  : Icons.thumb_up_alt_outlined,
                              size: 15,
                            ),
                            label: Text(
                              likeCount > 0 ? '$likeCount' : 'Suka',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight:
                                    liked ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: muted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: busy ? null : () => _startReply(m),
                            icon: const Icon(Icons.reply_rounded, size: 15),
                            label: const Text(
                              'Balas',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ] else if (likeCount > 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.thumb_up_alt_outlined,
                                  size: 14,
                                  color: muted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$likeCount',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const Spacer(),
                        if (canDelete) ...[
                          IconButton(
                            tooltip: 'Edit komentar',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(6),
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: muted,
                            ),
                            onPressed: busy ? null : () => _editComment(m),
                          ),
                          IconButton(
                            tooltip: 'Hapus komentar',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(6),
                            icon: Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: muted,
                            ),
                            onPressed: busy
                                ? null
                                : () => _deleteComment(
                                    m,
                                    replyCount: isReply ? 0 : replyCount,
                                  ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
    final grouped = groupComments(comments);

    final cardBg = cardColor(context);
    final titleInk = titleColor(context);
    final accent = accentColor(context);
    final muted = mutedColor(context);
    final chipBorder = borderColor(context);
    final softBg = softColor(context);
    const red = Color(0xFFDC2626);
    const amber = Color(0xFFD97706);

    return Scaffold(
      appBar: AppBar(
        title: const Text('NewsHub.'),
        actions: [
          IconButton(
            tooltip: 'Bagikan berita',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => showShareSheet(context, a),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => load(silent: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ReadBadge(newsId: widget.id),
              ),
            ),
            ArticleBody(a),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  showCheckmark: false,
                  selected: isLiked,
                  backgroundColor: cardBg,
                  selectedColor: softBg,
                  side: BorderSide(color: isLiked ? accent : chipBorder),
                  avatar: Icon(
                    isLiked
                        ? Icons.thumb_up_alt_rounded
                        : Icons.thumb_up_alt_outlined,
                    size: 18,
                    color: isLiked ? accent : titleInk,
                  ),
                  label: Text(
                    '${a['likes']} Like',
                    style: TextStyle(
                      color: isLiked ? accent : titleInk,
                      fontWeight: isLiked ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  onSelected: (_) => _toggleReaction('like'),
                ),
                FilterChip(
                  showCheckmark: false,
                  selected: isDisliked,
                  backgroundColor: cardBg,
                  selectedColor: const Color(0x1ADC2626),
                  side: BorderSide(color: isDisliked ? red : chipBorder),
                  avatar: Icon(
                    isDisliked
                        ? Icons.thumb_down_alt_rounded
                        : Icons.thumb_down_alt_outlined,
                    size: 18,
                    color: isDisliked ? red : titleInk,
                  ),
                  label: Text(
                    '${a['dislikes']} Dislike',
                    style: TextStyle(
                      color: isDisliked ? red : titleInk,
                      fontWeight:
                          isDisliked ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  onSelected: (_) => _toggleReaction('dislike'),
                ),
                FilterChip(
                  showCheckmark: false,
                  selected: saved,
                  backgroundColor: cardBg,
                  selectedColor: const Color(0x1FD97706),
                  side: BorderSide(color: saved ? amber : chipBorder),
                  avatar: Icon(
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 18,
                    color: saved ? amber : titleInk,
                  ),
                  label: Text(
                    saved ? 'Tersimpan' : 'Simpan',
                    style: TextStyle(
                      color: saved ? amber : titleInk,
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
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: titleInk,
              ),
            ),
            const SizedBox(height: 12),
            if (api.member)
              Container(
                key: _inputKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (replyTo != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: softBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: chipBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.reply_rounded,
                              size: 17,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Membalas ${str(replyTo!['name'])}',
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (str(replyTo!['comment']).isNotEmpty)
                                    Text(
                                      str(replyTo!['comment']),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Batal balas',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: busy ? null : _cancelReply,
                            ),
                          ],
                        ),
                      ),
                    TextField(
                      controller: comment,
                      focusNode: commentFocus,
                      maxLength: 1000,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: replyTo != null
                            ? 'Tulis balasan untuk ${str(replyTo!['name'])}...'
                            : 'Tulis komentar Anda...',
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: busy ? null : _sendComment,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: Text(replyTo != null ? 'Kirim balasan' : 'Kirim'),
                      ),
                    ),
                  ],
                ),
              )
            else if (!api.admin)
              OutlinedButton.icon(
                onPressed: () => _ensureMember('berkomentar'),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Masuk untuk berkomentar'),
              ),
            if (comments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Belum ada komentar. Jadilah yang pertama berkomentar!',
                  style: TextStyle(color: muted),
                ),
              ),
            ...grouped.roots.map((m) {
              final thread = grouped.replies[number(m['id'])] ?? const <Json>[];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _commentTile(m, replyCount: thread.length),
                  if (thread.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(left: 20, top: 2),
                      padding: const EdgeInsets.only(left: 10),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: chipBorder, width: 2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: thread
                            .map((r) => _commentTile(r, isReply: true))
                            .toList(),
                      ),
                    ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

class NotificationsPage extends StatefulWidget {
  final Future<void> Function(BuildContext context, int articleId) openArticle;
  const NotificationsPage({super.key, required this.openArticle});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late Future<({List<Json> items, int unreadCount})> future;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = api.notifications();
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await api.markNotificationRead();
      if (!mounted) return;
      notice(context, 'Semua notifikasi ditandai sudah dibaca');
      setState(reload);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openNotification(Json n) async {
    final id = number(n['id']);
    final articleId = number(n['article_id']);
    final isRead = n['is_read'] == true || str(n['is_read']) == '1';
    if (!isRead && id > 0) {
      try {
        await api.markNotificationRead(id);
      } catch (_) {}
    }
    if (!mounted) return;
    if (articleId > 0) {
      await widget.openArticle(context, articleId);
      if (mounted) setState(reload);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<({List<Json> items, int unreadCount})>(
    future: future,
    builder: (c, s) {
      final data = s.data;
      final items = data?.items ?? const <Json>[];
      final unread = data?.unreadCount ?? 0;

      return Scaffold(
        appBar: AppBar(
          title: const Text('Notifikasi'),
          actions: [
            if (unread > 0)
              TextButton(
                onPressed: busy ? null : markAllRead,
                child: const Text('Tandai dibaca'),
              ),
          ],
        ),
        body: s.connectionState != ConnectionState.done
            ? const Center(child: CircularProgressIndicator())
            : s.hasError
            ? LoadError(s.error!, () => setState(reload))
            : items.isEmpty
            ? RefreshIndicator(
                onRefresh: refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 110),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: softColor(context),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.notifications_none_rounded,
                                size: 38,
                                color: accentColor(context),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Belum ada notifikasi',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: titleColor(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Balasan dan like pada komentar Anda akan muncul di sini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: mutedColor(context)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                  itemCount: items.length,
                  itemBuilder: (c, i) {
                    final n = items[i];
                    final isRead =
                        n['is_read'] == true || str(n['is_read']) == '1';
                    final isReply = str(n['type']) == 'reply';
                    final accent = accentColor(context);

                    return Card(
                      color: isRead
                          ? cardColor(context)
                          : softColor(context).withValues(alpha: 0.72),
                      elevation: isRead ? 0.5 : 0,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: isRead
                            ? BorderSide.none
                            : BorderSide(color: borderColor(context)),
                      ),
                      child: ListTile(
                        onTap: () => openNotification(n),
                        leading: CircleAvatar(
                          backgroundColor: isRead
                              ? softColor(context)
                              : accent.withValues(alpha: 0.2),
                          foregroundColor: accent,
                          child: Icon(
                            isReply
                                ? Icons.reply_rounded
                                : Icons.thumb_up_alt_rounded,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          str(n['message']),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: isRead
                                ? FontWeight.w500
                                : FontWeight.w700,
                            color: titleColor(context),
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${str(n['article_title'])} • ${formatTime(str(n['created_at']))}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: mutedColor(context),
                            ),
                          ),
                        ),
                        trailing: !isRead
                            ? Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: accent,
                                  shape: BoxShape.circle,
                                ),
                              )
                            : null,
                      ),
                    );
                  },
                ),
              ),
      );
    },
  );
}