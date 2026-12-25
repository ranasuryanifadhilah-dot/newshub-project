<?php
if($action==='register' && $method==='POST') {
    $b=input(); $name=field($b,'name'); $email=strtolower(field($b,'email')); $pw=is_string($b['password']??null)?$b['password']:'';
    if(mb_strlen($name)<2 || mb_strlen($name)>100 || strlen($email)>190 || !filter_var($email,FILTER_VALIDATE_EMAIL) || !isStrongPassword($pw)) {
        reply(422,['message'=>'Nama 2–100 karakter, email valid, password 8–72 karakter wajib huruf besar, huruf kecil, dan angka']);
    }
    try {query($db,"INSERT INTO users(name,email,password_hash,role) VALUES(?,?,?,'member')",[$name,$email,password_hash($pw,PASSWORD_DEFAULT)]);}
    catch(PDOException $e){if(($e->errorInfo[1]??0)==1062) reply(409,['message'=>'Email sudah terdaftar']); throw $e;}
    reply(201,['message'=>'Registrasi member berhasil']);
}
if($action==='login' && $method==='POST') {
    $b=input(); $pw=is_string($b['password']??null)?$b['password']:'';
    $u=query($db,'SELECT id,name,email,password_hash,role,avatar_url,is_active,muted_until,created_at FROM users WHERE email=?',[strtolower(field($b,'email'))])->fetch();
    if(!$u || !password_verify($pw,$u['password_hash'])) reply(401,['message'=>'Email atau password salah']);
    if(!(bool)$u['is_active']) reply(403,['message'=>'Akun Anda dinonaktifkan oleh redaksi']);
    $u['is_active']=(bool)$u['is_active'];
    $token=bin2hex(random_bytes(32));
    query($db,'INSERT INTO sessions(token_hash,user_id,expires_at) VALUES(?,?,DATE_ADD(NOW(),INTERVAL 7 DAY))',[hash('sha256',$token),$u['id']]);
    unset($u['password_hash']); reply(200,['token'=>$token,'user'=>$u]);
}
if($action==='logout' && $method==='POST') {
    currentUser($db); query($db,'DELETE FROM sessions WHERE token_hash=?',[hash('sha256',$_SERVER['HTTP_X_AUTH_TOKEN'])]); reply(200,['message'=>'Logout berhasil']);
}
if($action==='logout_others' && $method==='POST') {
    $u=currentUser($db);
    $st=query($db,'DELETE FROM sessions WHERE user_id=? AND token_hash<>?',[$u['id'],hash('sha256',$_SERVER['HTTP_X_AUTH_TOKEN'])]);
    reply(200,['message'=>'Sesi perangkat lain diakhiri','revoked_sessions'=>$st->rowCount()]);
}
if($action==='change_password' && $method==='PUT') {
    $u=currentUser($db); $b=input();
    $cur=is_string($b['current_password']??null)?$b['current_password']:'';
    $next=is_string($b['new_password']??null)?$b['new_password']:'';
    if($cur==='') reply(422,['message'=>'Password saat ini wajib diisi']);
    if(!isStrongPassword($next)) reply(422,['message'=>'Password baru 8–72 karakter wajib huruf besar, huruf kecil, dan angka']);
    if($cur===$next) reply(422,['message'=>'Password baru harus berbeda dari password saat ini']);
    $row=query($db,'SELECT password_hash FROM users WHERE id=?',[$u['id']])->fetch();
    if(!$row || !password_verify($cur,$row['password_hash'])) reply(401,['message'=>'Password saat ini salah']);
    query($db,'UPDATE users SET password_hash=? WHERE id=?',[password_hash($next,PASSWORD_DEFAULT),$u['id']]);
    $st=query($db,'DELETE FROM sessions WHERE user_id=? AND token_hash<>?',[$u['id'],hash('sha256',$_SERVER['HTTP_X_AUTH_TOKEN'])]);
    reply(200,['message'=>'Password berhasil diperbarui','revoked_sessions'=>$st->rowCount()]);
}
if($action==='avatar' && $method==='DELETE') {
    $u=currentUser($db);
    deleteAvatarFile($u['avatar_url']??null);
    query($db,'UPDATE users SET avatar_url=NULL WHERE id=?',[$u['id']]);
    $u['avatar_url']=null; reply(200,['data'=>$u,'message'=>'Foto profil dihapus']);
}
if($action==='profile') {
    if($method==='GET') reply(200,['data'=>currentUser($db)]);
    if($method==='PUT') {
        $u=currentUser($db); $name=field(input(),'name');
        if(mb_strlen($name)<2 || mb_strlen($name)>100) reply(422,['message'=>'Nama 2–100 karakter']);
        query($db,'UPDATE users SET name=? WHERE id=?',[$name,$u['id']]); $u['name']=$name; reply(200,['data'=>$u]);
    }
    if($method==='DELETE') {
        $u=currentUser($db);
        if($u['role']==='admin') reply(403,['message'=>'Akun Admin tidak dapat dihapus melalui profil']);
        $b=input(); $pw=is_string($b['password']??null)?$b['password']:'';
        if($pw==='') reply(422,['message'=>'Password konfirmasi wajib diisi']);
        $row=query($db,'SELECT password_hash,avatar_url FROM users WHERE id=?',[$u['id']])->fetch();
        if(!$row || !password_verify($pw,$row['password_hash'])) reply(401,['message'=>'Password konfirmasi salah']);
        deleteAvatarFile($row['avatar_url']??null);
        query($db,"DELETE FROM users WHERE id=? AND role='member'",[$u['id']]);
        reply(200,['message'=>'Akun berhasil dihapus']);
    }
}
