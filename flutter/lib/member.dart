import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'api.dart';
import 'prefs.dart';
import 'read_tracker.dart';
import 'reader.dart';
import 'ui.dart';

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
  final _scrollCtrl = ScrollController();
  final _inputKey = GlobalKey();
  final _bodyKey = GlobalKey();
  final ValueNotifier<double> _readProgress = ValueNotifier(0);
  final Set<int> _likingComments = {};
  final Set<int> _revealedReported = {};
  Json? article;
  Json? replyTo;
  List<Json> comments = [];
  bool loading = true, busy = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    if (api.member) ReadTracker.markAsRead(widget.id);
    _scrollCtrl.addListener(_updateProgress);
    load(trackView: true);
  }

  @override
  void dispose() {
    comment.dispose();
    commentFocus.dispose();
    _scrollCtrl.dispose();
    _readProgress.dispose();
    super.dispose();
  }

  void _updateProgress() {
    if (!_scrollCtrl.hasClients) return;
    final box = _bodyKey.currentContext?.findRenderObject();
    double target = _scrollCtrl.position.maxScrollExtent;
    if (box is RenderBox) {
      target = box.size.height + 20 - _scrollCtrl.position.viewportDimension;
    }
    final next = target <= 0
        ? 1.0
        : (_scrollCtrl.offset / target).clamp(0.0, 1.0);
    if ((next - _readProgress.value).abs() > 0.005) _readProgress.value = next;
  }

  Future<void> _showFontSizeSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: ValueListenableBuilder<double>(
            valueListenable: readingFontSizeNotifier,
            builder: (ctx, size, _) {
              final label = size % 1 == 0
                  ? '${size.toInt()} pt'
                  : '${size.toStringAsFixed(1)} pt';
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Ukuran teks artikel', style: headingStyle(ctx, size: 18)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: size <= minReadingFontSize
                            ? null
                            : () => AppPrefs.setReadingFontSize(
                                size - readingFontStep,
                              ),
                        child: const Text('A-'),
                      ),
                      const SizedBox(width: 18),
                      Text(label, style: headingStyle(ctx, size: 16)),
                      const SizedBox(width: 18),
                      OutlinedButton(
                        onPressed: size >= maxReadingFontSize
                            ? null
                            : () => AppPrefs.setReadingFontSize(
                                size + readingFontStep,
                              ),
                        child: const Text('A+'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: size == defaultReadingFontSize
                        ? null
                        : () => AppPrefs.setReadingFontSize(
                            defaultReadingFontSize,
                          ),
                    child: const Text('Reset default'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _reportComment(Json m) async {
    if (busy) return;
    if (!await _ensureMember('melaporkan komentar') || !mounted) return;
    final alreadyReported =
        m['reported_by_me'] == true || str(m['reported_by_me']) == '1';
    if (alreadyReported) {
      notice(context, 'Kamu sudah melaporkan komentar ini');
      return;
    }
    final res = await showDialog<({String reason, String note})>(
      context: context,
      builder: (_) => const _ReportCommentDialog(),
    );
    if (res == null || !mounted) return;
    final commentId = number(m['id']);
    setState(() => busy = true);
    try {
      final resp = await api.reportComment(commentId, res.reason, res.note);
      if (!mounted) return;
      final autoHidden = resp['auto_hidden'] == true;
      setState(() {
        final idx = comments.indexWhere((c) => number(c['id']) == commentId);
        if (idx != -1) {
          comments[idx]['reported_by_me'] = true;
          if (autoHidden) {
            comments[idx]['is_hidden'] = true;
            comments[idx]['status'] = 'hidden';
            comments[idx]['hidden_reason'] = 'auto';
          }
        }
        _revealedReported.remove(commentId);
      });
      notice(
        context,
        autoHidden
            ? 'Laporan terkirim. Komentar disembunyikan untuk ditinjau redaksi.'
            : 'Laporan terkirim. Komentar disembunyikan dari tampilanmu.',
      );
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load({bool silent = false, bool trackView = false}) async {
    if (!silent) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      final res = await Future.wait([
        api.detail(widget.id, trackView: trackView),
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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _updateProgress();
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
                    border: Border.all(color: borderColor(sheet)),
                  ),
                  child: Icon(
                    Icons.lock_open_rounded,
                    color: titleColor(sheet),
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Masuk untuk $actionText',
                textAlign: TextAlign.center,
                style: headingStyle(sheet, size: 19),
              ),
              const SizedBox(height: 6),
              Text(
                'Login atau daftar akun NewsHub agar bisa menyukai, menyimpan berita, dan ikut berdiskusi.',
                textAlign: TextAlign.center,
                style: bodyStyle(sheet, color: mutedColor(sheet), height: 1.45),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () => Navigator.pop(sheet, true),
                icon: const Icon(Icons.login_rounded, size: 18),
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
    notice(
      context,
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
    notice(
      context,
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
    notice(context, nextLiked ? 'Komentar disukai' : 'Like komentar dibatalkan');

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
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
          alignment: 0.2,
        );
      }
      commentFocus.requestFocus();
    });
  }

  void _cancelReply() => setState(() => replyTo = null);

  Future<void> _sendComment() async {
    if (busy) return;
    if (!await _ensureMember('berkomentar') || !mounted) return;
    final text = comment.text.trim();
    if (text.isEmpty) {
      notice(context, 'Komentar tidak boleh kosong');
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
      notice(context, target != null ? 'Balasan terkirim' : 'Komentar terkirim');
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
      notice(context, 'Komentar tidak boleh kosong');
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
      notice(context, 'Komentar diperbarui');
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
    if (!await confirm(context, 'Hapus komentar?', message) || !mounted) return;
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
      notice(context, 'Komentar dihapus');
      await load(silent: true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _actionCell({
    required IconData icon,
    required String label,
    required bool active,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    final color = active ? activeColor : mutedColor(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: bodyStyle(
                  context,
                  size: 11.5,
                  weight: active ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _commentTile(
    Json m, {
    bool isReply = false,
    int replyCount = 0,
  }) {
    final commentId = number(m['id']);
    final isHidden = m['is_hidden'] == true || str(m['status']) == 'hidden';
    final hiddenReason = str(m['hidden_reason']);
    final reportedByMe =
        m['reported_by_me'] == true || str(m['reported_by_me']) == '1';
    final canDelete =
        api.member && number(m['user_id']) == number(api.user?['id']);
    final canReport =
        api.member &&
        !isHidden &&
        number(m['user_id']) != number(api.user?['id']);
    final liked = m['liked_by_me'] == true || str(m['liked_by_me']) == '1';
    final likeCount = number(m['like_count']);
    final isLiking = _likingComments.contains(commentId);

    final muted = mutedColor(context);
    final subtle = subtleColor(context);
    final accent = accentColor(context);

    if (isHidden && !api.admin) {
      final msg = hiddenReason == 'admin'
          ? 'Komentar disembunyikan oleh redaksi.'
          : 'Komentar sedang ditinjau redaksi.';
      return Container(
        margin: EdgeInsets.only(top: isReply ? 8 : 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: softColor(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor(context)),
        ),
        child: Row(
          children: [
            Icon(Icons.visibility_off_outlined, size: 15, color: muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: bodyStyle(context, size: 12.5, color: muted)
                    .copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          ],
        ),
      );
    }

    if (reportedByMe && !_revealedReported.contains(commentId) && !api.admin) {
      return Container(
        margin: EdgeInsets.only(top: isReply ? 8 : 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: softColor(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor(context)),
        ),
        child: Row(
          children: [
            Icon(Icons.flag_rounded, size: 14, color: muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Komentar disembunyikan karena kamu melaporkannya.',
                style: bodyStyle(context, size: 12, color: muted)
                    .copyWith(fontStyle: FontStyle.italic),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => setState(() => _revealedReported.add(commentId)),
              child: const Text('Tampilkan', style: TextStyle(fontSize: 11.5)),
            ),
          ],
        ),
      );
    }

    final authorName = str(m['name']);
    final initial = authorName.isNotEmpty ? authorName[0].toUpperCase() : '?';

    return Padding(
      padding: EdgeInsets.only(top: isReply ? 10 : 14, bottom: isReply ? 4 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: isReply ? 13 : 16,
            backgroundColor: softColor(context),
            foregroundColor: titleColor(context),
            child: Text(
              initial,
              style: bodyStyle(
                context,
                size: isReply ? 11 : 12.5,
                weight: FontWeight.w700,
              ),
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
                        authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: bodyStyle(
                          context,
                          size: isReply ? 13 : 13.5,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formatTime(str(m['created_at'])),
                      style: bodyStyle(context, size: 11, color: subtle),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (isHidden && api.admin)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      hiddenReason == 'auto'
                          ? 'Disembunyikan otomatis (tinjauan redaksi)'
                          : 'Disembunyikan oleh redaksi',
                      style: bodyStyle(
                        context,
                        size: 11,
                        weight: FontWeight.w700,
                        color: const Color(0xFFD97706),
                      ),
                    ),
                  ),
                Text(
                  str(m['comment']),
                  style: bodyStyle(context, size: 13.5, height: 1.5),
                ),
                if (!api.admin || canDelete || likeCount > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (!api.admin) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: isLiking ? null : () => _toggleCommentLike(m),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 3,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  liked
                                      ? Icons.thumb_up_alt_rounded
                                      : Icons.thumb_up_alt_outlined,
                                  size: 14,
                                  color: liked ? accent : muted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  likeCount > 0 ? '$likeCount' : 'Suka',
                                  style: bodyStyle(
                                    context,
                                    size: 12,
                                    weight: liked
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: liked ? accent : muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: busy ? null : () => _startReply(m),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 3,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.reply_rounded, size: 14, color: muted),
                                const SizedBox(width: 4),
                                Text(
                                  'Balas',
                                  style: bodyStyle(
                                    context,
                                    size: 12,
                                    weight: FontWeight.w500,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ] else if (likeCount > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.thumb_up_alt_outlined,
                              size: 13,
                              color: muted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$likeCount',
                              style: bodyStyle(context, size: 12, color: muted),
                            ),
                          ],
                        ),
                      const Spacer(),
                      if (canReport)
                        IconButton(
                          tooltip: reportedByMe
                              ? 'Kamu sudah melaporkan komentar ini'
                              : 'Laporkan komentar',
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(5),
                          icon: Icon(
                            reportedByMe
                                ? Icons.flag_rounded
                                : Icons.flag_outlined,
                            size: 16,
                            color: reportedByMe ? dangerColor(context) : muted,
                          ),
                          onPressed: busy ? null : () => _reportComment(m),
                        ),
                      if (canDelete) ...[
                        IconButton(
                          tooltip: 'Edit komentar',
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(5),
                          icon: Icon(Icons.edit_outlined, size: 16, color: muted),
                          onPressed: busy ? null : () => _editComment(m),
                        ),
                        IconButton(
                          tooltip: 'Hapus komentar',
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(5),
                          icon: Icon(Icons.delete_outline, size: 16, color: muted),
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
    final related = ((a['related'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    final accent = accentColor(context);
    final danger = dangerColor(context);
    final muted = mutedColor(context);
    final border = borderColor(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('NewsHub.', style: headingStyle(context, size: 19)),
        actions: [
          IconButton(
            tooltip: 'Ukuran teks',
            icon: const Icon(Icons.text_fields_rounded, size: 21),
            onPressed: _showFontSizeSheet,
          ),
          IconButton(
            tooltip: 'Bagikan berita',
            icon: const Icon(Icons.share_outlined, size: 21),
            onPressed: () => showShareSheet(context, a),
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: ValueListenableBuilder<double>(
            valueListenable: _readProgress,
            builder: (_, val, _) => LinearProgressIndicator(
              value: val,
              minHeight: 2.5,
              backgroundColor: border,
              valueColor: AlwaysStoppedAnimation(accent),
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => load(silent: true),
        child: ListView(
          controller: _scrollCtrl,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
          children: [
            Container(
              key: _bodyKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ReadBadge(newsId: widget.id),
                    ),
                  ),
                  ArticleBody(a),
                ],
              ),
            ),
            EditorialCard(
              padding: EdgeInsets.zero,
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _actionCell(
                      icon: isLiked
                          ? Icons.thumb_up_alt_rounded
                          : Icons.thumb_up_alt_outlined,
                      label: '${a['likes']} Suka',
                      active: isLiked,
                      activeColor: accent,
                      onTap: () => _toggleReaction('like'),
                    ),
                    VerticalDivider(color: border, width: 1),
                    _actionCell(
                      icon: isDisliked
                          ? Icons.thumb_down_alt_rounded
                          : Icons.thumb_down_alt_outlined,
                      label: '${a['dislikes']} Tidak',
                      active: isDisliked,
                      activeColor: danger,
                      onTap: () => _toggleReaction('dislike'),
                    ),
                    VerticalDivider(color: border, width: 1),
                    _actionCell(
                      icon: saved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      label: saved ? 'Tersimpan' : 'Simpan',
                      active: saved,
                      activeColor: accent,
                      onTap: _toggleBookmark,
                    ),
                    VerticalDivider(color: border, width: 1),
                    _actionCell(
                      icon: Icons.share_outlined,
                      label: 'Bagikan',
                      active: false,
                      activeColor: accent,
                      onTap: () => showShareSheet(context, a),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            const FDivider(),
            const SizedBox(height: 18),
            Text(
              'Diskusi (${comments.length})',
              style: headingStyle(context, size: 20),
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
                          color: softColor(context),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.reply_rounded, size: 16, color: accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Membalas ${str(replyTo!['name'])}',
                                    style: bodyStyle(
                                      context,
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color: accent,
                                    ),
                                  ),
                                  if (str(replyTo!['comment']).isNotEmpty)
                                    Text(
                                      str(replyTo!['comment']),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: bodyStyle(
                                        context,
                                        size: 11.5,
                                        color: muted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Batal balas',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.close_rounded, size: 17),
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
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: busy ? null : _sendComment,
                        icon: const Icon(Icons.send_rounded, size: 16),
                        label: Text(replyTo != null ? 'Kirim balasan' : 'Kirim'),
                      ),
                    ),
                  ],
                ),
              )
            else if (!api.admin)
              OutlinedButton.icon(
                onPressed: () => _ensureMember('berkomentar'),
                icon: const Icon(Icons.login_rounded, size: 18),
                label: const Text('Masuk untuk berkomentar'),
              ),
            if (comments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Belum ada komentar. Jadilah yang pertama berkomentar!',
                  style: bodyStyle(context, color: muted),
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
                      margin: const EdgeInsets.only(left: 16, bottom: 8),
                      padding: const EdgeInsets.only(left: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: border, width: 1.5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: thread
                            .map((r) => _commentTile(r, isReply: true))
                            .toList(),
                      ),
                    ),
                  const FDivider(),
                ],
              );
            }),
            if (related.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Berita terkait', style: headingStyle(context, size: 19)),
              const SizedBox(height: 6),
              ...related.map(
                (r) => NewsCard(
                  r,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          InteractiveDetail(number(r['id']), login: widget.login),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReportCommentDialog extends StatefulWidget {
  const _ReportCommentDialog();
  @override
  State<_ReportCommentDialog> createState() => _ReportCommentDialogState();
}

class _ReportCommentDialogState extends State<_ReportCommentDialog> {
  static const _reasons = [
    'Spam / Promosi',
    'Kata Kasar / Pelecehan',
    'Ujaran Kebencian / SARA',
    'Informasi Palsu (Hoaks)',
    'Lainnya',
  ];
  final _noteCtrl = TextEditingController();
  String _selected = _reasons.first;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Laporkan komentar'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pilih alasan pelaporan:',
            style: bodyStyle(context, size: 13, color: mutedColor(context)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _reasons
                .map(
                  (r) => ChoiceChip(
                    label: Text(r),
                    selected: _selected == r,
                    onSelected: (_) => setState(() => _selected = r),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            maxLength: 300,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          (reason: _selected, note: _noteCtrl.text.trim()),
        ),
        child: const Text('Kirim'),
      ),
    ],
  );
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
  String _filter = 'all';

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
  Widget build(BuildContext context) =>
      FutureBuilder<({List<Json> items, int unreadCount})>(
        future: future,
        builder: (c, s) {
          final data = s.data;
          final items = data?.items ?? const <Json>[];
          final unread = data?.unreadCount ?? 0;
          final filtered = items.where((n) {
            final t = str(n['type']);
            if (_filter == 'interaction') return t == 'reply' || t == 'comment_like';
            if (_filter == 'news') return t == 'new_article' || t == 'breaking';
            return true;
          }).toList();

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
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(height: 1, color: borderColor(context)),
              ),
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
                        const SizedBox(height: 100),
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.notifications_none_rounded,
                                  size: 38,
                                  color: mutedColor(context),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Belum ada notifikasi',
                                  style: headingStyle(context, size: 17),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Balasan, like komentar, dan info berita pilihan akan muncul di sini.',
                                  textAlign: TextAlign.center,
                                  style: bodyStyle(context, color: mutedColor(context)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Row(
                          children: [
                            for (final entry in const [
                              ('all', 'Semua'),
                              ('interaction', 'Interaksi'),
                              ('news', 'Berita'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(entry.$2),
                                  selected: _filter == entry.$1,
                                  onSelected: (_) =>
                                      setState(() => _filter = entry.$1),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Text(
                                  'Belum ada notifikasi pada kategori ini.',
                                  style: bodyStyle(context, color: mutedColor(context)),
                                ),
                              )
                            : RefreshIndicator(
                                onRefresh: refresh,
                                child: ListView.builder(
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                  itemCount: filtered.length,
                                  itemBuilder: (c, i) {
                                    final n = filtered[i];
                                    final isRead = n['is_read'] == true ||
                                        str(n['is_read']) == '1';
                                    final type = str(n['type']);
                                    final isBreaking = type == 'breaking';
                                    final accent = isBreaking
                                        ? dangerColor(context)
                                        : accentColor(context);
                                    final icon = switch (type) {
                                      'reply' => Icons.reply_rounded,
                                      'comment_like' => Icons.thumb_up_alt_rounded,
                                      'breaking' => Icons.bolt_rounded,
                                      _ => Icons.article_outlined,
                                    };

                                    return EditorialCard(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: EdgeInsets.zero,
                                      color: isRead
                                          ? cardColor(context)
                                          : softColor(context),
                                      child: ListTile(
                                        onTap: () => openNotification(n),
                                        leading: CircleAvatar(
                                          radius: 18,
                                          backgroundColor: isBreaking
                                              ? dangerColor(context)
                                                  .withValues(alpha: 0.12)
                                              : cardColor(context),
                                          foregroundColor: accent,
                                          child: Icon(icon, size: 18),
                                        ),
                                        title: Text(
                                          str(n['message']),
                                          style: bodyStyle(
                                            context,
                                            size: 13.5,
                                            weight: isRead
                                                ? FontWeight.w400
                                                : FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Text(
                                            '${str(n['article_title'])} • ${formatTime(str(n['created_at']))}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: bodyStyle(
                                              context,
                                              size: 11.5,
                                              color: mutedColor(context),
                                            ),
                                          ),
                                        ),
                                        trailing: !isRead
                                            ? Container(
                                                width: 8,
                                                height: 8,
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
                      ),
                    ],
                  ),
          );
        },
      );
}
