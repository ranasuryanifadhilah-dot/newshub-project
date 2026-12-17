<?php
if($action==='comments') {
    if($method==='GET') {
        article($db,$id);
        $u=currentUser($db,true);
        $uid=($u && $u['role']==='member')?(int)$u['id']:0;
        $rows=query(
            $db,
            'SELECT m.*,u.name,
             (SELECT COUNT(*) FROM comment_likes cl WHERE cl.comment_id=m.id) AS like_count,
             EXISTS(SELECT 1 FROM comment_likes cl WHERE cl.comment_id=m.id AND cl.user_id=?) AS liked_by_me
             FROM comments m JOIN users u ON m.user_id=u.id
             WHERE m.article_id=? ORDER BY m.id DESC',
            [$uid,$id]
        )->fetchAll();
        foreach($rows as &$row) {
            $row['like_count']=(int)$row['like_count'];
            $row['liked_by_me']=(bool)$row['liked_by_me'];
        }
        unset($row);
        reply(200,['data'=>$rows]);
    }
    if($method==='POST') {
        $u=requireRole($db,'member'); article($db,$id);
        $b=input(); $text=field($b,'comment');
        if(mb_strlen($text)<1 || mb_strlen($text)>1000) reply(422,['message'=>'Komentar 1–1000 karakter']);
        $parentId=null;
        if(array_key_exists('parent_id',$b) && $b['parent_id']!==null && $b['parent_id']!=='') {
            $rawParent=$b['parent_id'];
            if((!is_int($rawParent) && !is_string($rawParent)) || !ctype_digit((string)$rawParent) || (int)$rawParent<1) {
                reply(422,['message'=>'Komentar tujuan balasan tidak valid']);
            }
            $parentId=(int)$rawParent;
            $parent=query($db,'SELECT id,article_id,parent_id FROM comments WHERE id=?',[$parentId])->fetch();
            if(!$parent || (int)$parent['article_id']!==$id) {
                reply(422,['message'=>'Komentar tujuan balasan tidak ditemukan pada berita ini']);
            }
            // Ratakan ke komentar induk agar thread maksimal 2 tingkat.
            if($parent['parent_id']!==null) {
                $parentId=(int)$parent['parent_id'];
            }
        }
        query($db,'INSERT INTO comments(user_id,article_id,parent_id,comment) VALUES(?,?,?,?)',[$u['id'],$id,$parentId,$text]);
        reply(201,['message'=>$parentId!==null?'Balasan dikirim':'Komentar dikirim']);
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
    if(!query($db,'SELECT id FROM comments WHERE id=?',[$id])->fetch()) {
        reply(404,['message'=>'Komentar tidak ditemukan']);
    }
    if($method==='PUT') {
        query($db,'INSERT IGNORE INTO comment_likes(comment_id,user_id) VALUES(?,?)',[$id,$u['id']]);
        reply(200,['message'=>'Komentar disukai']);
    }
    query($db,'DELETE FROM comment_likes WHERE comment_id=? AND user_id=?',[$id,$u['id']]);
    reply(200,['message'=>'Like komentar dibatalkan']);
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
    if($method==='GET') reply(200,['data'=>query($db,articleSelect().' JOIN bookmarks b ON b.article_id=a.id WHERE b.user_id=? ORDER BY a.id DESC',[$u['id']])->fetchAll()]);
    article($db,$id);
    if($method==='PUT') {query($db,'INSERT IGNORE INTO bookmarks(user_id,article_id) VALUES(?,?)',[$u['id'],$id]); reply(200,['message'=>'Berita disimpan']);}
    if($method==='DELETE') {query($db,'DELETE FROM bookmarks WHERE user_id=? AND article_id=?',[$u['id'],$id]); reply(200,['message'=>'Bookmark dihapus']);}
}