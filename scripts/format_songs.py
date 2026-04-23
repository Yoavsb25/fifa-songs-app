#!/usr/bin/env python3
"""
Format raw song data and append new entries to songs.json.

Input format (text file, default: scripts/raw_songs.txt):
    fifa 10:

    Title - Artist
    ...

    fifa 09:
    ...

Era assignment:
    FIFA 98-05 → "early"
    FIFA 06-16 → "golden"
    FIFA 17-21 → "modern"

Usage: python3 scripts/format_songs.py [input_file]
"""
import json
import re
import sys
from pathlib import Path

SONGS_PATH = Path(__file__).parent.parent / "FIFASongsQuiz" / "Resources" / "songs.json"


def slugify(text: str) -> str:
    text = text.lower()
    text = re.sub(r"[^\w\s-]", "", text)
    text = re.sub(r"[\s_]+", "-", text.strip())
    return re.sub(r"-+", "-", text).strip("-")


def parse_year(header: str) -> int:
    m = re.search(r"fifa\s+(\d+)", header.lower())
    if not m:
        raise ValueError(f"Cannot parse year: {header!r}")
    n = int(m.group(1))
    if n >= 1990:
        return n
    if n >= 50:
        return 1900 + n
    return 2000 + n


def era_for_year(year: int) -> str:
    if year <= 2005:
        return "early"
    if year <= 2016:
        return "golden"
    return "modern"


def make_id(artist: str, title: str, year: int) -> str:
    clean = re.sub(r"\s*\(.*?\)", "", artist).strip()
    clean = re.split(r",\s*|ft\.|feat\.", clean, flags=re.IGNORECASE)[0].strip()
    return f"{slugify(clean)}-{slugify(title)}-{year}"


def main() -> None:
    input_path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent / "raw_songs.txt"

    songs: list[dict] = json.loads(SONGS_PATH.read_text(encoding="utf-8"))

    # Deduplicate by (title, year) — same song shouldn't appear twice in the same year
    existing_by_title_year: set[tuple[str, int]] = set()
    for s in songs:
        for yr in s["fifa_years"]:
            existing_by_title_year.add((s["title"].lower(), yr))

    existing_ids: set[str] = {s["id"] for s in songs}

    current_year: int | None = None
    new_songs: list[dict] = []
    skipped = 0

    for line in input_path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line:
            continue
        if re.match(r"^fifa\s+\d{2,4}:", line, re.IGNORECASE):
            current_year = parse_year(line)
            continue
        if current_year is None:
            continue

        parts = line.split(" - ", 1)
        if len(parts) != 2:
            print(f"  WARN cannot parse: {line!r}")
            continue

        title, artist = parts[0].strip(), parts[1].strip()
        key = (title.lower(), current_year)

        if key in existing_by_title_year:
            skipped += 1
            continue

        song_id = make_id(artist, title, current_year)
        base_id, counter = song_id, 2
        while song_id in existing_ids:
            song_id = f"{base_id}-{counter}"
            counter += 1

        entry: dict = {
            "id": song_id,
            "title": title,
            "artist": artist,
            "fifa_years": [current_year],
            "preview_url": "",
            "apple_music_id": "",
            "spotify_id": None,
            "era": era_for_year(current_year),
        }
        new_songs.append(entry)
        existing_by_title_year.add(key)
        existing_ids.add(song_id)

    songs.extend(new_songs)
    SONGS_PATH.write_text(json.dumps(songs, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"Added {len(new_songs)} songs, skipped {skipped} duplicates. Total: {len(songs)}")


if __name__ == "__main__":
    main()
