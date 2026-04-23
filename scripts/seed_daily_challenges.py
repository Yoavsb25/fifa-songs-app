#!/usr/bin/env python3
"""
Seed daily challenge documents into Firestore.

Usage:
    pip install firebase-admin
    python3 scripts/seed_daily_challenges.py --key path/to/serviceAccountKey.json [--days 30] [--start 2026-04-23]

Each document is created at dailyChallenges/{YYYY-MM-DD} with fields:
    song_ids: [str]   - 10 randomly chosen song IDs that have a preview_url
    version:  int     - schema version (currently 1)
"""

import argparse
import json
import random
import sys
from datetime import date, timedelta
from pathlib import Path

try:
    import firebase_admin
    from firebase_admin import credentials, firestore
except ImportError:
    firebase_admin = None  # type: ignore

SONGS_PATH = Path(__file__).parent.parent / "FIFASongsQuiz" / "Resources" / "songs.json"
SONGS_PER_DAY = 10
SCHEMA_VERSION = 1


def load_playable_songs() -> list[str]:
    songs = json.loads(SONGS_PATH.read_text())
    return [s["id"] for s in songs if s.get("preview_url")]


def seed(key_path: str, start: date, days: int, dry_run: bool) -> None:
    playable = load_playable_songs()
    print(f"Loaded {len(playable)} playable songs.")

    if not dry_run:
        if firebase_admin is None:
            print("ERROR: firebase-admin not installed. Run: python3 -m pip install firebase-admin --break-system-packages", file=sys.stderr)
            sys.exit(1)

        cred = credentials.Certificate(key_path)
        firebase_admin.initialize_app(cred)
        db = firestore.client()

    created, skipped = 0, 0
    for i in range(days):
        day = start + timedelta(days=i)
        doc_id = day.isoformat()          # "2026-04-23"
        song_ids = random.sample(playable, SONGS_PER_DAY)
        payload = {"song_ids": song_ids, "version": SCHEMA_VERSION}

        if dry_run:
            print(f"[DRY RUN] {doc_id}: {song_ids}")
            created += 1
            continue

        ref = db.collection("dailyChallenges").document(doc_id)
        snap = ref.get()
        if snap.exists:
            print(f"  SKIP  {doc_id} (already exists)")
            skipped += 1
        else:
            ref.set(payload)
            print(f"  OK    {doc_id}")
            created += 1

    print(f"\nDone — created: {created}, skipped: {skipped}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Seed Firestore daily challenges")
    parser.add_argument("--key", help="Path to Firebase service account JSON key")
    parser.add_argument("--days", type=int, default=30, help="Number of days to seed (default: 30)")
    parser.add_argument("--start", default=date.today().isoformat(), help="Start date YYYY-MM-DD (default: today)")
    parser.add_argument("--dry-run", action="store_true", help="Print documents without writing to Firestore")
    args = parser.parse_args()

    if not args.dry_run and not args.key:
        print("ERROR: --key is required unless --dry-run is used.", file=sys.stderr)
        sys.exit(1)

    start = date.fromisoformat(args.start)
    seed(args.key, start, args.days, args.dry_run)


if __name__ == "__main__":
    main()
