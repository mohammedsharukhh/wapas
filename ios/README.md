# Wapas iOS app (Rider)

SwiftUI, iOS 17+. Paytm-style look (light blue and navy, white cards, rounded buttons) with a Wapas text wordmark. It is a hackathon prototype built for Paytm Build for India, not an official Paytm app.

**Rider tab (the demo phone):** pickup list → pickup screen with the 4-digit return OTP → item photo + seal bag photo → "Checking the return" screen → verdict (full refund / part refund / hold) with the reasons, then Done or Re-shoot.
**Customer tab:** wallet balance card that counts up when the refund lands (polls every 2 s). On demo day the Customer side runs on the Android phone; this tab is a backup.

## Files

| File | What it does |
|---|---|
| `WapasApp.swift` | App entry, two tabs |
| `Theme.swift` | Colours, wordmark, card style, buttons, pills, footer, ₹ formatting |
| `AppSettings.swift` | Backend URL, mock mode, mock verdict (stored in UserDefaults) |
| `APIClient.swift` | Calls the backend in `docs/api.md`, or the mock |
| `MockBackend.swift` | In-app fake backend so the app works with no server |
| `Models.swift` | JSON models (snake_case decoded automatically) |
| `RiderView.swift` | Pickup list, OTP, photo capture, checking and verdict screens |
| `CustomerView.swift` | Wallet balance and refunds list |
| `SettingsView.swift` | Mock mode, backend URL, test connection, reset demo |
| `CameraPicker.swift` | System camera (photo library on the Simulator) |
| `SplashView.swift` | 1.5 s animated splash (logo + wordmark), then the tabs |
| `Assets.xcassets` | App icon (1024 px), splash logo, launch screen mark and colours |

The logo is an original Wapas mark (a return arrow around a rupee sign). Sources are in `docs/brand/`.

## Setup (about 5 minutes)

1. Xcode: File > New > Project > iOS > App. Product name `Wapas`, interface SwiftUI, language Swift. Save it inside `ios/` so the project sits at `ios/Wapas.xcodeproj`.
2. Delete the generated `ContentView.swift`, `WapasApp.swift` and `Assets.xcassets` (Move to Trash).
3. Drag all the `.swift` files **and** `Assets.xcassets` from `ios/Wapas/` into the project navigator. Tick the Wapas target. The app icon appears under Assets > AppIcon.
4. Target > General: Minimum Deployments iOS 17.0.
5. Target > Info, add these keys:
   - `Privacy - Camera Usage Description` = "Take photos of the returned item"
   - `Privacy - Photo Library Usage Description` = "Pick a photo of the returned item"
   - `App Transport Security Settings` > `Allow Arbitrary Loads` = YES (the demo backend is plain http on the local Wi-Fi)
   - `Launch Screen` (a dictionary; Xcode adds an empty one by default) > add `Background color` = `LaunchBackground` and `Image Name` = `LaunchLogo`. This shows the navy screen with the white mark while the app loads, then the animated splash takes over.
6. Run. It starts in **mock mode**, so the whole flow works with no backend: OTP `4821`, any photo.

## Connect to the real backend

1. The backend owner runs it on a laptop: `uvicorn app.main:app --host 0.0.0.0 --port 8000` (see the main README).
2. In the app: menu (top right) > Settings. Turn **Mock mode** off and set the backend URL:
   - Simulator: `http://127.0.0.1:8000`
   - iPhone: the laptop's Wi-Fi IP, e.g. `http://192.168.1.20:8000`, same Wi-Fi as the laptop
3. Tap **Test connection**. It shows which AI the backend uses.
4. Use **Reset demo** between rehearsals.

In mock mode, Settings also lets you pick the verdict (full refund, part refund, wrong item, screen photo) to rehearse each screen.

Commit the `Wapas.xcodeproj` once it builds so the team gets it ready-made.
