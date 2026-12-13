-- Interview Prep (Senior Java Backend) question bank

CREATE TABLE IF NOT EXISTS interview_questions (
  slug TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  topic TEXT NOT NULL DEFAULT 'core-java',
  kind TEXT NOT NULL DEFAULT 'concept',
  difficulty TEXT NOT NULL DEFAULT 'medium',
  tags_json TEXT NOT NULL DEFAULT '[]',
  spoken_answer TEXT NOT NULL DEFAULT '',
  leetcode_url TEXT,
  complexity TEXT,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  content TEXT NOT NULL DEFAULT ''
);

CREATE INDEX IF NOT EXISTS idx_interview_topic_order ON interview_questions(topic, sort_order);
