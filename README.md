# Yako's World — عالم ياكو

A free, open-source world of educational games for children aged 2 to 8.
Named after Yaakoub. Works offline on phones, tablets, computers and the web.

**Languages:** English (main), Arabic (full RTL), French.

## What it is

- A living map of islands, each a learning domain: letters, numbers, logic, coding, science, values and more.
- Four age bands: Little Explorers (2–3), Curious Minds (3–4), Young Learners (4–6), Bright Stars (6–8).
- No ads, no tracking, no reading needed under 5. Every instruction is spoken.
- Follows the Moroccan preschool and primary curriculum.
- Includes Islamic and values-based learning (Noor Garden island).

See the full plan in [docs/PLAN.md](docs/PLAN.md).

## Tech

Flutter + Flame (games) + Rive (animation), SQLite for offline-first storage, optional cloud sync.
Targets: Android, iOS, Windows, macOS, Linux, Web.

## Status

Early prototype. First activity: letter sounds in English, Arabic and French,
with draft content and the device's own voice until recorded voice is ready.

## Run it

1. Install [Flutter](https://docs.flutter.dev/get-started/install) (stable, 3.50 or later).
2. `flutter pub get`
3. `flutter run` (pick a device), or `flutter run -d chrome` for the web.

Checks: `flutter analyze` and `flutter test`. After changing `lib/data/app_database.dart`,
run `dart run build_runner build`.

Code map: `lib/activities/` (game templates), `lib/content/` + `assets/content/` (content packs),
`lib/learning/` (difficulty and mastery), `lib/data/` (local SQLite), `lib/l10n/` (EN/AR/FR strings).

Recording voice: `python3 tools/audio/clip_list.py` writes a recording script per language to
`build/audio/<lang>_clips.csv` (file name, text to read, recorded yes/no). Save each clip at
its file path; anything not recorded yet falls back to the device voice.

## Privacy

No ads, no tracking, no accounts; everything stays on the device. Read the policy in
[English](docs/privacy/en.md), [العربية](docs/privacy/ar.md) or [français](docs/privacy/fr.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Rules for AI coding agents are in [CLAUDE.md](CLAUDE.md).

## Licence

- Code: [Apache-2.0](LICENSE)
- Art, audio and text content: [CC BY-SA 4.0](LICENSE-CONTENT.md)
- Quran text and recitations keep their source's terms.
