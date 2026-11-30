-- Local embeddings via an OpenAI-compatible gateway (LiteLLM), 1024 dimensions.
--
-- Parallel to chunks_openai3small (1536d) and chunks_ollama_nomic (768d). The
-- embeddings migrations anticipated exactly this: "Add future models by adding
-- a new table + index; no migration of existing data needed." Neither existing
-- path is touched — a workspace simply uses whichever provider is configured
-- (BRAIN_EMBED_PROVIDER), and search/context_pack join the matching table.
--
-- Dimension is pinned to 1024 to match perplexity-ai/pplx-embed-context-v1-0.6b
-- (served by LiteLLM). Swap the model only if it also emits 1024d, or add a new
-- table + migration for a different dimension.
--
-- Idempotent: safe to run more than once.

CREATE TABLE IF NOT EXISTS chunks_litellm (
  chunk_id   uuid PRIMARY KEY REFERENCES chunks(chunk_id) ON DELETE CASCADE,
  embedding  vector(1024) NOT NULL
);

CREATE INDEX IF NOT EXISTS chunks_litellm_embedding_idx
  ON chunks_litellm USING hnsw (embedding vector_cosine_ops);

-- Register the model (model_id PK, dimension, active). ON CONFLICT keeps reruns
-- safe and avoids clobbering a manually-toggled `active` flag.
INSERT INTO embedding_models (model_id, dimension, active)
VALUES ('litellm-pplx-embed-context-v1-0.6b', 1024, true)
ON CONFLICT (model_id) DO NOTHING;
