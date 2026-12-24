<?php
if($action==='stats' && $method==='GET') {
    requireRole($db,'admin'); $data=[];
    foreach(['articles','categories','comments','reactions','bookmarks'] as $table) $data[$table]=(int)query($db,'SELECT COUNT(*) FROM '.$table)->fetchColumn();
    $data['members']=(int)query($db,"SELECT COUNT(*) FROM users WHERE role='member'")->fetchColumn();
    $data['likes']=(int)query($db,"SELECT COUNT(*) FROM reactions WHERE reaction_type='like'")->fetchColumn();
    $data['dislikes']=(int)query($db,"SELECT COUNT(*) FROM reactions WHERE reaction_type='dislike'")->fetchColumn();
    $data['open_reports']=(int)query($db,"SELECT COUNT(*) FROM comment_reports WHERE status='open'")->fetchColumn();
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
        "SELECT m.*,u.name,a.title,
         (SELECT COUNT(*) FROM comment_reports cr WHERE cr.comment_id=m.id AND cr.status='open') AS report_count
         FROM comments m JOIN users u ON u.id=m.user_id JOIN articles a ON a.id=m.article_id
         ORDER BY report_count DESC,m.id DESC"
    )->fetchAll();
    foreach($rows as &$row) $row['report_count']=(int)$row['report_count'];
    unset($row);
    reply(200,['data'=>$rows]);
}
if($action==='comment_reports' && $method!=='POST') {
    requireRole($db,'admin');
    if($method==='GET') {
        $rows=query(
            $db,
            "SELECT cr.*,m.comment AS comment_text,m.article_id,
             u.name AS comment_author,rep.name AS reporter_name,a.title AS article_title
             FROM comment_reports cr
             JOIN comments m ON m.id=cr.comment_id
             JOIN users u ON u.id=m.user_id
             JOIN users rep ON rep.id=cr.reporter_id
             JOIN articles a ON a.id=m.article_id
             WHERE cr.status='open'
             ORDER BY cr.id DESC"
        )->fetchAll();
        reply(200,['data'=>$rows]);
    }
    if($method==='PUT') {
        if($id<1) reply(422,['message'=>'ID laporan wajib']);
        $status=field(input(),'status');
        if(!in_array($status,['resolved','dismissed'],true)) reply(422,['message'=>'Status tidak valid']);
        $s=query($db,'UPDATE comment_reports SET status=? WHERE id=?',[$status,$id]);
        if(!$s->rowCount()) reply(404,['message'=>'Laporan tidak ditemukan']);
        reply(200,['message'=>'Laporan diperbarui']);
    }
}
if($action==='members') {
    requireRole($db,'admin');
    if($method==='GET') reply(200,['data'=>query($db,"SELECT id,name,email,created_at FROM users WHERE role='member' ORDER BY id DESC")->fetchAll()]);
    if($method==='DELETE') {
        $s=query($db,"DELETE FROM users WHERE id=? AND role='member'",[$id]); if(!$s->rowCount()) reply(404,['message'=>'Member tidak ditemukan']); reply(200,['message'=>'Member dihapus']);
    }
}
