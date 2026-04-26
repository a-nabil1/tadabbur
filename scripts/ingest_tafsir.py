"""
Tadabbur - Tafsir Data Ingestion Script

Fetches Quran ayahs and tafsir from spa5k/tafsir_api and loads them into Supabase.
Generates embeddings using OpenAI for RAG retrieval.

Usage:
    python ingest_tafsir.py --surah 1          # Ingest single surah
    python ingest_tafsir.py --all              # Ingest all 114 surahs
    python ingest_tafsir.py --surah 1 --skip-embeddings  # Skip embedding generation
"""

import os
import json
import argparse
import time
from typing import Optional
import httpx
from dotenv import load_dotenv
from supabase import create_client, Client
from openai import OpenAI

load_dotenv()

# Configuration
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_KEY = os.getenv("SUPABASE_SERVICE_ROLE_KEY")
OPENAI_API_KEY = os.getenv("OPENAI_API_KEY")

# Tafsir API base URL (using jsDelivr CDN)
TAFSIR_API_BASE = "https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir"

# Quran text API for Arabic and translation
QURAN_API_BASE = "https://api.alquran.cloud/v1"

# Tafsir editions to fetch
TAFSIR_EDITIONS = {
    "ibn-kathir": "en-tafisr-ibn-kathir",
    "jalalayn": "en-al-jalalayn",
    "saadi": "ar-tafsir-al-saddi",
}

# Surah metadata
SURAH_INFO = [
    {"number": 1, "name_arabic": "الفاتحة", "name_english": "The Opening", "name_transliteration": "Al-Fatihah", "ayah_count": 7, "revelation_type": "meccan"},
    {"number": 2, "name_arabic": "البقرة", "name_english": "The Cow", "name_transliteration": "Al-Baqarah", "ayah_count": 286, "revelation_type": "medinan"},
    {"number": 3, "name_arabic": "آل عمران", "name_english": "Family of Imran", "name_transliteration": "Ali 'Imran", "ayah_count": 200, "revelation_type": "medinan"},
    {"number": 4, "name_arabic": "النساء", "name_english": "The Women", "name_transliteration": "An-Nisa", "ayah_count": 176, "revelation_type": "medinan"},
    {"number": 5, "name_arabic": "المائدة", "name_english": "The Table Spread", "name_transliteration": "Al-Ma'idah", "ayah_count": 120, "revelation_type": "medinan"},
    {"number": 6, "name_arabic": "الأنعام", "name_english": "The Cattle", "name_transliteration": "Al-An'am", "ayah_count": 165, "revelation_type": "meccan"},
    {"number": 7, "name_arabic": "الأعراف", "name_english": "The Heights", "name_transliteration": "Al-A'raf", "ayah_count": 206, "revelation_type": "meccan"},
    {"number": 8, "name_arabic": "الأنفال", "name_english": "The Spoils of War", "name_transliteration": "Al-Anfal", "ayah_count": 75, "revelation_type": "medinan"},
    {"number": 9, "name_arabic": "التوبة", "name_english": "The Repentance", "name_transliteration": "At-Tawbah", "ayah_count": 129, "revelation_type": "medinan"},
    {"number": 10, "name_arabic": "يونس", "name_english": "Jonah", "name_transliteration": "Yunus", "ayah_count": 109, "revelation_type": "meccan"},
    # ... Add remaining surahs (abbreviated for space - full list would include all 114)
]


def get_full_surah_info():
    """Fetch complete surah metadata from Quran API."""
    response = httpx.get(f"{QURAN_API_BASE}/surah")
    if response.status_code == 200:
        data = response.json()
        return [
            {
                "surah_number": s["number"],
                "name_arabic": s["name"],
                "name_english": s["englishName"],
                "name_transliteration": s["englishNameTranslation"],
                "ayah_count": s["numberOfAyahs"],
                "revelation_type": s["revelationType"].lower()
            }
            for s in data["data"]
        ]
    return None


def fetch_quran_text(surah_number: int) -> dict:
    """Fetch Arabic text and English translation for a surah."""
    # Fetch Arabic
    arabic_response = httpx.get(f"{QURAN_API_BASE}/surah/{surah_number}/ar.alafasy")
    translation_response = httpx.get(f"{QURAN_API_BASE}/surah/{surah_number}/en.sahih")

    if arabic_response.status_code != 200 or translation_response.status_code != 200:
        raise Exception(f"Failed to fetch Quran text for surah {surah_number}")

    arabic_data = arabic_response.json()["data"]["ayahs"]
    translation_data = translation_response.json()["data"]["ayahs"]

    ayahs = []
    for ar, tr in zip(arabic_data, translation_data):
        ayahs.append({
            "surah_number": surah_number,
            "ayah_number": ar["numberInSurah"],
            "arabic_text": ar["text"],
            "translation": tr["text"]
        })

    return ayahs


def fetch_tafsir(edition: str, surah_number: int) -> list:
    """Fetch tafsir for a surah from spa5k/tafsir_api."""
    url = f"{TAFSIR_API_BASE}/{edition}/{surah_number}.json"

    try:
        response = httpx.get(url, timeout=30.0)
        if response.status_code == 200:
            data = response.json()
            # Handle different response formats
            if isinstance(data, dict) and "ayahs" in data:
                return data["ayahs"]
            elif isinstance(data, list):
                return data
            else:
                return []
    except Exception as e:
        print(f"  Warning: Could not fetch {edition} for surah {surah_number}: {e}")
        return []

    return []


def generate_embedding(text: str, openai_client: OpenAI) -> list:
    """Generate embedding using OpenAI text-embedding-3-small."""
    # Truncate very long texts to avoid token limits
    max_chars = 8000
    if len(text) > max_chars:
        text = text[:max_chars]

    response = openai_client.embeddings.create(
        model="text-embedding-3-small",
        input=text
    )
    return response.data[0].embedding


def ingest_surah(
    supabase: Client,
    openai_client: Optional[OpenAI],
    surah_number: int,
    skip_embeddings: bool = False
):
    """Ingest a single surah with all its tafsir."""
    print(f"\n{'='*50}")
    print(f"Processing Surah {surah_number}")
    print(f"{'='*50}")

    # Fetch Quran text
    print("  Fetching Quran text...")
    ayahs = fetch_quran_text(surah_number)

    # Insert ayahs
    print(f"  Inserting {len(ayahs)} ayahs...")
    supabase.table("ayahs").upsert(ayahs, on_conflict="surah_number,ayah_number").execute()

    # Fetch and insert tafsir for each source
    for source_key, edition in TAFSIR_EDITIONS.items():
        print(f"  Fetching tafsir: {source_key}...")
        tafsir_data = fetch_tafsir(edition, surah_number)

        if not tafsir_data:
            print(f"    No data found for {source_key}")
            continue

        tafsir_records = []
        for item in tafsir_data:
            # Handle different data structures
            ayah_num = item.get("ayah") or item.get("verse") or item.get("number")
            tafsir_text = item.get("text") or item.get("tafsir") or ""

            if not ayah_num or not tafsir_text:
                continue

            record = {
                "surah_number": surah_number,
                "ayah_number": int(ayah_num),
                "source": source_key,
                "tafsir_text": tafsir_text,
            }

            # Generate embedding if not skipped
            if not skip_embeddings and openai_client:
                try:
                    record["embedding"] = generate_embedding(tafsir_text, openai_client)
                except Exception as e:
                    print(f"    Warning: Could not generate embedding for ayah {ayah_num}: {e}")

            tafsir_records.append(record)

        if tafsir_records:
            print(f"    Inserting {len(tafsir_records)} tafsir records...")
            # Insert in batches to avoid payload limits
            batch_size = 50
            for i in range(0, len(tafsir_records), batch_size):
                batch = tafsir_records[i:i + batch_size]
                supabase.table("tafsir").upsert(
                    batch,
                    on_conflict="surah_number,ayah_number,source"
                ).execute()
                time.sleep(0.1)  # Rate limiting

    print(f"  Completed surah {surah_number}")


def main():
    parser = argparse.ArgumentParser(description="Ingest Quran tafsir data into Supabase")
    parser.add_argument("--surah", type=int, help="Specific surah number to ingest")
    parser.add_argument("--all", action="store_true", help="Ingest all 114 surahs")
    parser.add_argument("--skip-embeddings", action="store_true", help="Skip embedding generation")
    parser.add_argument("--surahs-only", action="store_true", help="Only insert surah metadata")
    args = parser.parse_args()

    if not SUPABASE_URL or not SUPABASE_KEY:
        print("Error: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY must be set in .env")
        return

    # Initialize clients
    supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

    openai_client = None
    if not args.skip_embeddings and OPENAI_API_KEY:
        openai_client = OpenAI(api_key=OPENAI_API_KEY)
    elif not args.skip_embeddings:
        print("Warning: OPENAI_API_KEY not set, skipping embeddings")
        args.skip_embeddings = True

    # Insert surah metadata first
    print("Fetching and inserting surah metadata...")
    surah_info = get_full_surah_info()
    if surah_info:
        supabase.table("surahs").upsert(surah_info, on_conflict="surah_number").execute()
        print(f"Inserted {len(surah_info)} surahs")

    if args.surahs_only:
        return

    # Determine which surahs to process
    if args.surah:
        surahs_to_process = [args.surah]
    elif args.all:
        surahs_to_process = list(range(1, 115))
    else:
        print("Specify --surah N or --all")
        return

    # Process surahs
    for surah_num in surahs_to_process:
        try:
            ingest_surah(supabase, openai_client, surah_num, args.skip_embeddings)
        except Exception as e:
            print(f"Error processing surah {surah_num}: {e}")
            continue

    print("\n" + "="*50)
    print("Ingestion complete!")
    print("="*50)


if __name__ == "__main__":
    main()
