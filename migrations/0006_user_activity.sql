-- Per-account interview progress + activity log for the personal dashboard.
CREATE TABLE IF NOT EXISTS user_interview_marks (
  user_id TEXT NOT NULL,
  slug TEXT NOT NULL,
  mark TEXT NOT NULL CHECK (mark IN ('known', 'review')),
  updated_at TEXT NOT NULL,
  PRIMARY KEY (user_id, slug)
);

CREATE TABLE IF NOT EXISTS user_activity (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id TEXT NOT NULL,
  kind TEXT NOT NULL,
  ref TEXT NOT NULL,
  detail TEXT,
  created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_user_activity_user_time ON user_activity(user_id, created_at);
