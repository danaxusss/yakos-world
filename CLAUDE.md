# Yako's World — rules for AI coding agents

Read this before every task. The full product plan is in `docs/PLAN.md`.

## Product
- Educational games for kids aged 2–8, in four age bands (2–3, 3–4, 4–6, 6–8).
- Languages: English (default), Arabic (full RTL), French. Each language is native content, not machine translation.
- Offline-first: every activity must work with no network.
- Moroccan curriculum. Default Quran recitation: Warsh.

## Stack
- Flutter (stable) + Flame for games, Rive for animation, SQLite (drift) for local data.
- Optional cloud sync (Supabase) is opt-in by a parent and never required.
- Targets: Android, iOS, Windows, macOS, Linux, Web.

## Child-safety rules (never break these)
- No ads, analytics, trackers or third-party SDKs that send data.
- No data leaves the device without a parent's explicit choice.
- No chat, no external links or purchases reachable by a child. Parent area sits behind a parent gate.
- No failure screens or time pressure for ages 2–4. Every tap gives feedback.
- Touch targets at least 2 cm (about 72 logical px) for ages 2–3.

## Arabic and RTL
- Use `Directionality` and `TextDirection.rtl` correctly; test every screen in RTL.
- Show correct letter forms (isolated, initial, medial, final) and tashkeel for beginners.
- Use a proper Arabic font that shapes letters correctly on all platforms.
- Never edit Quran text; copy it verbatim from its source with attribution.

## Code
- Activities are reusable templates filled with content (JSON/asset packs), not one-off screens.
- All user-facing strings go through localisation (ARB files); no hard-coded text.
- Every instruction must have a spoken audio version.
- Write tests for logic; keep `flutter analyze` clean.
- One issue per pull request. Small, reviewable changes.

## Content
- Agents write code and tools. Final art, voice and Islamic content come from people and are reviewed.
- Code is Apache-2.0; content is CC BY-SA 4.0 (see `LICENSE-CONTENT.md`).
