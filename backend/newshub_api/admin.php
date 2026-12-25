<?php
if($action==='stats' && $method==='GET') {
    requireRole($db,'admin'); $data=[];
    foreach(['articles','categories','comments','reactions','bookmarks'] as $table) $data[$table]=(int)query($db,'SELECT COUNT(*) FROM '.$table)->fetchColumn();
    $data['members']=(int)query($db,"SELECT COUNT(*) FROM users WHERE role='member'")->fetchColumn();
    $data['likes']=(int)query($db,"SELECT COUNT(*) FROM reactions WHERE reaction_type='like'")->fetchColumn();
    $data['dislikes']=(int)query($db,"SELECT COUNT(*) FROM reactions WHERE reaction_type='dislike'")->fetchColumn();
    $data['open_reports']=(int)query($db,"SELECT COUNT(DISTINCT comment_id) FROM comment_reports WHERE status='open'")->fetchColumn();
    $data['by_category']=array_map(
        fn($r)=>['name'=>$r['name'],'total'=>(int)$r['total']],
        query($db,'SELECT c.name,COUNT(a.id) AS total FROM categories c LEFT JOIN articles a ON a.category_id=c.id GROUP BY c.id,c.name ORDER BY total DESC,c.name ASC')->fetchAll()
    );
    $data['top_articles']=array_map(
        fn($r)=>[
            'id'=>(int)$r['id'],
            'title'=>$r['title'],
            'views'=>(int)$r['views'],
            'likes'=>(int)$r['likes'],
            'comments'=>(int)$r['comments'],
        ],
        query(
            $db,
            "SELECT a.id,a.title,a.views,
             (SELECT COUNT(*) FROM reactions r WHERE r.article_id=a.id AND r.reaction_type='like') AS likes,
             (SELECT COUNT(*) FROM comments m WHERE m.article_id=a.id) AS comments
             FROM articles a ORDER BY (a.views + likes*2 + comments*2) DESC,a.id DESC LIMIT 5"
        )->fetchAll()
    );
    reply(200,['data'=>$data]);
}
if($action==='moderation' && $method==='GET') {
    requireRole($db,'admin');
    $rows=query(
        $db,
        "SELECT m.*,u.name,u.is_active AS author_is_active,u.muted_until AS author_muted_until,a.title,
         (SELECT COUNT(*) FROM comment_reports cr WHERE cr.comment_id=m.id AND cr.status='open') AS report_count
         FROM comments m JOIN users u ON u.id=m.user_id JOIN articles a ON a.id=m.article_id
         ORDER BY report_count DESC,m.id DESC"
    )->fetchAll();
    foreach($rows as &$row) {
        $row['report_count']=(int)$row['report_count'];
        $row['is_hidden']=($row['status']??'visible')==='hidden';
        $row['author_is_active']=(bool)($row['author_is_active']??true);
    }
    unset($row);
    reply(200,['data'=>$rows]);
}
if($action==='comment_status' && $method==='PUT') {
    requireRole($db,'admin');
    if($id<1) reply(422,['message'=>'ID komentar wajib']);
    $status=field(input(),'status');
    if(!in_array($status,['visible','hidden'],true)) reply(422,['message'=>'Status tidak valid']);
    $reason=$status==='hidden'?'admin':'none';
    $s=query($db,'UPDATE comments SET status=?,hidden_reason=? WHERE id=?',[$status,$reason,$id]);
    if(!$s->rowCount() && !query($db,'SELECT 1 FROM comments WHERE id=?',[$id])->fetch()) {
        reply(404,['message'=>'Komentar tidak ditemukan']);
    }
    reply(200,['message'=>$status==='hidden'?'Komentar disembunyikan':'Komentar dipulihkan']);
}
if($action==='comment_reports' && $method!=='POST') {
    requireRole($db,'admin');
    if($method==='GET') {
        $rows=query(
            $db,
            "SELECT cr.*,m.comment AS comment_text,m.article_id,m.user_id AS comment_user_id,
             m.status AS comment_status,m.hidden_reason,
             u.name AS comment_author,u.is_active AS author_is_active,u.muted_until AS author_muted_until,
             rep.name AS reporter_name,a.title AS article_title
             FROM comment_reports cr
             JOIN comments m ON m.id=cr.comment_id
             JOIN users u ON u.id=m.user_id
             JOIN users rep ON rep.id=cr.reporter_id
             JOIN articles a ON a.id=m.article_id
             WHERE cr.status='open'
             ORDER BY cr.id DESC"
        )->fetchAll();
        $grouped=[];
        foreach($rows as $r) {
            $cid=(int)$r['comment_id'];
            if(!isset($grouped[$cid])) {
                $grouped[$cid]=[
                    'comment_id'=>$cid,
                    'article_id'=>(int)$r['article_id'],
                    'article_title'=>$r['article_title'],
                    'comment_user_id'=>(int)$r['comment_user_id'],
                    'comment_author'=>$r['comment_author'],
                    'author_is_active'=>(bool)$r['author_is_active'],
                    'author_muted_until'=>$r['author_muted_until'],
                    'comment_text'=>$r['comment_text'],
                    'comment_status'=>$r['comment_status'],
                    'hidden_reason'=>$r['hidden_reason'],
                    'latest_report_at'=>$r['created_at'],
                    'report_count'=>0,
                    'reasons'=>[],
                ];
            }
            $grouped[$cid]['report_count']++;
            $grouped[$cid]['reasons'][]=[
                'reason'=>$r['reason'],
                'reporter_name'=>$r['reporter_name'],
                'note'=>$r['note'],
                'created_at'=>$r['created_at'],
            ];
        }
        $list=array_values($grouped);
        usort($list,fn($a,$b)=>($b['report_count']<=>$a['report_count']) ?: strcmp((string)$b['latest_report_at'],(string)$a['latest_report_at']));
        reply(200,['data'=>$list]);
    }
    if($method==='PUT') {
        // ID di sini adalah comment_id untuk menutup semua laporan terbuka sekaligus.
        if($id<1) reply(422,['message'=>'ID komentar wajib']);
        $status=field(input(),'status');
        if(!in_array($status,['resolved','dismissed'],true)) reply(422,['message'=>'Status tidak valid']);
        $s=query($db,"UPDATE comment_reports SET status=? WHERE comment_id=? AND status='open'",[$status,$id]);
        if($status==='dismissed') {
            query($db,"UPDATE comments SET status='visible',hidden_reason='none' WHERE id=?",[$id]);
        }
        if(!$s->rowCount()) reply(404,['message'=>'Laporan terbuka tidak ditemukan']);
        reply(200,['message'=>$status==='dismissed'?'Laporan ditandai aman & komentar dipulihkan':'Laporan diselesaikan']);
    }
}
if($action==='member_status' && $method==='PUT') {
    requireRole($db,'admin');
    if($id<1) reply(422,['message'=>'ID member wajib']);
    if(!query($db,"SELECT 1 FROM users WHERE id=? AND role='member'",[$id])->fetch()) reply(404,['message'=>'Member tidak ditemukan']);
    $b=input();
    if(array_key_exists('mute_hours',$b)) {
        $hours=max(0,min(8760,(int)$b['mute_hours']));
        if($hours>0) query($db,'UPDATE users SET muted_until=DATE_ADD(NOW(),INTERVAL ? HOUR) WHERE id=?',[$hours,$id]);
        else query($db,'UPDATE users SET muted_until=NULL WHERE id=?',[$id]);
    }
    if(array_key_exists('is_active',$b)) {
        $active=!empty($b['is_active'])?1:0;
        query($db,'UPDATE users SET is_active=? WHERE id=?',[$active,$id]);
        if($active===0) query($db,'DELETE FROM sessions WHERE user_id=?',[$id]);
    }
    reply(200,['message'=>'Status member diperbarui']);
}
if($action==='members') {
    requireRole($db,'admin');
    if($method==='GET') {
        $rows=query(
            $db,
            "SELECT u.id,u.name,u.email,u.is_active,u.muted_until,u.created_at,
             (SELECT COUNT(*) FROM comment_reports cr JOIN comments m ON m.id=cr.comment_id WHERE m.user_id=u.id AND cr.status='open') AS report_count
             FROM users u WHERE u.role='member' ORDER BY u.id DESC"
        )->fetchAll();
        foreach($rows as &$row) {
            $row['is_active']=(bool)$row['is_active'];
            $row['report_count']=(int)$row['report_count'];
        }
        unset($row);
        reply(200,['data'=>$rows]);
    }
    if($method==='DELETE') {
        $s=query($db,"DELETE FROM users WHERE id=? AND role='member'",[$id]); if(!$s->rowCount()) reply(404,['message'=>'Member tidak ditemukan']); reply(200,['message'=>'Member dihapus']);
    }
}
