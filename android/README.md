# Wapas Android app

Kotlin + Jetpack Compose, same two tabs as iOS: **Rider** (pickup list, return OTP, item + seal photos via the system camera, AI verdict) and **Customer** (wallet balance with a count-up animation, polls every 2 seconds). Talks to the same backend endpoints as `docs/api.md`.

## Setup

1. Android Studio (Ladybug or newer): File > Open > select this `android/` folder. Let Gradle sync (it downloads Gradle 8.10.2 from `gradle/wrapper/gradle-wrapper.properties`).
   - No `gradlew` script is committed. For command-line builds run `gradle wrapper` once in `android/` (needs Gradle installed) and commit the result.
2. Backend address is `BASE_URL` in `app/build.gradle.kts`:
   - Emulator: `http://10.0.2.2:8000` (default; that is your laptop)
   - Real phone: your laptop's Wi-Fi IP, e.g. `http://192.168.1.20:8000`, phone and laptop on the same Wi-Fi.
3. Run on a device or emulator. Cleartext http is allowed in the manifest for the local demo backend only.
