-- Folio Cloudflare D1 Schema (SQLite)

CREATE TABLE IF NOT EXISTS categories (
  slug TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  color TEXT NOT NULL DEFAULT '#6366f1',
  icon TEXT NOT NULL DEFAULT 'folder',
  sort_order INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS posts (
  slug TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  excerpt TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT 'backend',
  tags_json TEXT NOT NULL DEFAULT '[]',
  cover_image TEXT,
  status TEXT NOT NULL DEFAULT 'published',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  reading_time INTEGER NOT NULL DEFAULT 1,
  badges_json TEXT NOT NULL DEFAULT '[]',
  featured INTEGER NOT NULL DEFAULT 0,
  series TEXT,
  part INTEGER,
  lang TEXT NOT NULL DEFAULT 'en',
  translation_slug TEXT,
  source_url TEXT,
  source_name TEXT,
  auto_fetched INTEGER NOT NULL DEFAULT 0,
  content TEXT NOT NULL DEFAULT ''
);

CREATE INDEX IF NOT EXISTS idx_posts_status_created ON posts(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_posts_category ON posts(category);
CREATE INDEX IF NOT EXISTS idx_posts_series ON posts(series, part);

CREATE TABLE IF NOT EXISTS books (
  slug TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  subtitle TEXT NOT NULL DEFAULT '',
  description TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT 'system-design',
  tags_json TEXT NOT NULL DEFAULT '[]',
  cover_image TEXT,
  accent_color TEXT NOT NULL DEFAULT '#c85a32',
  status TEXT NOT NULL DEFAULT 'published',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  chapter_order_json TEXT NOT NULL DEFAULT '[]'
);

CREATE TABLE IF NOT EXISTS book_chapters (
  book_slug TEXT NOT NULL,
  slug TEXT NOT NULL,
  title TEXT NOT NULL,
  part TEXT NOT NULL DEFAULT 'Chapters',
  chapter_order INTEGER NOT NULL DEFAULT 1,
  excerpt TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'published',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  reading_time INTEGER NOT NULL DEFAULT 1,
  badges_json TEXT NOT NULL DEFAULT '[]',
  content TEXT NOT NULL DEFAULT '',
  PRIMARY KEY (book_slug, slug),
  FOREIGN KEY (book_slug) REFERENCES books(slug) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_chapters_book_order ON book_chapters(book_slug, chapter_order);

CREATE TABLE IF NOT EXISTS media_items (
  rel_path TEXT PRIMARY KEY,
  filename TEXT NOT NULL,
  url TEXT NOT NULL,
  type TEXT NOT NULL,
  size INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL,
  title TEXT,
  category TEXT,
  description TEXT
);

CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,
  username TEXT NOT NULL UNIQUE,
  display_name TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  salt TEXT NOT NULL,
  created_at TEXT NOT NULL,
  preferences_json TEXT NOT NULL,
  progress_json TEXT NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS idx_users_username ON users(username);

CREATE TABLE IF NOT EXISTS radar_state (
  id TEXT PRIMARY KEY,
  config_json TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS app_meta (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
