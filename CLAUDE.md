# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Tadabbur is a Quran reflection app using RAG architecture with classical tafsir (Ibn Kathir, Jalalayn, Sa'di) as the source of truth. AI summarizes and clarifies tafsir content but never generates independent theological opinions.

## Tech Stack

- **Backend:** Supabase (PostgreSQL + pgvector for embeddings)
- **Frontend:** Flutter (mobile-first)
- **AI:** OpenAI GPT-4 for explanation generation, text-embedding-3-small for retrieval
- **Data Source:** spa5k/tafsir_api

## Commands

### Data Ingestion
```bash
cd scripts
pip install -r requirements.txt
python ingest_tafsir.py --surah 1       # Single surah
python ingest_tafsir.py --all           # All surahs
python ingest_tafsir.py --skip-embeddings  # Without embeddings
```

### Supabase Edge Functions
```bash
supabase functions deploy explain
supabase functions serve explain --env-file .env  # Local testing
```

### Flutter App
```bash
cd app
flutter pub get
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

## Architecture

```
User selects ayahs → POST to /explain
  → Fetch tafsir from PostgreSQL
  → Build context with all tafsir sources
  → Send to GPT-4 with grounding system prompt
  → Return structured JSON explanation
```

### Key Constraint
The explanation agent's system prompt strictly forbids generating theological opinions. All responses must cite which tafsir source (Ibn Kathir, Jalalayn, Sa'di) the information comes from.

## Database Schema

- `surahs` - Surah metadata (114 rows)
- `ayahs` - Arabic text + translation (6236 rows)
- `tafsir` - Tafsir text + embeddings per ayah per source
- `user_notes` - User notes linked to ayah ranges
- `chat_messages` - For future chat feature

Vector search via `search_tafsir(embedding, threshold, count)` RPC function.

## Flutter State Management

Uses Provider pattern:
- `QuranProvider` - Surah/ayah data
- `SelectionProvider` - Multi-ayah selection state
- `NotesProvider` - User notes CRUD

## File Locations

- Database schema: `supabase/migrations/001_initial_schema.sql`
- Edge function: `supabase/functions/explain/index.ts`
- System prompts: Defined in edge function (lines 10-35)
- Flutter entry: `app/lib/main.dart`
- Quran reading: `app/lib/screens/quran/surah_screen.dart`
