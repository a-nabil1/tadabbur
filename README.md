# Tadabbur

A Quran reflection app that uses classical tafsir (Ibn Kathir, Jalalayn, Sa'di) as the primary source of truth, with AI providing accessibility and clarity for laypeople.

## Philosophy

- All explanations are grounded in trusted classical tafasir
- AI summarizes, organizes, and clarifies — it does not generate independent theological opinions
- RAG (Retrieval-Augmented Generation) architecture ensures every explanation is sourced

## Architecture

```
┌─────────────────┐     ┌─────────────────┐
│   Flutter App   │────▶│    Supabase     │
│   (Mobile)      │     │                 │
└─────────────────┘     │  ┌───────────┐  │
                        │  │ PostgreSQL│  │
                        │  │ + pgvector│  │
                        │  └───────────┘  │
                        │        │        │
                        │  ┌───────────┐  │
                        │  │   Edge    │  │
                        │  │ Functions │──┼──▶ OpenAI GPT-4
                        │  └───────────┘  │
                        └─────────────────┘
```

## Setup

### 1. Supabase Setup

1. Create a new Supabase project at [supabase.com](https://supabase.com)
2. Enable the pgvector extension in SQL editor:
   ```sql
   CREATE EXTENSION IF NOT EXISTS vector;
   ```
3. Run the migration in `supabase/migrations/001_initial_schema.sql`
4. Copy your project URL and keys to `.env`

### 2. Data Ingestion

```bash
cd scripts
pip install -r requirements.txt

# Copy and configure environment
cp ../.env.example ../.env
# Edit .env with your credentials

# Ingest a single surah first to test
python ingest_tafsir.py --surah 1

# Ingest all surahs (takes time due to embedding generation)
python ingest_tafsir.py --all
```

### 3. Deploy Edge Functions

```bash
# Install Supabase CLI
npm install -g supabase

# Login and link project
supabase login
supabase link --project-ref your-project-ref

# Set secrets
supabase secrets set OPENAI_API_KEY=sk-your-key

# Deploy
supabase functions deploy explain
```

### 4. Flutter App

```bash
cd app

# Get dependencies
flutter pub get

# Run with Supabase credentials
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

## Project Structure

```
tadabbur2/
├── supabase/
│   ├── migrations/
│   │   └── 001_initial_schema.sql    # Database schema
│   └── functions/
│       └── explain/
│           └── index.ts              # Explanation API
├── scripts/
│   ├── requirements.txt
│   └── ingest_tafsir.py              # Data ingestion
└── app/
    └── lib/
        ├── main.dart
        ├── config/                    # Configuration
        ├── models/                    # Data models
        ├── services/                  # API services
        ├── providers/                 # State management
        ├── screens/                   # UI screens
        │   ├── quran/                 # Quran reading
        │   └── notes/                 # Notes management
        └── widgets/                   # Reusable widgets
```

## Features

### Core (Implemented)
- [x] Surah list with Arabic/English names
- [x] Ayah reading view with Arabic + translation
- [x] Long-press to select ayahs (multi-select supported)
- [x] Quick explanation mode (concise summary)
- [x] Explore mode (full structured breakdown)
- [x] Notes system with ayah linking
- [x] Notes tab with all user notes

### Planned
- [ ] Chat feature for follow-up questions
- [ ] Search across Quran
- [ ] Bookmarks
- [ ] Reading progress tracking
- [ ] Offline mode

## Tafsir Sources

Data is sourced from [spa5k/tafsir_api](https://github.com/spa5k/tafsir_api):
- **Ibn Kathir** (English abridged)
- **Jalalayn** (English)
- **Sa'di** (Arabic - optional translation layer)
