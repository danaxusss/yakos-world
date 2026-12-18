# Google Play Console: answers

Copy these into Play Console → *App content* and *Store presence*.
Checked against the code on 18 December 2026.

## App details

- App name, short and full description: [listing/](listing/) (add AR and FR
  under *Store listings → Manage translations*, using "Add your own translation").
- App category: **Education**. Tags: Educational, Kids, Learning, Puzzle, Music.
- Contact email: **(you)**. Website: `https://github.com/danaxusss/yakos-world`.
- Graphics: icon `branding/store/play_icon_512.png`, feature graphic
  `branding/store/feature_graphic_<lang>.png`, phone screenshots
  `play_phone/<lang>`, tablet screenshots `play_tablet/<lang>`.

## App content

| Form | Answer |
| --- | --- |
| Privacy policy | `https://github.com/danaxusss/yakos-world/blob/main/docs/privacy/en.md` |
| Ads | **No**, the app does not contain ads |
| App access | **All functionality is available without special access** (no login). Parent area: press and hold the lock 3 s, then answer a simple maths question. |
| Content rating (IARC) | Category **"Game"** (or "Reference, News or Educational" if you prefer; both give the same result). Every question **No**: no violence, fear, sexuality, bad language, drugs, gambling, user interaction, location sharing or purchases. Expected: Everyone / PEGI 3 / USK 0. |
| Target audience | **Ages 5 and under** and **Ages 6–8**. Do not tick 9+. |
| Appeal to children | Yes (it is a kids app). This puts it under the **Families policy**. |
| News app | No |
| Government app | No |
| Financial features | None |
| Health | None |
| Data safety | See below |

## Data safety form

- Does your app collect or share any of the required user data types? **No.**
  (Profiles, progress and play time stay on the device and are never sent off
  it, which Google does not count as "collection".)
- Is all of the user data encrypted in transit? Not applicable (nothing is sent).
- Do you provide a way for users to request that their data be deleted? The
  form skips this when nothing is collected. In-app: parent area → delete
  profile; uninstall deletes all.
- Independent security review: No.

Result shown on the store: **"No data collected"** and **"No data shared with
third parties"**.

## Families policy self-check

| Rule | Status |
| --- | --- |
| No ads, or only Families-certified ad SDKs | ✓ no ads at all |
| No third-party SDKs that collect data | ✓ only Flutter, drift/sqlite, audioplayers, flutter_tts (on-device) |
| No device identifiers (Advertising ID, Android ID, IMEI) | ✓ none read; no `INTERNET` permission in release |
| No location, camera, microphone, contacts | ✓ no such permissions |
| No external links, purchases or social features reachable by a child | ✓ parent gate in front of the parent area; no links in the child area |
| Privacy policy in the store and reachable in the app | Store ✓. In-app: see [kids-compliance.md](kids-compliance.md) |
| Target API level | ✓ Flutter 3.50.3 targets API 36 (Play requires 36 for new apps from 31 Aug 2026) |
| Content suitable for children | ✓ |

## Release tracks

1. Internal testing (optional, instant, up to 100 testers).
2. **Closed testing**: needed first for a personal account: 12 testers opted
   in for 14 consecutive days. Use a Google Group or email list.
3. Production: apply from the Dashboard after the closed test. Start with a
   staged rollout (e.g. 20%).
