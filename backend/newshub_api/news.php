<?php
if($action==='articles') {
    if($method==='GET') {
        if($id>0) {
            $a=article($db,$id);
            if(($_GET['track_view']??'')==='1') {
                query($db,'UPDATE articles SET views=views+1 WHERE id=?',[$id]);
                $a['views']=(int)$a['views']+1;
            }
            $u=currentUser($db,true); $a['my_reaction']=null; $a['bookmarked']=false;
            if($u && $u['role']==='member') {
                $a['my_reaction']=query($db,'SELECT reaction_type FROM reactions WHERE user_id=? AND article_id=?',[$u['id'],$id])->fetchColumn()?:null;
                $a['bookmarked']=(bool)query($db,'SELECT 1 FROM bookmarks WHERE user_id=? AND article_id=?',[$u['id'],$id])->fetchColumn();
            }
            $related=query($db,articleSelect().' WHERE a.category_id=? AND a.id<>? ORDER BY a.id DESC LIMIT 3',[$a['category_id'],$id])->fetchAll();
            $a['related']=attachArticleImages($db,$related);
            reply(200,['data'=>$a]);
        }
        $rows=query($db,articleSelect().' ORDER BY a.id DESC')->fetchAll();
        reply(200,['data'=>attachArticleImages($db,$rows)]);
    }
    $u=requireRole($db,'admin');
    if($method==='POST') {
        [$cat,$title,$content,$cover,$images,$isBreaking]=articleFields($db,input());
        $db->beginTransaction();
        try {
            query($db,'INSERT INTO articles(category_id,title,content,image_url,author_id,is_breaking) VALUES(?,?,?,?,?,?)',[$cat,$title,$content,$cover,$u['id'],$isBreaking]);
            $newId=(int)$db->lastInsertId();
            saveArticleImages($db,$newId,$images);
            $db->commit();
        } catch(Throwable $e) {
            if($db->inTransaction()) $db->rollBack();
            throw $e;
        }
        try {
            notifyMembersForArticle($db,(int)$u['id'],$newId,$cat,$title,(bool)$isBreaking);
        } catch(Throwable $e) {
            error_log($e->getMessage());
        }
        reply(201,['data'=>article($db,$newId)]);
    }
    if($id<1) reply(422,['message'=>'ID berita wajib']);
    article($db,$id);
    if($method==='PUT') {
        [$cat,$title,$content,$cover,$images,$isBreaking]=articleFields($db,input());
        $db->beginTransaction();
        try {
            query($db,'UPDATE articles SET category_id=?,title=?,content=?,image_url=?,is_breaking=? WHERE id=?',[$cat,$title,$content,$cover,$isBreaking,$id]);
            saveArticleImages($db,$id,$images);
            $db->commit();
        } catch(Throwable $e) {
            if($db->inTransaction()) $db->rollBack();
            throw $e;
        }
        reply(200,['data'=>article($db,$id)]);
    }
    if($method==='DELETE') {query($db,'DELETE FROM articles WHERE id=?',[$id]); reply(200,['message'=>'Berita dihapus']);}
}
if($action==='categories') {
    if($method==='GET') reply(200,['data'=>query($db,'SELECT * FROM categories ORDER BY name')->fetchAll()]);
    requireRole($db,'admin');
    if($method==='POST' || $method==='PUT') {
        $name=field(input(),'name'); if(mb_strlen($name)<2 || mb_strlen($name)>60) reply(422,['message'=>'Nama kategori 2–60 karakter']);
        if($method==='PUT' && !query($db,'SELECT id FROM categories WHERE id=?',[$id])->fetch()) reply(404,['message'=>'Kategori tidak ditemukan']);
        try {if($method==='POST') query($db,'INSERT INTO categories(name) VALUES(?)',[$name]); else query($db,'UPDATE categories SET name=? WHERE id=?',[$name,$id]);}
        catch(PDOException $e){if(($e->errorInfo[1]??0)==1062) reply(409,['message'=>'Kategori sudah ada']); throw $e;}
        reply($method==='POST'?201:200,['message'=>'Kategori disimpan']);
    }
    if($method==='DELETE') {
        try {$s=query($db,'DELETE FROM categories WHERE id=?',[$id]);}
        catch(PDOException $e){if(($e->errorInfo[1]??0)==1451) reply(409,['message'=>'Kategori masih dipakai berita']); throw $e;}
        if(!$s->rowCount()) reply(404,['message'=>'Kategori tidak ditemukan']); reply(200,['message'=>'Kategori dihapus']);
    }
}