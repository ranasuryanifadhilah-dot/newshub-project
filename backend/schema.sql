-- Database baru agar versi praktikum lama tidak tertimpa.
CREATE DATABASE IF NOT EXISTS newshub_rbac CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE newshub_rbac;
CREATE TABLE IF NOT EXISTS users (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 name VARCHAR(100) NOT NULL, email VARCHAR(190) NOT NULL UNIQUE,
 password_hash VARCHAR(255) NOT NULL,
 role ENUM('admin','member') NOT NULL DEFAULT 'member',
 avatar_url VARCHAR(500) NULL,
 is_active TINYINT(1) NOT NULL DEFAULT 1,
 muted_until DATETIME NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS sessions (
 token_hash CHAR(64) PRIMARY KEY, user_id INT UNSIGNED NOT NULL,
 expires_at DATETIME NOT NULL,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS categories (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 name VARCHAR(60) NOT NULL UNIQUE
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS articles (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 category_id INT UNSIGNED NOT NULL, author_id INT UNSIGNED NOT NULL,
 title VARCHAR(180) NOT NULL, content TEXT NOT NULL,
 image_url VARCHAR(500),
 views INT UNSIGNED NOT NULL DEFAULT 0,
 is_breaking TINYINT(1) NOT NULL DEFAULT 0,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 FOREIGN KEY(category_id) REFERENCES categories(id) ON DELETE RESTRICT,
 FOREIGN KEY(author_id) REFERENCES users(id) ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS comments (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 user_id INT UNSIGNED NOT NULL, article_id INT UNSIGNED NOT NULL,
 parent_id INT UNSIGNED NULL,
 comment VARCHAR(1000) NOT NULL,
 status ENUM('visible','hidden') NOT NULL DEFAULT 'visible',
 hidden_reason ENUM('none','auto','admin') NOT NULL DEFAULT 'none',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(article_id) REFERENCES articles(id) ON DELETE CASCADE,
 FOREIGN KEY(parent_id) REFERENCES comments(id) ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS article_images (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 article_id INT UNSIGNED NOT NULL,
 image_url VARCHAR(500) NOT NULL,
 sort_order INT NOT NULL DEFAULT 0,
 FOREIGN KEY(article_id) REFERENCES articles(id) ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS comment_likes (
 comment_id INT UNSIGNED NOT NULL,
 user_id INT UNSIGNED NOT NULL,
 PRIMARY KEY(comment_id,user_id),
 FOREIGN KEY(comment_id) REFERENCES comments(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS notifications (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 user_id INT UNSIGNED NOT NULL,
 actor_id INT UNSIGNED NOT NULL,
 article_id INT UNSIGNED NOT NULL,
 comment_id INT UNSIGNED NULL,
 type ENUM('reply','comment_like','new_article','breaking') NOT NULL,
 message VARCHAR(255) NOT NULL,
 is_read TINYINT(1) NOT NULL DEFAULT 0,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(actor_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(article_id) REFERENCES articles(id) ON DELETE CASCADE,
 FOREIGN KEY(comment_id) REFERENCES comments(id) ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS comment_reports (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 comment_id INT UNSIGNED NOT NULL,
 reporter_id INT UNSIGNED NOT NULL,
 reason VARCHAR(60) NOT NULL,
 note VARCHAR(300) NOT NULL DEFAULT '',
 status ENUM('open','resolved','dismissed') NOT NULL DEFAULT 'open',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY uniq_comment_reporter (comment_id, reporter_id),
 FOREIGN KEY(comment_id) REFERENCES comments(id) ON DELETE CASCADE,
 FOREIGN KEY(reporter_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS user_notification_prefs (
 user_id INT UNSIGNED PRIMARY KEY,
 breaking_enabled TINYINT(1) NOT NULL DEFAULT 1,
 category_ids TEXT NOT NULL,
 updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS reactions (
 user_id INT UNSIGNED NOT NULL, article_id INT UNSIGNED NOT NULL,
 reaction_type ENUM('like','dislike') NOT NULL,
 PRIMARY KEY(user_id,article_id),
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(article_id) REFERENCES articles(id) ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS bookmarks (
 user_id INT UNSIGNED NOT NULL, article_id INT UNSIGNED NOT NULL,
 PRIMARY KEY(user_id,article_id),
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(article_id) REFERENCES articles(id) ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE USER IF NOT EXISTS 'newshub_app'@'localhost' IDENTIFIED BY 'NewsHubLab_2026!';
CREATE USER IF NOT EXISTS 'newshub_app'@'127.0.0.1' IDENTIFIED BY 'NewsHubLab_2026!';
GRANT SELECT,INSERT,UPDATE,DELETE ON newshub_rbac.* TO 'newshub_app'@'localhost';
GRANT SELECT,INSERT,UPDATE,DELETE ON newshub_rbac.* TO 'newshub_app'@'127.0.0.1';
INSERT IGNORE INTO categories(name) VALUES ('Teknologi'),('Pendidikan'),('Kesehatan'),('Olahraga'),('Gaya Hidup');
INSERT IGNORE INTO users(name,email,password_hash,role) VALUES ('Redaksi NewsHub','admin@example.com','$2y$12$tWP31EAYKP3pftXPiSniU.ax4WnJxKmRJ7qhCThIbZoTZDIKzUY72','admin'),('Pembaca Demo','member@example.com','$2y$12$tWP31EAYKP3pftXPiSniU.ax4WnJxKmRJ7qhCThIbZoTZDIKzUY72','member');
-- Seluruh judul dan isi berikut merupakan konten simulasi praktikum.
INSERT INTO articles(category_id,author_id,title,content,image_url)
SELECT c.id,u.id,'AI dan masa depan pembelajaran','Teknologi kecerdasan buatan membuka peluang pembelajaran yang lebih adaptif. Mahasiswa dapat mengeksplorasi konsep, berlatih, dan mengevaluasi hasil secara mandiri. Literasi digital diperlukan agar informasi dapat diperiksa secara kritis.','https://images.unsplash.com/photo-1518770660439-4636190af475?w=900' FROM categories c CROSS JOIN users u WHERE c.name='Teknologi' AND u.email='admin@example.com' AND NOT EXISTS (SELECT 1 FROM articles WHERE title='AI dan masa depan pembelajaran');
INSERT INTO articles(category_id,author_id,title,content,image_url)
SELECT c.id,u.id,'Ruang belajar dan budaya membaca','Kebiasaan membaca dapat dikembangkan melalui kegiatan sederhana. Komunitas literasi memberi ruang bagi mahasiswa untuk bertukar gagasan, mendiskusikan bacaan, dan memperluas pengetahuan.','https://images.unsplash.com/photo-1507842217343-583bb7270b66?w=900' FROM categories c CROSS JOIN users u WHERE c.name='Pendidikan' AND u.email='admin@example.com' AND NOT EXISTS (SELECT 1 FROM articles WHERE title='Ruang belajar dan budaya membaca');
INSERT INTO articles(category_id,author_id,title,content,image_url)
SELECT c.id,u.id,'Aktif bergerak di tengah kesibukan kuliah','Berjalan kaki dan mengambil jeda dari aktivitas duduk merupakan contoh kebiasaan yang dapat disesuaikan dengan kondisi masing-masing. Aktivitas ringan dapat menjadi bagian dari rutinitas mahasiswa.','https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=900' FROM categories c CROSS JOIN users u WHERE c.name='Kesehatan' AND u.email='admin@example.com' AND NOT EXISTS (SELECT 1 FROM articles WHERE title='Aktif bergerak di tengah kesibukan kuliah');