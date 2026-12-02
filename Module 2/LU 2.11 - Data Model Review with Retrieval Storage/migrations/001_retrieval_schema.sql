-- migrations/001_retrieval_schema.sql
--
-- Incident retrieval storage for the "similar past incidents" AI feature.
-- incidents is the source of truth; incident_chunks is derived retrieval data.

CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE incidents (
  id          BIGSERIAL PRIMARY KEY,
  title       TEXT NOT NULL,
  description TEXT NOT NULL,
  team_id     BIGINT NOT NULL,
  severity    TEXT NOT NULL CHECK (severity IN ('P1','P2','P3','P4')),
  status      TEXT NOT NULL CHECK (status IN ('open','ack','resolved','closed')) DEFAULT 'open',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE incident_chunks (
  id          BIGSERIAL PRIMARY KEY,
  incident_id BIGINT NOT NULL REFERENCES incidents(id) ON DELETE CASCADE,
  chunk_text  TEXT NOT NULL,                 -- the source text that was embedded
  embedding   vector(1536) NOT NULL,         -- pgvector embedding
  team_id     BIGINT NOT NULL,               -- denormalised filter metadata
  severity    TEXT NOT NULL,                 -- denormalised filter metadata
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ANN index: serves "3 most similar past incidents" on every incident open
CREATE INDEX idx_incident_chunks_embedding
  ON incident_chunks USING hnsw (embedding vector_cosine_ops);

-- B-tree index: serves re-embedding and cascade-delete lookups by incident
CREATE INDEX idx_incident_chunks_incident_id
  ON incident_chunks (incident_id);
