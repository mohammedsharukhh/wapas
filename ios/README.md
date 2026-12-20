# Wapas iOS app

Two tabs, one SwiftUI app: **Rider** (pickup list, return OTP, item + seal photos, AI verdict) and **Customer** (wallet balance with a credit animation, polls every 2 seconds).

## Setup (5 minutes)

1. Xcode: File > New > Project > iOS App. Name `Wapas`, interface SwiftUI, language Swift. Minimum iOS 17.
2. Delete the generated `ContentView.swift` and `WapasApp.swift`.
3. Drag every file from `ios/Wapas/` into the project (tick "Copy items if needed" off if you created the project inside `ios/`).
4. Target > Info, add:
   - `NSCameraUsageDescription` = "Take photos of the returned item"
   - `NSPhotoLibraryUsageDescription` = "Pick a photo of the returned item"
   - `App Transport Security Settings` > `Allow Arbitrary Loads` = YES (the demo backend is plain http on the local network)
5. Set the backend address in `Config.swift`:
   - Simulator: `http://127.0.0.1:8000`
   - Real iPhone: your laptop's Wi-Fi IP, e.g. `http://192.168.1.20:8000`, phone and laptop on the same Wi-Fi.
6. Run. On the Simulator the camera opens the photo library instead, so drag test photos into the Simulator first.

Tip: create the Xcode project at `ios/Wapas.xcodeproj` and commit it, so the rest of the team gets it ready-made.
