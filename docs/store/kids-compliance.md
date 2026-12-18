# Kids, COPPA and Families checklist

Status of each rule that applies to a children's app, checked against the code
on 18 December 2026. ✓ done, ✗ to do, ⚠ needs a person.

## Data and privacy

| Rule | Source | Status |
| --- | --- | --- |
| No personal data leaves the device | COPPA, GDPR-K, Play Families, Apple 1.3 / 5.1.4 | ✓ no network code; `test/privacy_test.dart` keeps release builds offline |
| No ads, analytics or tracking SDKs | Play Families, Apple 1.3 | ✓ dependencies are Flutter, flame, drift/sqlite, audioplayers, flutter_tts, path_provider |
| No device identifiers or advertising ID | Play Families | ✓ none read; no `INTERNET` permission in the release manifest |
| Privacy policy, public URL, in every store language | Play, Apple 5.1.1 | ✓ `docs/privacy/{en,ar,fr}.md` |
| Privacy policy reachable inside the app | Play User Data policy | ✗ add a "Privacy" page to the parent area (separate PR) |
| Data deletion available | GDPR, Play | ✓ delete profile in the parent area; uninstall removes all |
| Legal review of the policy | good practice | ⚠ lawyer |

## Child safety

| Rule | Source | Status |
| --- | --- | --- |
| Parental gate before links, purchases, settings | Apple 1.3, Play Families | ✓ hold 3 s + maths question |
| No external links, chat or purchases in the child area | Apple 1.3, Play Families | ✓ none |
| Content suitable for the age band | both | ✓ no violence or scary content; ⚠ Islamic content scholar review (review pack) |
| No failure screens or time pressure for 2–4 | project rule | ✓ toddler mode |
| Large touch targets | project rule | ✓ ≥ 72 px for ages 2–3 |

## Store technical

| Rule | Status |
| --- | --- |
| Android target API 36 | ✓ (Flutter 3.50.3 default) |
| Android release signing | ⚠ needs the upload key and GitHub secrets |
| iOS export compliance key | ✓ `ITSAppUsesNonExemptEncryption = false` |
| iOS/macOS lists its languages (`CFBundleLocalizations`: en, ar, fr) | ✓ |
| iOS privacy manifest | ✓ plugins ship their own (`path_provider`, `sqlite3`, `audioplayers`); the app's own code uses no "required reason" APIs. Re-check if Xcode warns on upload. |
| App icon and launch screen | ✓ `branding/`, `flutter_launcher_icons` |
| Screenshots, feature graphic | ✓ see [README.md](README.md) |
