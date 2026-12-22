<?php
if($action==='stats' && $method==='GET') {
    requireRole($db,'admin'); $data=[];
    foreach(['articles','categories','comments','reactions','bookmarks'] as $table) $data[$table]=(int)query($db,'SELECT COUNT(*) FROM '.$table)->fetchColumn();
    $data['members']=(int)query($db,"SELECT COUNT(*) FROM users WHERE role='member'")->fetchColumn();
    $data['likes']=(int)query($db,"SELECT COUNT(*) FROM reactions WHERE reaction_type='like'")->fetchColumn();
    $data['dislikes']=(int)query($db,"SELECT COUNT(*) FROM reactions WHERE reaction_type='dislike'")->fetchColumn();
    $data['by_category']=array_map(
        fn($r)=>['name'=>$r['name'],'total'=>(int)$r['total']],
        query($db,'SELECT c.name,COUNT(a.id) AS total FROM categories c LEFT JOIN articles a ON a.category_id=c.id GROUP BY c.id,c.name ORDER BY total DESC,c.name ASC')->fetchAll()
    );
    $data['top_articles']=array_map(
        fn($r)=>[
            'id'=>(int)$r['id'],
            'title'=>$r['title'],
            'likes'=>(int)$r['likes'],
            'comments'=>(int)$r['comments'],
        ],
        query(
            $db,
            "SELECT a.id,a.title,
             (SELECT COUNT(*) FROM reactions r WHERE r.article_id=a.id AND r.reaction_type='like') AS likes,
             (SELECT COUNT(*) FROM comments m WHERE m.article_id=a.id) AS comments
             FROM articles a ORDER BY (likes+comments) DESC,a.id DESC LIMIT 5"
        )->fetchAll()
    );
    reply(200,['data'=>$data]);
}
if($action==='moderation' && $method==='GET') {
    requireRole($db,'admin'); reply(200,['data'=>query($db,'SELECT m.*,u.name,a.title FROM comments m JOIN users u ON u.id=m.user_id JOIN articles a ON a.id=m.article_id ORDER BY m.id DESC')->fetchAll()]);
}
if($action==='members') {
    requireRole($db,'admin');
    if($method==='GET') reply(200,['data'=>query($db,"SELECT id,name,email,created_at FROM users WHERE role='member' ORDER BY id DESC")->fetchAll()]);
    if($method==='DELETE') {
        $s=query($db,"DELETE FROM users WHERE id=? AND role='member'",[$id]); if(!$s->rowCount()) reply(404,['message'=>'Member tidak ditemukan']); reply(200,['message'=>'Member dihapus']);
    }
}
