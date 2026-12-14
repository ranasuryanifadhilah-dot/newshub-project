<?php
if ($action === 'upload' && $method === 'POST') {
    requireRole($db, 'admin');
    if (!isset($_FILES['image']) || $_FILES['image']['error'] !== UPLOAD_ERR_OK) {
        reply(422, ['message' => 'File gambar tidak valid atau gagal diunggah']);
    }
    $file = $_FILES['image'];
    if ($file['size'] > 2 * 1024 * 1024) {
        reply(422, ['message' => 'Ukuran gambar maksimal 2 MB']);
    }
    $info = @getimagesize($file['tmp_name']);
    $allowed = [IMAGETYPE_JPEG => 'jpg', IMAGETYPE_PNG => 'png', IMAGETYPE_WEBP => 'webp'];
    if (!$info || !isset($allowed[$info[2]])) {
        reply(422, ['message' => 'Format gambar harus JPG, PNG, atau WEBP']);
    }
    $dir = __DIR__ . '/uploads';
    if (!is_dir($dir)) mkdir($dir, 0755, true);
    $name = date('Ymd_His_') . bin2hex(random_bytes(4)) . '.' . $allowed[$info[2]];
    if (!move_uploaded_file($file['tmp_name'], $dir . '/' . $name)) {
        reply(500, ['message' => 'Gagal menyimpan file gambar di server']);
    }
    reply(201, ['url' => 'uploads/' . $name]);
}