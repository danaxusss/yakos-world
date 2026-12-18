# Store release kit

Everything needed to put Yako's World on Google Play and the Apple App Store.
Nothing here has been submitted; the steps marked **(you)** need the owner's
own accounts, money or keys.

| What | Where |
| --- | --- |
| Listing text in EN / AR / FR | [listing/](listing/) (check lengths: `python3 tools/store/check_listing.py`) |
| Feature graphic (1024×500) and 512 px icon | `branding/store/` (remake: `python3 tools/store/make_feature_graphic.py`) |
| Screenshots | made from the web build by `tools/store/screenshots.js` (see below) |
| Privacy policy | [../privacy/](../privacy/) (EN / AR / FR) |
| Play Console answers | [google-play.md](google-play.md) |
| App Store Connect answers | [app-store.md](app-store.md) |
| Kids / COPPA / Families checklist | [kids-compliance.md](kids-compliance.md) |
| Build and signing | [../RELEASING.md](../RELEASING.md) |

## Fixed facts

- Android package: `org.yakosworld.yakos_world`. iOS/macOS bundle ID:
  `org.yakosworld.yakosWorld`. **Both are permanent once the first build is
  uploaded.**
- Privacy policy URL: `https://github.com/danaxusss/yakos-world/blob/main/docs/privacy/en.md`
  (and `…/ar.md`, `…/fr.md`).
- Support URL: `https://github.com/danaxusss/yakos-world/issues`
- Price: free. No in-app purchases, no ads.
- Category: Education. Audience: children 2–8 and their parents.

## Screenshots

Sizes made (all landscape, PNG, no transparency):

| Folder | Pixels | Use |
| --- | --- | --- |
| `play_phone` | 1920×1080 | Google Play phone |
| `play_tablet` | 2560×1600 | Google Play 7-inch and 10-inch tablet |
| `ios_iphone69` | 2868×1320 | App Store iPhone 6.9" (scaled down by Apple for smaller iPhones) |
| `ios_ipad13` | 2732×2048 | App Store iPad 13" |

Each has 8 shots (map, letter sounds, tracing, counting, music, colouring, zoo,
Noor Garden) in `en`, `ar` and `fr`. Apple allows up to 10 per size, Play up to
8 per device type.

To remake them: build the web app (`flutter build web`), serve `build/web` on
port 8080 (`python3 -m http.server 8080`), then from `tools/store/` run
`node screenshots.js all en,ar,fr` (Playwright with Chromium). Output goes to
`tools/store/out/` (git-ignored).

## What only the owner can do

1. **(you)** Google Play developer account: one-time US$25, identity check.
   A *personal* account must run a **closed test with at least 12 testers for
   14 days in a row** before it can publish to production. An *organisation*
   account (needs a D-U-N-S number) skips that.
2. **(you)** Apple Developer Program: US$99 per year. Enrol as an individual or
   an organisation.
3. **(you)** Create the Android upload key and add the 4 GitHub secrets
   ([RELEASING.md](../RELEASING.md#android-signing-needed-for-google-play)).
   Turn on Play App Signing when creating the app (the default).
4. **(you)** For iOS: a Mac with Xcode (or a Mac CI runner), signing in to
   Xcode with the Apple account so it creates the certificate and profile.
5. **(you)** Pick a contact email for the store pages (it is shown publicly).
6. **(you)** Answer the forms in Play Console and App Store Connect, copying
   from [google-play.md](google-play.md) and [app-store.md](app-store.md).
7. **(you)** Recommended before release: have a lawyer read the privacy policy
   and native speakers read the Arabic and French listing (the review packs).

## Order of work

1. Accounts (1, 2). Apple enrolment can take a few days; Play identity checks too.
2. Android: upload key → secrets → run the Release workflow → upload the `.aab`
   to a **closed testing** track → invite 12+ testers (family, friends) →
   wait 14 days → apply for production.
3. iOS: on a Mac, `flutter build ipa` → upload with Xcode or Transporter →
   TestFlight → submit for review.
