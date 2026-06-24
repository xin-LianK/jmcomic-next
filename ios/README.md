# JMcomic Next iOS

This folder is the first native iOS port of the Android `jmcomic-next` app.

## Scope

- SwiftUI iOS app shell.
- Native neon control-console UI direction built for touch-first iPhone use.
- Shared API behavior from Android:
  - token headers,
  - AES encrypted `data` response decoding,
  - home promote feed,
  - search,
  - comic detail,
  - reader image URL extraction from `chapter_view_template`.

Android-only features such as WorkManager downloads, Room cache, and PDF export are intentionally not ported in this first slice.

## Generate the Xcode project

Install XcodeGen on macOS:

```bash
brew install xcodegen
```

Generate and open the project:

```bash
cd ios
xcodegen generate
open JMComicNext.xcodeproj
```

The app enables App Transport Security exceptions because the Android client also allows cleartext traffic and the API host can be changed by the user.
