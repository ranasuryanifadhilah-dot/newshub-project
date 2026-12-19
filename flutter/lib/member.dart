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
        backgroundColor: ink,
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
                    color: cherrySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_open_rounded,
                    color: blue,
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Masuk untuk $actionText',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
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

    return Card(
      color: isReply ? paper : Colors.white,
      elevation: isReply ? 0 : 0.5,
      margin: EdgeInsets.only(top: isReply ? 6 : 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isReply
            ? const BorderSide(color: Color(0x26702B40))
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
              backgroundColor: cherrySoft,
              foregroundColor: cherryPrimary,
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
                            color: ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formatTime(str(m['created_at'])),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black45,
                        ),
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
                              foregroundColor: liked ? blue : Colors.black54,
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
                              foregroundColor: Colors.black54,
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
                                const Icon(
                                  Icons.thumb_up_alt_outlined,
                                  size: 14,
                                  color: Colors.black54,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$likeCount',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const Spacer(),
                        if (canDelete)
                          IconButton(
                            tooltip: 'Hapus komentar',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.delete_outline, size: 19),
                            onPressed: busy
                                ? null
                                : () => _deleteComment(
                                    m,
                                    replyCount: isReply ? 0 : replyCount,
                                  ),
                          ),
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
            ArticleBody(a),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  showCheckmark: false,
                  selected: isLiked,
                  backgroundColor: Colors.white,
                  selectedColor: cherrySoft,
                  side: BorderSide(color: isLiked ? blue : Colors.black12),
                  avatar: Icon(
                    isLiked
                        ? Icons.thumb_up_alt_rounded
                        : Icons.thumb_up_alt_outlined,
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
                    isDisliked
                        ? Icons.thumb_down_alt_rounded
                        : Icons.thumb_down_alt_outlined,
                    size: 18,
                    color: isDisliked ? red : ink,
                  ),
                  label: Text(
                    '${a['dislikes']} Dislike',
                    style: TextStyle(
                      color: isDisliked ? red : ink,
                      fontWeight:
                          isDisliked ? FontWeight.w700 : FontWeight.w500,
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
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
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
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: ink,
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
                          color: cherrySoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0x4DA64C61)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.reply_rounded,
                              size: 17,
                              color: blue,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Membalas ${str(replyTo!['name'])}',
                                    style: const TextStyle(
                                      color: blue,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (str(replyTo!['comment']).isNotEmpty)
                                    Text(
                                      str(replyTo!['comment']),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.black54,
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
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Belum ada komentar. Jadilah yang pertama berkomentar!',
                  style: TextStyle(color: Colors.black54),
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
                      decoration: const BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: Color(0x4DA64C61),
                            width: 2,
                          ),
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