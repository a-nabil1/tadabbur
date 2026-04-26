-- Tadabbur Database Schema
-- Enable pgvector extension for embedding storage
CREATE EXTENSION IF NOT EXISTS vector;

-- Surahs metadata table
CREATE TABLE surahs (
  surah_number INTEGER PRIMARY KEY,
  name_arabic TEXT NOT NULL,
  name_english TEXT NOT NULL,
  name_transliteration TEXT NOT NULL,
  ayah_count INTEGER NOT NULL,
  revelation_type TEXT NOT NULL CHECK (revelation_type IN ('meccan', 'medinan'))
);

-- Ayahs table - stores Quran text
CREATE TABLE ayahs (
  id SERIAL PRIMARY KEY,
  surah_number INTEGER NOT NULL REFERENCES surahs(surah_number),
  ayah_number INTEGER NOT NULL,
  arabic_text TEXT NOT NULL,
  translation TEXT NOT NULL,
  UNIQUE(surah_number, ayah_number)
);

-- Tafsir table with embeddings for RAG
CREATE TABLE tafsir (
  id SERIAL PRIMARY KEY,
  surah_number INTEGER NOT NULL,
  ayah_number INTEGER NOT NULL,
  source TEXT NOT NULL CHECK (source IN ('ibn-kathir', 'jalalayn', 'saadi')),
  tafsir_text TEXT NOT NULL,
  embedding vector(1536), -- OpenAI text-embedding-3-small dimension
  UNIQUE(surah_number, ayah_number, source),
  FOREIGN KEY (surah_number, ayah_number) REFERENCES ayahs(surah_number, ayah_number)
);

-- User notes - linked to ayahs
CREATE TABLE user_notes (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  surah_number INTEGER NOT NULL,
  ayah_numbers INTEGER[] NOT NULL, -- Array to support multi-ayah notes
  note_content TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Chat messages for future chat feature
CREATE TABLE chat_messages (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  conversation_id UUID NOT NULL,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  ayah_context JSONB NOT NULL, -- [{surah: 1, ayah: 1}, {surah: 1, ayah: 2}]
  role TEXT NOT NULL CHECK (role IN ('user', 'assistant')),
  content TEXT NOT NULL,
  sources_used TEXT[], -- Track which tafsir sources were cited
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Performance indexes
CREATE INDEX idx_ayahs_surah ON ayahs(surah_number);
CREATE INDEX idx_ayahs_lookup ON ayahs(surah_number, ayah_number);
CREATE INDEX idx_tafsir_lookup ON tafsir(surah_number, ayah_number);
CREATE INDEX idx_tafsir_source ON tafsir(source);
CREATE INDEX idx_notes_user ON user_notes(user_id);
CREATE INDEX idx_notes_surah ON user_notes(surah_number);
CREATE INDEX idx_chat_conversation ON chat_messages(conversation_id);
CREATE INDEX idx_chat_user ON chat_messages(user_id);

-- Vector similarity search index (IVFFlat for pgvector)
-- Note: Run this after data is loaded for better index quality
-- CREATE INDEX idx_tafsir_embedding ON tafsir USING ivfflat (embedding vector_cosine_ops) WITH (lists = 100);

-- Row Level Security policies
ALTER TABLE user_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_messages ENABLE ROW LEVEL SECURITY;

-- Users can only see their own notes
CREATE POLICY "Users can view own notes" ON user_notes
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own notes" ON user_notes
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own notes" ON user_notes
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own notes" ON user_notes
  FOR DELETE USING (auth.uid() = user_id);

-- Users can only see their own chat messages
CREATE POLICY "Users can view own messages" ON chat_messages
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own messages" ON chat_messages
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Public read access to Quran data (no auth required)
ALTER TABLE surahs ENABLE ROW LEVEL SECURITY;
ALTER TABLE ayahs ENABLE ROW LEVEL SECURITY;
ALTER TABLE tafsir ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public read surahs" ON surahs FOR SELECT USING (true);
CREATE POLICY "Public read ayahs" ON ayahs FOR SELECT USING (true);
CREATE POLICY "Public read tafsir" ON tafsir FOR SELECT USING (true);

-- Function for vector similarity search
CREATE OR REPLACE FUNCTION search_tafsir(
  query_embedding vector(1536),
  match_threshold float DEFAULT 0.7,
  match_count int DEFAULT 10
)
RETURNS TABLE (
  id int,
  surah_number int,
  ayah_number int,
  source text,
  tafsir_text text,
  similarity float
)
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN QUERY
  SELECT
    t.id,
    t.surah_number,
    t.ayah_number,
    t.source,
    t.tafsir_text,
    1 - (t.embedding <=> query_embedding) as similarity
  FROM tafsir t
  WHERE 1 - (t.embedding <=> query_embedding) > match_threshold
  ORDER BY t.embedding <=> query_embedding
  LIMIT match_count;
END;
$$;

-- Function to get tafsir for specific ayahs
CREATE OR REPLACE FUNCTION get_tafsir_for_ayahs(
  p_surah int,
  p_ayahs int[]
)
RETURNS TABLE (
  ayah_number int,
  source text,
  tafsir_text text
)
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN QUERY
  SELECT t.ayah_number, t.source, t.tafsir_text
  FROM tafsir t
  WHERE t.surah_number = p_surah
    AND t.ayah_number = ANY(p_ayahs)
  ORDER BY t.ayah_number, t.source;
END;
$$;
