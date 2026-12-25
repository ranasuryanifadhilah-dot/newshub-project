<?php
if ($action === 'upload' && $method === 'POST') {
    requireRole($db, 'admin');
    reply(201, ['url' => saveImageUpload()]);
}
if ($action === 'upload_avatar' && $method === 'POST') {
    $u = currentUser($db);
    $url = saveImageUpload('avatar_');
    deleteAvatarFile($u['avatar_url'] ?? null);
    query($db, 'UPDATE users SET avatar_url=? WHERE id=?', [$url, $u['id']]);
    $u['avatar_url'] = $url;
    reply(200, ['data' => $u, 'message' => 'Foto profil diperbarui']);
}