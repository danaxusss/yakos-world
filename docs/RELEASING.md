# Releasing Yako's World

## Make a release

1. Set `version:` in `pubspec.yaml` if you like (the tag wins for builds).
2. Tag and push (`git tag v0.1.0 && git push origin v0.1.0`), or on GitHub:
   Actions → Release → Run workflow, and type the version (`v0.1.0`).
3. The **Release** workflow builds every platform and publishes a GitHub
   Release (marked pre-release) with these files and their SHA-256 sums:

| Platform | File | Notes |
| --- | --- | --- |
| Android | `…-android.apk`, `…-android.aab` | APK to install directly; AAB for Google Play |
| Web | `…-web.zip` | Static files; host anywhere |
| Linux | `…-linux-x64.tar.gz` | Run `./yakos_world` (needs `libmpv2` and FFmpeg installed, for Yako TV) |
| Windows | `…-windows-x64.zip` | Run `yakos_world.exe` |
| macOS | `…-macos.zip` | Unsigned: right-click, Open the first time |
| iOS | none | Built only as a check; needs an Apple account to ship |

"Run workflow" with an empty version builds everything without publishing.

## Android signing (needed for Google Play)

Create an upload key once and keep it safe (losing it means a new app listing):

```sh
keytool -genkey -v -keystore upload.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias upload
```

For CI, add these repository secrets (Settings → Secrets and variables → Actions):

- `ANDROID_KEYSTORE_BASE64`: output of `base64 -w0 upload.jks`
- `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` (`upload`), `ANDROID_KEY_PASSWORD`

For a local release build, create `android/key.properties` (git-ignored):

```properties
storeFile=/absolute/path/to/upload.jks
storePassword=…
keyAlias=upload
keyPassword=…
```

Without a key, release builds are signed with the debug key: fine for testing,
refused by Google Play.

## Store submission

Listing text, screenshots, the feature graphic and the answers for every
Play Console and App Store Connect form are in [store/](store/README.md).

## Later, per store

- **Apple (iOS and macOS):** an Apple Developer account, then signing and
  notarisation; see [store/app-store.md](store/app-store.md) for the iOS steps.
- **Microsoft Store:** package the Windows build as MSIX.
- **Linux:** a Flatpak manifest for Flathub.
