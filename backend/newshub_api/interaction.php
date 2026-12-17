<?php
if($action==='comments') {
    if($method==='GET') {
        article($db,$id);
        reply(200,['data'=>query($db,'SELECT m.*,u.name FROM comments m JOIN users u ON m.user_id=u.id WHERE article_id=? ORDER BY m.id DESC',[$id])->fetchAll()]);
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