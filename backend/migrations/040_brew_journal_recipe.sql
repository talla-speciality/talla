ALTER TABLE brew_journal_entries ADD COLUMN IF NOT EXISTS recipe JSONB;
