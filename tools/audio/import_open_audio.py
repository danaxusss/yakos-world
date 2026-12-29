#!/usr/bin/env python3
"""Download and convert the openly licensed songs and music listed in
assets/content/credits/credits.json.

Run from the repository root:

    python3 -I tools/audio/import_open_audio.py [--cache DIR] [--only NAME]

Each entry with a "download" URL is fetched once into the cache folder (default
/tmp/open-audio-cache, so a re-run does not hit the servers again). A URL
ending in "#member" is a zip file; that member is used. The audio is then
converted with ffmpeg to a mono 96 kbps MP3 with levelled volume, played
"repeat" times if the credit says so, and written to the credit's file.

A credit with "cuts" holds several songs cut out of longer recordings: it maps
each file to [download URL, start second, end second].

Wikimedia Commons rate-limits quickly: if a download fails with 429, wait a
few minutes and run again. Needs ffmpeg.
"""

import argparse
import json
import os
import subprocess
import sys
import time
import urllib.parse
import urllib.request
import zipfile

CREDITS = "assets/content/credits/credits.json"
USER_AGENT = (
    "YakosWorldAudioImport/1.0 "
    "(open-source kids app; https://github.com/danaxusss/yakos-world)"
)


def fetch(url, cache):
    """Return a local path for url, downloading it into cache if needed."""
    url, _, member = url.partition("#")
    name = urllib.parse.unquote(os.path.basename(urllib.parse.urlparse(url).path))
    path = os.path.join(cache, name)
    if not os.path.exists(path):
        request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        with urllib.request.urlopen(request, timeout=120) as response:
            data = response.read()
        with open(path, "wb") as out:
            out.write(data)
        time.sleep(5)  # Be gentle with the servers.
    if not member:
        return path
    inner = os.path.join(cache, os.path.basename(member))
    if not os.path.exists(inner):
        with zipfile.ZipFile(path) as archive:
            match = [n for n in archive.namelist() if n.endswith(member)]
            if not match:
                raise SystemExit(f"{member} not found in {name}")
            with archive.open(match[0]) as src, open(inner, "wb") as out:
                out.write(src.read())
    return inner


def convert(source, target, repeat=1, start=None, end=None):
    os.makedirs(os.path.dirname(target), exist_ok=True)
    cut, fades = [], ""
    if start is not None:
        length = end - start
        cut = ["-ss", str(start), "-t", str(length)]
        fades = f"afade=t=in:d=0.05,afade=t=out:st={length - 0.3:.2f}:d=0.3,"
    subprocess.run(
        [
            "ffmpeg", "-v", "error", "-y",
            "-stream_loop", str(repeat - 1), *cut, "-i", source,
            "-vn", "-map_metadata", "-1",
            "-af", fades + "loudnorm=I=-18:TP=-2:LRA=11",
            "-ac", "1", "-ar", "44100", "-b:a", "96k",
            target,
        ],
        check=True,
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--cache", default="/tmp/open-audio-cache")
    parser.add_argument("--only", help="only files whose path contains this")
    args = parser.parse_args()
    os.makedirs(args.cache, exist_ok=True)
    with open(CREDITS, encoding="utf-8") as f:
        credits = [e for e in json.load(f)["entries"] if "download" in e or "cuts" in e]
    failed = 0
    for credit in credits:
        for target in credit["files"]:
            if args.only and args.only not in target:
                continue
            try:
                url, start, end = credit.get("cuts", {}).get(
                    target, (credit.get("download"), None, None)
                )
                source = fetch(url, args.cache)
                convert(source, target, credit.get("repeat", 1), start, end)
                print("ok  ", target)
            except Exception as error:  # Keep going; report at the end.
                failed += 1
                print("FAIL", target, error, file=sys.stderr)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
