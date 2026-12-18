# Noor Garden content

Everything here is **pending review** by a qualified Islamic studies teacher or
scholar (`"review": "pending"` in each pack) and must be approved before release.

- `surahs.json`: Quran text, Warsh 'an Nafi', copied verbatim from the King Fahd
  Glorious Quran Printing Complex Uthmanic Warsh data v10 by
  `tool/quran/extract_warsh.py`. Never edit it by hand; re-run the tool. It is
  shown only with the KFGQPC Warsh font (`assets/fonts/KFGQPC-Warsh-Uthmanic.ttf`).
  In the Warsh numbering the basmala of Al-Fatiha is not an ayah, so the pack
  starts at "al-hamdu lillah"; the reviewer decides how to present the basmala.

Rules (from `docs/PLAN.md`): no images of prophets, companions or angels; no
timers, losing or competition in Quran activities; recitation only by a
qualified qari, never text-to-speech.

Picture packs (`NoorQuizScreen` template, `lib/activities/noor/noor_quiz.dart`):

- `pillars.json` (quiz, ages 4–8): the five pillars of Islam. The pack cites
  Sahih al-Bukhari 8 and Sahih Muslim 16 for the reviewer; the hadith text is
  not shown. No ordinal numbers, since narrations differ in the order of hajj
  and sawm.
- `ramadan_eid.json` (quiz, ages 3–8): Ramadan and Eid traditions familiar in
  Morocco (suhoor, iftar with dates and milk, the lantern, zakat al-fitr, Eid
  clothes, visiting family, sharing sweets).
- `names_of_allah.json` (discover, ages 3–8): twelve of the beautiful names
  of Allah (al-asma' al-husna) from the list in Sunan at-Tirmidhi 3507. Each
  card shows the name in Arabic with full tashkeel (`"display"`); Yako says
  what it means in our own simple words. Names only, no Quran text.
  `"review": "pending scholar review"`.
- `creation.json` (discover, ages 2–5): "Allah created the sun…"; every tap
  discovers a picture, so there are no wrong answers.

Spoken lines use clips `assets/audio/<lang>/<pack id>/<item id>.mp3` (the
fact) and `<item id>_question.mp3`, with text-to-speech until they are recorded.
Pictures are icons or Yako's own values pictures; no person is drawn praying.
