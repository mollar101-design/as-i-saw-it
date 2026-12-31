# As I Saw It

A point-of-view photo app: capture a view the way you saw it, then apply
picture modes — Natural, Historical, Cool, Night, Cinematic, Egypt 90s,
Golden Hour, Black & White, Funny, and Document.

- **Web version:** `index.html` — upload a photo (including AI-glasses
  photos) or use your camera, apply a mode, download or share. Photos are
  processed on your device; nothing is uploaded.
- **iOS app:** `ios/` — native SwiftUI project (iOS 17.2+). Generate the
  Xcode project with XcodeGen (`cd ios && xcodegen generate`). CI builds it
  unsigned for the simulator on every push.

Honest note: no app can record directly from your eyes. AI glasses use an
eye-level camera; this app works with those photos, and live glasses
connection is a later phase.
