# Deep Work: focus timer

A calm, good-looking Pomodoro / focus timer for iPhone, built with SwiftUI.

## Features

**Free**
- Focus / short break / long break cycle with cycle dots and auto-start options
- Classic Pomodoro (25/5/15) and Sprint (15/3/10) presets
- "What are you focusing on?" intention saved with each session
- Generated ambient sound: white noise and brown noise (keeps playing in the background)
- Daily goal, streak, today / total / best-day stats, 7-day chart
- Notifications, chime and haptics when a phase ends
- Midnight and Paper themes

**Premium (one-time in-app purchase, `com.mabram12.deepwork.premium`, $4.99 suggested)**
- 5 more themes: Forest, Sunset, Ocean, Mono, Sakura
- 5 more sounds: pink noise, rain, ocean waves, fireplace, alpha binaural beats
- Deep Work (50/10/30) and Ultradian (90/20/30) presets plus fully custom durations
- 30-day chart and CSV export of every session

All sounds are synthesised in real time (`SoundEngine.swift`), so there are no audio files and no licensing issues. All data stays on device.

## Install on your iPhone with Sideloadly

1. Open the repo's **Releases** page and download `DeepWork.ipa` from **Latest build**.
   (Or open **Actions → Build unsigned IPA →** the newest run and download the `DeepWork-ipa` artifact, which is a zip containing the .ipa.)
2. Open Sideloadly, plug in your iPhone, drag `DeepWork.ipa` in, enter your Apple ID and press **Start**.
3. On the phone: **Settings → General → VPN & Device Management**, trust your Apple ID.
   With a free Apple ID the app must be re-signed every 7 days.

Every push to `main` rebuilds the .ipa automatically. You can also run the workflow by hand from the Actions tab.

### Testing Premium on a sideloaded build

Sideloaded apps can't talk to the App Store, so purchases won't work. To try Premium:
**Settings tab → tap "Version" 7 times.** Do it again to switch it off.
Remove the `devUnlock` code in `PremiumStore.swift` before submitting to the App Store.

## Building locally (Mac)

```bash
brew install xcodegen
xcodegen generate
open DeepWork.xcodeproj
```

The scheme uses `Configuration/DeepWork.storekit`, so the in-app purchase works in the simulator without App Store Connect.

## Shipping to the App Store

1. Change the bundle id in `project.yml` if needed and set your team in Xcode.
2. Create the non-consumable product `com.mabram12.deepwork.premium` in App Store Connect.
3. Delete the developer unlock in `PremiumStore.swift` / `SettingsView.swift`.
4. Archive and upload.

## Project layout

```
DeepWork/
  App/        App entry point
  Models/     Theme, session, phase, preset and sound definitions
  Services/   Timer engine, session store, sound synthesis, StoreKit, notifications
  Views/      Timer, stats, settings, sound picker, paywall
scripts/make_icon.py   Regenerates the app icon
```
