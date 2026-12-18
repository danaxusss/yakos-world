# App Store Connect: answers

Copy these into App Store Connect when creating the app. Checked against the
code on 18 December 2026.

## App information

- Name and subtitle: [listing/](listing/). Add Arabic and French localisations.
- Bundle ID: `org.yakosworld.yakosWorld`. SKU: `yakos-world`.
- Primary category: **Kids**, age band **5 and under** (most of the content is
  for 2–6). Secondary category: **Education**. The Kids category is a promise:
  Apple checks it on every update.
- Privacy policy URL: `https://github.com/danaxusss/yakos-world/blob/main/docs/privacy/en.md`
- Support URL: `https://github.com/danaxusss/yakos-world/issues`
- Price: Free. No in-app purchases.
- Copyright: `2026 Yako's World contributors`

## App Privacy ("nutrition label")

- Do you or your third-party partners collect data from this app? **No.**
- Result: **"Data Not Collected"**.

## Age rating questionnaire

Every content question: **None**. Then:

| Question | Answer |
| --- | --- |
| Unrestricted web access | No |
| User-generated content, messaging or chat | No |
| Advertising | No |
| Gambling, contests, loot boxes | No |
| Parental controls | **Yes** (daily time limit and parent area behind a gate) |
| Age assurance | No |
| Medical or wellness topics | No |
| AI features or chatbots | No |

Expected rating: **4+**.

## Export compliance

The app uses no encryption beyond the operating system's. `Info.plist` sets
`ITSAppUsesNonExemptEncryption = false`, so App Store Connect will not ask on
each upload.

## Notes for App Review

```text
Yako's World is a free, offline learning app for children aged 2 to 8. It has no ads, no purchases, no accounts and no network access. The parent area (settings, progress, credits) is behind a parental gate: press and hold the lock icon at the top for 3 seconds, then answer a simple maths question. Noor Garden is an optional Islamic island that a parent can turn off in the parent area.
```

## Screenshots

- iPhone 6.9": `ios_iphone69/<lang>` (2868×1320).
- iPad 13": `ios_ipad13/<lang>` (2732×2048).
Apple scales these for smaller devices.

## Build and upload (on a Mac)

1. In Xcode, open `ios/Runner.xcworkspace` → Runner → *Signing & Capabilities*
   → pick your team; keep "Automatically manage signing" on.
2. `flutter build ipa --release`
3. Upload `build/ios/ipa/*.ipa` with the Transporter app (or Xcode Organizer).
4. Test in TestFlight, then *Add for Review*.
