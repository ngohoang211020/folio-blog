-- Interview Radar: review workflow for auto-imported questions.
-- Existing (curated/seeded) rows default to 'published'.
ALTER TABLE interview_questions ADD COLUMN status TEXT NOT NULL DEFAULT 'published';
ALTER TABLE interview_questions ADD COLUMN source_url TEXT;
ALTER TABLE interview_questions ADD COLUMN source_name TEXT;
ALTER TABLE interview_questions ADD COLUMN auto_generated INTEGER NOT NULL DEFAULT 0;
CREATE INDEX IF NOT EXISTS idx_interview_status ON interview_questions(status, created_at);
