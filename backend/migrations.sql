-- Jalankan sekali di database newshub_rbac yang sudah ada (via phpMyAdmin / akun root MySQL).
USE newshub_rbac;

ALTER TABLE articles
  ADD COLUMN views INT UNSIGNED NOT NULL DEFAULT 0,
  ADD COLUMN is_breaking TINYINT(1) NOT NULL DEFAULT 0;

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

ALTER TABLE notifications
  MODIFY COLUMN type ENUM('reply','comment_like','new_article','breaking') NOT NULL;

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

ALTER TABLE users
  ADD COLUMN is_active TINYINT(1) NOT NULL DEFAULT 1,
  ADD COLUMN muted_until DATETIME NULL;

ALTER TABLE comments
  ADD COLUMN status ENUM('visible','hidden') NOT NULL DEFAULT 'visible',
  ADD COLUMN hidden_reason ENUM('none','auto','admin') NOT NULL DEFAULT 'none';

ALTER TABLE users
  ADD COLUMN avatar_url VARCHAR(500) NULL;
