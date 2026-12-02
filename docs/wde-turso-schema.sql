-- Candidate schema for a read-only Salesforce Connect external object.
-- Run only in your intended Turso database after reviewing the migration.
-- Keep each content cell at or below 32,000 characters to fit the Salesforce column.
CREATE TABLE IF NOT EXISTS wde_transcript_chunks (
    id TEXT PRIMARY KEY NOT NULL,
    source_id TEXT NOT NULL,
    chunk_index INTEGER NOT NULL CHECK (chunk_index >= 0),
    content TEXT NOT NULL CHECK (length(content) <= 32000),
    UNIQUE(source_id, chunk_index)
);
CREATE INDEX IF NOT EXISTS idx_wde_transcript_chunks_source
    ON wde_transcript_chunks (source_id, chunk_index);
