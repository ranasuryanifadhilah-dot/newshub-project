<?php
function createNotification(PDO $db,int $recipientId,int $actorId,int $articleId,?int $commentId,string $type,string $message): void {
    if($recipientId<1 || $recipientId===$actorId) return;
    $recipient=query($db,'SELECT role FROM users WHERE id=?',[$recipientId])->fetch();
    if(!$recipient || $recipient['role']!=='member') return;
    if($type==='comment_like' && $commentId!==null) {
        query($db,"DELETE FROM notifications WHERE user_id=? AND actor_id=? AND comment_id=? AND type='comment_like'",[$recipientId,$actorId,$commentId]);
    }
    query(
        $db,
        'INSERT INTO notifications(user_id,actor_id,article_id,comment_id,type,message) VALUES(?,?,?,?,?,?)',
        [$recipientId,$actorId,$articleId,$commentId,$type,mb_strimwidth($message,0,255,'...')]
    );
}
if($action==='comments') {
    if($method==='GET') {
        article($db,$id);
        $u=currentUser($db,true);
        $isAdmin=$u && $u['role']==='admin';
        $uid=($u && $u['role']==='member')?(int)$u['id']:0;
        $rows=query(
            $db,
            'SELECT m.*,u.name,
             (SELECT COUNT(*) FROM comment_likes cl WHERE cl.comment_id=m.id) AS like_count,
             EXISTS(SELECT 1 FROM comment_likes cl WHERE cl.comment_id=m.id AND cl.user_id=?) AS liked_by_me,
             EXISTS(SELECT 1 FROM comment_reports cr WHERE cr.comment_id=m.id AND cr.reporter_id=?) AS reported_by_me
             FROM comments m JOIN users u ON m.user_id=u.id
             WHERE m.article_id=? ORDER BY m.id DESC',
            [$uid,$uid,$id]
        )->fetchAll();
        foreach($rows as &$row) {
            $row['like_count']=(int)$row['like_count'];
            $row['liked_by_me']=(bool)$row['liked_by_me'];
            $row['reported_by_me']=(bool)$row['reported_by_me'];
            $row['is_hidden']=($row['status']??'visible')==='hidden';
            if($row['is_hidden'] && !$isAdmin) {
                $row['comment']='';
            }
        }
        unset($row);
        reply(200,['data'=>$rows]);
    }
    if($method==='POST') {
        $u=requireRole($db,'member'); article($db,$id);
        $muteUntil=isMuted($db,(int)$u['id']);
        if($muteUntil!==null) reply(403,['message'=>'Akun Anda dibisukan sementara hingga '.$muteUntil.'.']);
        $elapsed=query($db,'SELECT TIMESTAMPDIFF(SECOND,created_at,NOW()) FROM comments WHERE user_id=? ORDER BY id DESC LIMIT 1',[$u['id']])->fetchColumn();
        if($elapsed!==false && (int)$elapsed<COMMENT_COOLDOWN_SECONDS) {
            $wait=COMMENT_COOLDOWN_SECONDS-(int)$elapsed;
            reply(429,['message'=>'Tunggu '.$wait.' detik sebelum mengirim komentar lagi.']);
        }
        $b=input(); $text=field($b,'comment');
        if(mb_strlen($text)<1 || mb_strlen($text)>1000) reply(422,['message'=>'Komentar 1–1000 karakter']);
        $text=moderateCommentText($text);
        $parentId=null;
        $notifyRecipientId=0;
        if(array_key_exists('parent_id',$b) && $b['parent_id']!==null && $b['parent_id']!=='') {
            $rawParent=$b['parent_id'];
            if((!is_int($rawParent) && !is_string($rawParent)) || !ctype_digit((string)$rawParent) || (int)$rawParent<1) {
                reply(422,['message'=>'Komentar tujuan balasan tidak valid']);
            }
            $parentId=(int)$rawParent;
            $parent=query($db,'SELECT id,user_id,article_id,parent_id FROM comments WHERE id=?',[$parentId])->fetch();
            if(!$parent || (int)$parent['article_id']!==$id) {
                reply(422,['message'=>'Komentar tujuan balasan tidak ditemukan pada berita ini']);
            }
            $notifyRecipientId=(int)$parent['user_id'];
            if(array_key_exists('reply_to_id',$b) && $b['reply_to_id']!==null && $b['reply_to_id']!=='') {
                $rawTarget=$b['reply_to_id'];
                if((is_int($rawTarget) || is_string($rawTarget)) && ctype_digit((string)$rawTarget) && (int)$rawTarget>0) {
                    $targetRow=query($db,'SELECT user_id,article_id FROM comments WHERE id=?',[(int)$rawTarget])->fetch();
                    if($targetRow && (int)$targetRow['article_id']===$id) {
                        $notifyRecipientId=(int)$targetRow['user_id'];
                    }
                }
            }
            // Ratakan ke komentar induk agar thread maksimal 2 tingkat.
            if($parent['parent_id']!==null) {
                $parentId=(int)$parent['parent_id'];
            }
        }
        query($db,'INSERT INTO comments(user_id,article_id,parent_id,comment) VALUES(?,?,?,?)',[$u['id'],$id,$parentId,$text]);
        $newCommentId=(int)$db->lastInsertId();
        if($parentId!==null && $notifyRecipientId>0) {
            createNotification(
                $db,
                $notifyRecipientId,
                (int)$u['id'],
                $id,
                $newCommentId,
                'reply',
                $u['name'].' membalas komentar Anda: "'.mb_strimwidth($text,0,70,'...').'"'
            );
        }
        reply(201,['message'=>$parentId!==null?'Balasan dikirim':'Komentar dikirim']);
    }
    if($method==='PUT') {
        // ID di sini adalah ID komentar, bukan ID artikel.
        $u=requireRole($db,'member');
        $muteUntil=isMuted($db,(int)$u['id']);
        if($muteUntil!==null) reply(403,['message'=>'Akun Anda dibisukan sementara hingga '.$muteUntil.'.']);
        $m=query($db,'SELECT id,user_id FROM comments WHERE id=?',[$id])->fetch();
        if(!$m) reply(404,['message'=>'Komentar tidak ditemukan']);
        if((int)$u['id']!==(int)$m['user_id']) reply(403,['message'=>'Bukan komentar Anda']);
        $text=field(input(),'comment');
        if(mb_strlen($text)<1 || mb_strlen($text)>1000) reply(422,['message'=>'Komentar 1–1000 karakter']);
        $text=moderateCommentText($text);
        query($db,'UPDATE comments SET comment=? WHERE id=?',[$text,$id]);
        reply(200,['message'=>'Komentar diperbarui']);
    }
    if($method==='DELETE') {
        // ID di sini adalah ID komentar, bukan ID artikel.
        $u=currentUser($db); $m=query($db,'SELECT user_id FROM comments WHERE id=?',[$id])->fetch();
        if(!$m) reply(404,['message'=>'Komentar tidak ditemukan']);
        if($u['role']!=='admin' && (int)$u['id']!==(int)$m['user_id']) reply(403,['message'=>'Bukan komentar Anda']);
        query($db,'DELETE FROM comments WHERE id=?',[$id]); reply(200,['message'=>'Komentar dihapus']);
    }
}
if($action==='comment_likes' && ($method==='PUT' || $method==='DELETE')) {
    // ID di sini adalah ID komentar, bukan ID artikel.
    $u=requireRole($db,'member');
    if($id<1) reply(422,['message'=>'ID komentar wajib']);
    $c=query($db,'SELECT id,user_id,article_id,comment FROM comments WHERE id=?',[$id])->fetch();
    if(!$c) {
        reply(404,['message'=>'Komentar tidak ditemukan']);
    }
    if($method==='PUT') {
        query($db,'INSERT IGNORE INTO comment_likes(comment_id,user_id) VALUES(?,?)',[$id,$u['id']]);
        createNotification(
            $db,
            (int)$c['user_id'],
            (int)$u['id'],
            (int)$c['article_id'],
            $id,
            'comment_like',
            $u['name'].' menyukai komentar Anda: "'.mb_strimwidth($c['comment'],0,70,'...').'"'
        );
        reply(200,['message'=>'Komentar disukai']);
    }
    query($db,'DELETE FROM comment_likes WHERE comment_id=? AND user_id=?',[$id,$u['id']]);
    query($db,"DELETE FROM notifications WHERE actor_id=? AND comment_id=? AND type='comment_like' AND is_read=0",[$u['id'],$id]);
    reply(200,['message'=>'Like komentar dibatalkan']);
}
if($action==='comment_reports' && $method==='POST') {
    $u=requireRole($db,'member');
    if($id<1) reply(422,['message'=>'ID komentar wajib']);
    $c=query($db,'SELECT id,user_id FROM comments WHERE id=?',[$id])->fetch();
    if(!$c) reply(404,['message'=>'Komentar tidak ditemukan']);
    if((int)$c['user_id']===(int)$u['id']) reply(422,['message'=>'Tidak dapat melaporkan komentar Anda sendiri']);
    $b=input(); $reason=field($b,'reason'); $note=field($b,'note');
    if(mb_strlen($reason)<2 || mb_strlen($reason)>60 || mb_strlen($note)>300) {
        reply(422,['message'=>'Alasan 2–60 karakter dan catatan maksimal 300 karakter']);
    }
    try {
        query($db,'INSERT INTO comment_reports(comment_id,reporter_id,reason,note) VALUES(?,?,?,?)',[$id,$u['id'],$reason,$note]);
    } catch(PDOException $e) {
        if(($e->errorInfo[1]??0)==1062) reply(409,['message'=>'Kamu sudah melaporkan komentar ini']);
        throw $e;
    }
    $count=(int)query($db,"SELECT COUNT(DISTINCT reporter_id) FROM comment_reports WHERE comment_id=? AND status='open'",[$id])->fetchColumn();
    $autoHidden=false;
    if($count>=COMMENT_AUTO_HIDE_THRESHOLD) {
        $s=query($db,"UPDATE comments SET status='hidden',hidden_reason='auto' WHERE id=? AND status='visible'",[$id]);
        $autoHidden=$s->rowCount()>0;
    }
    reply(201,['message'=>'Laporan komentar terkirim','auto_hidden'=>$autoHidden,'report_count'=>$count]);
}
if($action==='notification_prefs') {
    $u=requireRole($db,'member');
    if($method==='GET') {
        $row=query($db,'SELECT breaking_enabled,category_ids FROM user_notification_prefs WHERE user_id=?',[$u['id']])->fetch();
        $cats=$row?json_decode((string)$row['category_ids'],true):[];
        reply(200,['data'=>[
            'breaking_enabled'=>$row?(bool)$row['breaking_enabled']:true,
            'category_ids'=>is_array($cats)?array_values(array_map('intval',$cats)):[],
        ]]);
    }
    if($method==='PUT') {
        $b=input();
        $breaking=array_key_exists('breaking_enabled',$b)?(!empty($b['breaking_enabled'])?1:0):1;
        $cats=parseCategoryIds($db,$b['category_ids']??[]);
        query(
            $db,
            'INSERT INTO user_notification_prefs(user_id,breaking_enabled,category_ids) VALUES(?,?,?)
             ON DUPLICATE KEY UPDATE breaking_enabled=VALUES(breaking_enabled),category_ids=VALUES(category_ids)',
            [$u['id'],$breaking,json_encode($cats)]
        );
        reply(200,['data'=>['breaking_enabled'=>(bool)$breaking,'category_ids'=>$cats]]);
    }
}
if($action==='notifications') {
    $u=requireRole($db,'member');
    if($method==='GET') {
        $rows=query(
            $db,
            "(SELECT n.*,actor.name AS actor_name,a.title AS article_title
              FROM notifications n
              JOIN users actor ON actor.id=n.actor_id
              JOIN articles a ON a.id=n.article_id
              WHERE n.user_id=? AND n.type IN ('reply','comment_like')
              ORDER BY n.id DESC LIMIT 40)
             UNION ALL
             (SELECT n.*,actor.name AS actor_name,a.title AS article_title
              FROM notifications n
              JOIN users actor ON actor.id=n.actor_id
              JOIN articles a ON a.id=n.article_id
              WHERE n.user_id=? AND n.type IN ('new_article','breaking')
              ORDER BY n.id DESC LIMIT 40)
             ORDER BY id DESC",
            [$u['id'],$u['id']]
        )->fetchAll();
        foreach($rows as &$row) {
            $row['is_read']=(bool)$row['is_read'];
        }
        unset($row);
        $unread=(int)query($db,'SELECT COUNT(*) FROM notifications WHERE user_id=? AND is_read=0',[$u['id']])->fetchColumn();
        reply(200,['data'=>$rows,'unread_count'=>$unread]);
    }
    if($method==='PUT') {
        if($id>0) {
            query($db,'UPDATE notifications SET is_read=1 WHERE id=? AND user_id=?',[$id,$u['id']]);
        } else {
            query($db,'UPDATE notifications SET is_read=1 WHERE user_id=?',[$u['id']]);
        }
        $unread=(int)query($db,'SELECT COUNT(*) FROM notifications WHERE user_id=? AND is_read=0',[$u['id']])->fetchColumn();
        reply(200,['message'=>'Notifikasi diperbarui','unread_count'=>$unread]);
    }
}
if($action==='reactions' && $method==='PUT') {
    $u=requireRole($db,'member'); article($db,$id); $type=field(input(),'reaction_type');
    if(!in_array($type,['like','dislike','none'],true)) reply(422,['message'=>'Reaksi tidak valid']);
    if($type==='none') query($db,'DELETE FROM reactions WHERE user_id=? AND article_id=?',[$u['id'],$id]);
    else query($db,'INSERT INTO reactions(user_id,article_id,reaction_type) VALUES(?,?,?) ON DUPLICATE KEY UPDATE reaction_type=?',[$u['id'],$id,$type,$type]);
    reply(200,['message'=>'Reaksi diperbarui']);
}
if($action==='bookmarks') {
    $u=requireRole($db,'member');
    if($method==='GET') {
        $rows=query($db,articleSelect().' JOIN bookmarks b ON b.article_id=a.id WHERE b.user_id=? ORDER BY a.id DESC',[$u['id']])->fetchAll();
        reply(200,['data'=>attachArticleImages($db,$rows)]);
    }
    article($db,$id);
    if($method==='PUT') {query($db,'INSERT IGNORE INTO bookmarks(user_id,article_id) VALUES(?,?)',[$u['id'],$id]); reply(200,['message'=>'Berita disimpan']);}
    if($method==='DELETE') {query($db,'DELETE FROM bookmarks WHERE user_id=? AND article_id=?',[$u['id'],$id]); reply(200,['message'=>'Bookmark dihapus']);}
}
