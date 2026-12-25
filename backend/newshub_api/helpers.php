<?php
const COMMENT_COOLDOWN_SECONDS = 20;
const COMMENT_AUTO_HIDE_THRESHOLD = 3;

function reply(int $status, array $data): never {
    http_response_code($status);
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}
function input(): array {
    $b=json_decode(file_get_contents('php://input'),true);
    if(!is_array($b)) reply(400,['message'=>'JSON tidak valid']);
    return $b;
}
function field(array $b,string $k): string {return is_string($b[$k]??null)?trim($b[$k]):'';}
function query(PDO $db,string $sql,array $p=[]): PDOStatement {
    $s=$db->prepare($sql); $s->execute($p); return $s;
}
function currentUser(PDO $db,bool $optional=false): ?array {
    $token=$_SERVER['HTTP_X_AUTH_TOKEN']??'';
    if($token==='' && $optional) return null;
    if(!preg_match('/^[a-f0-9]{64}$/D',$token)) reply(401,['message'=>'Silakan login']);
    $u=query($db,'SELECT u.id,u.name,u.email,u.role,u.avatar_url,u.is_active,u.muted_until,u.created_at FROM users u JOIN sessions s ON s.user_id=u.id WHERE s.token_hash=? AND s.expires_at>NOW()',[hash('sha256',$token)])->fetch();
    if(!$u) reply(401,['message'=>'Sesi tidak valid atau berakhir']);
    if(!(bool)$u['is_active']) reply(403,['message'=>'Akun Anda dinonaktifkan oleh redaksi']);
    $u['is_active']=(bool)$u['is_active'];
    return $u;
}
function isMuted(PDO $db,int $userId): ?string {
    $until=query($db,"SELECT DATE_FORMAT(muted_until,'%d %b %Y %H:%i') FROM users WHERE id=? AND muted_until IS NOT NULL AND muted_until>NOW()",[$userId])->fetchColumn();
    return $until?:null;
}
function moderateCommentText(string $text): string {
    $blocked='/(?:\b(?:slot\s*gacor|judi\s*online|judol|togel|maxwin|rtp\s*live|sbobet|deposit\s*pulsa)\b|(?:https?:\/\/)?(?:wa\.me|t\.me|bit\.ly|tinyurl\.com)\/)/iu';
    if(preg_match($blocked,$text)) {
        reply(422,['message'=>'Komentar mengandung tautan atau promosi terlarang.']);
    }
    $badWords='/\b(anjing|bangsat|kontol|memek|ngentot|bajingan|tolol|goblok|bego|jancok|kampret|brengsek|keparat|pecun|lonte)\b/iu';
    return (string)preg_replace($badWords,'***',$text);
}
function requireRole(PDO $db,string $role): array {
    $u=currentUser($db);
    if($u['role']!==$role) reply(403,['message'=>'Hak akses ditolak']);
    return $u;
}
function articleSelect(): string {
    return "SELECT a.*,c.name AS category,u.name AS author,
      (SELECT COUNT(*) FROM reactions r WHERE r.article_id=a.id AND r.reaction_type='like') AS likes,
      (SELECT COUNT(*) FROM reactions r WHERE r.article_id=a.id AND r.reaction_type='dislike') AS dislikes,
      (SELECT COUNT(*) FROM comments m WHERE m.article_id=a.id) AS comment_count
      FROM articles a JOIN categories c ON c.id=a.category_id JOIN users u ON u.id=a.author_id";
}
function isStrongPassword(string $pw): bool {
    return strlen($pw)>=8 && strlen($pw)<=72
        && (bool)preg_match('/[A-Z]/',$pw)
        && (bool)preg_match('/[a-z]/',$pw)
        && (bool)preg_match('/[0-9]/',$pw);
}
function saveImageUpload(string $prefix=''): string {
    if(!isset($_FILES['image']) || $_FILES['image']['error']!==UPLOAD_ERR_OK) {
        reply(422,['message'=>'File gambar tidak valid atau gagal diunggah']);
    }
    $file=$_FILES['image'];
    if($file['size']>2*1024*1024) {
        reply(422,['message'=>'Ukuran gambar maksimal 2 MB']);
    }
    $info=@getimagesize($file['tmp_name']);
    $allowed=[IMAGETYPE_JPEG=>'jpg',IMAGETYPE_PNG=>'png',IMAGETYPE_WEBP=>'webp'];
    if(!$info || !isset($allowed[$info[2]])) {
        reply(422,['message'=>'Format gambar harus JPG, PNG, atau WEBP']);
    }
    $dir=__DIR__.'/uploads';
    if(!is_dir($dir)) mkdir($dir,0755,true);
    $name=$prefix.date('Ymd_His_').bin2hex(random_bytes(4)).'.'.$allowed[$info[2]];
    if(!move_uploaded_file($file['tmp_name'],$dir.'/'.$name)) {
        reply(500,['message'=>'Gagal menyimpan file gambar di server']);
    }
    return 'uploads/'.$name;
}
function deleteAvatarFile(?string $url): void {
    if(!is_string($url) || !preg_match('/^uploads\/avatar_[a-zA-Z0-9_-]+\.(jpg|jpeg|png|webp)$/D',$url)) return;
    $path=__DIR__.'/'.$url;
    if(is_file($path)) @unlink($path);
}
function isValidImageUrl(string $image): bool {
    if($image==='' || strlen($image)>500) return false;
    $isLocal=(bool)preg_match('/^uploads\/[a-zA-Z0-9_-]+\.(jpg|jpeg|png|webp)$/D',$image);
    $isHttps=filter_var($image,FILTER_VALIDATE_URL)!==false
        && strtolower((string)parse_url($image,PHP_URL_SCHEME))==='https';
    return $isLocal || $isHttps;
}
function attachArticleImages(PDO $db,array $rows): array {
    if(!$rows) return [];
    $ids=array_values(array_unique(array_map(fn($r)=>(int)$r['id'],$rows)));
    $placeholders=implode(',',array_fill(0,count($ids),'?'));
    $stmt=query(
        $db,
        "SELECT article_id,image_url FROM article_images WHERE article_id IN ($placeholders) ORDER BY article_id ASC,sort_order ASC,id ASC",
        $ids
    );
    $grouped=[];
    foreach($stmt->fetchAll() as $img) {
        $grouped[(int)$img['article_id']][]=$img['image_url'];
    }
    foreach($rows as &$r) {
        $imgs=$grouped[(int)$r['id']]??[];
        if(!$imgs && is_string($r['image_url']??null) && trim($r['image_url'])!=='') {
            $imgs=[trim($r['image_url'])];
        }
        $r['images']=$imgs;
        $r['views']=(int)($r['views']??0);
        $r['is_breaking']=(bool)($r['is_breaking']??false);
    }
    unset($r);
    return $rows;
}
function saveArticleImages(PDO $db,int $articleId,array $images): void {
    query($db,'DELETE FROM article_images WHERE article_id=?',[$articleId]);
    $order=0;
    foreach($images as $url) {
        query(
            $db,
            'INSERT INTO article_images(article_id,image_url,sort_order) VALUES(?,?,?)',
            [$articleId,$url,$order]
        );
        $order++;
    }
}
function article(PDO $db,int $id): array {
    $a=query($db,articleSelect().' WHERE a.id=?',[$id])->fetch();
    if(!$a) reply(404,['message'=>'Berita tidak ditemukan']);
    return attachArticleImages($db,[$a])[0];
}
function articleFields(PDO $db,array $b): array {
    $title=field($b,'title'); $content=field($b,'content'); $cat=(int)($b['category_id']??0);
    if(mb_strlen($title)<5 || mb_strlen($title)>180 || mb_strlen($content)<20 || mb_strlen($content)>20000) reply(422,['message'=>'Judul 5–180 dan isi 20–20000 karakter']);
    if(!query($db,'SELECT id FROM categories WHERE id=?',[$cat])->fetch()) reply(422,['message'=>'Kategori tidak valid']);

    $images=[];
    if(array_key_exists('images',$b)) {
        if(!is_array($b['images'])) reply(422,['message'=>'Daftar gambar harus berupa array']);
        foreach($b['images'] as $item) {
            if(!is_string($item)) reply(422,['message'=>'Format URL gambar tidak valid']);
            $url=trim($item);
            if($url==='') continue;
            if(!isValidImageUrl($url)) reply(422,['message'=>'Setiap gambar harus URL HTTPS atau hasil upload lokal']);
            $images[]=$url;
        }
    } else {
        $single=field($b,'image_url');
        if($single!=='') {
            if(!isValidImageUrl($single)) reply(422,['message'=>'Gambar harus URL HTTPS atau hasil upload lokal']);
            $images[]=$single;
        }
    }
    if(count($images)>10) reply(422,['message'=>'Maksimal 10 gambar per berita']);
    $isBreaking=!empty($b['is_breaking'])?1:0;
    return [$cat,$title,$content,$images[0]??null,$images,$isBreaking];
}
function parseCategoryIds(PDO $db,mixed $raw): array {
    if(!is_array($raw)) return [];
    $ids=[];
    foreach($raw as $item) {
        if(is_int($item) || (is_string($item) && ctype_digit($item))) {
            $val=(int)$item;
            if($val>0) $ids[$val]=$val;
        }
    }
    if(!$ids) return [];
    $list=array_values($ids);
    $placeholders=implode(',',array_fill(0,count($list),'?'));
    return array_map('intval',query($db,"SELECT id FROM categories WHERE id IN ($placeholders)",$list)->fetchAll(PDO::FETCH_COLUMN));
}
function notifyMembersForArticle(PDO $db,int $actorId,int $articleId,int $categoryId,string $title,bool $isBreaking): void {
    $rows=query(
        $db,
        "SELECT u.id,COALESCE(p.breaking_enabled,1) AS breaking_enabled,p.category_ids
         FROM users u LEFT JOIN user_notification_prefs p ON p.user_id=u.id
         WHERE u.role='member' AND u.id<>?",
        [$actorId]
    )->fetchAll();
    if(!$rows) return;
    $ins=$db->prepare('INSERT INTO notifications(user_id,actor_id,article_id,comment_id,type,message) VALUES(?,?,?,NULL,?,?)');
    foreach($rows as $row) {
        $cats=is_string($row['category_ids']??null)?json_decode($row['category_ids'],true):[];
        $cats=is_array($cats)?array_map('intval',$cats):[];
        if($isBreaking && (bool)$row['breaking_enabled']) {
            $ins->execute([(int)$row['id'],$actorId,$articleId,'breaking',mb_strimwidth('Breaking News: '.$title,0,255,'...')]);
        } elseif(in_array($categoryId,$cats,true)) {
            $ins->execute([(int)$row['id'],$actorId,$articleId,'new_article',mb_strimwidth('Berita baru: '.$title,0,255,'...')]);
        }
    }
}