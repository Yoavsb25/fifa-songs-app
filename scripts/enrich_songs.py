#!/usr/bin/env python3
"""Enriches songs.json with Apple Music preview URLs via iTunes Search API.

Usage: python3 scripts/enrich_songs.py
Requires: Python 3.9+, no external dependencies.
"""

import json
import time
import urllib.parse
import urllib.request
from pathlib import Path

SONGS_PATH = Path(__file__).parent.parent / "FIFASongsQuiz" / "Resources" / "songs.json"
SLEEP_BETWEEN = 2.0  # seconds — stay well under iTunes rate limits


def search_itunes(artist: str, title: str) -> dict | None:
    query = urllib.parse.quote(f"{artist} {title}")
    url = f"https://itunes.apple.com/search?term={query}&entity=song&limit=5&media=music"
    try:
        with urllib.request.urlopen(url, timeout=10) as response:
            data = json.loads(response.read())
    except Exception as e:
        print(f"  ✗ API error: {e}")
        return None

    results = data.get("results", [])
    if not results:
        return None

    artist_lower = artist.lower()
    for result in results:
        result_artist = result.get("artistName", "").lower()
        if artist_lower in result_artist or result_artist in artist_lower:
            return result

    return results[0]


def main() -> None:
    songs: list[dict] = json.loads(SONGS_PATH.read_text(encoding="utf-8"))
    total = len(songs)
    newly_enriched = 0
    already_had = 0
    failed: list[str] = []

    for i, song in enumerate(songs):
        if song.get("preview_url"):
            already_had += 1
            continue

        label = f"{song['artist']} — {song['title']}"
        print(f"[{i+1:3}/{total}] {label}", end=" ... ", flush=True)

        result = search_itunes(song["artist"], song["title"])

        if result and result.get("previewUrl"):
            song["preview_url"] = result["previewUrl"]
            song["apple_music_id"] = str(result.get("trackId", ""))
            newly_enriched += 1
            print("✓")
        else:
            failed.append(label)
            print("✗ no preview")

        time.sleep(SLEEP_BETWEEN)

    SONGS_PATH.write_text(
        json.dumps(songs, indent=2, ensure_ascii=False), encoding="utf-8"
    )

    total_with_preview = sum(1 for s in songs if s.get("preview_url"))
    pct = total_with_preview / total * 100
    print(f"\n{'─' * 55}")
    print(f"✓ {total_with_preview}/{total} songs have preview URLs ({pct:.1f}%)")
    if already_had:
        print(f"  {already_had} already had URLs (skipped)")
    print(f"  {newly_enriched} newly enriched this run")
    if failed:
        print(f"\n✗ {len(failed)} songs with no preview found:")
        for f in failed:
            print(f"  · {f}")
    if pct < 70:
        print("\n⚠ Coverage below 70% — consider Spotify fallback (see ROADMAP.md)")


if __name__ == "__main__":
    main()
