# Wapas

Instant refunds for cash-on-delivery returns. When a COD order is returned, the rider photographs the item at the door, a vision model checks it against the order (right item, tags on, not used, not a photo of a screen), and the refund lands in the customer's Paytm wallet in about 10 seconds instead of 5 to 7 days.

Team Bitbytecoders, Paytm Build for India AI Hackathon finale, 20 Dec 2026.

```
backend/   FastAPI + SQLite: orders, wallet, refund ledger, AI check
ios/       SwiftUI app: Rider tab + Customer tab
android/   Kotlin + Jetpack Compose app: Rider tab + Customer tab
docs/      api.md, the JSON contract all three share
```

## Who builds what

| Role | Owns | First task |
|---|---|---|
| iOS | `ios/` | Create the Xcode project, wire the camera, polish the verdict screen and wallet animation |
| Android | `android/` | Open in Android Studio, run against the backend, match the iOS flow |
| Backend | `backend/app/main.py`, `db.py` | Run it on one laptop for everyone, keep `docs/api.md` true, demo reset |
| AI prompt | `backend/app/ai.py` | Tune the prompt on real photos: right kurta, wrong colour, phone-screen photo, no tags |
| Demo + slides | slides, props | Two kurtas, a printed seal bag, the backup video, the 5 slides |

Change the JSON shape only in `docs/api.md` first, then tell the app owners.

## Run the backend (one laptop, everyone points at it)

```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp ../.env.example .env        # add ONE key: ANTHROPIC_API_KEY or GEMINI_API_KEY
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

- Check: open `http://localhost:8000/health`, then `http://localhost:8000/docs` to try every endpoint.
- No key yet? It runs with `AI_PROVIDER=mock` (fixed verdicts), so the apps can be built in parallel.
- Phones on the same Wi-Fi use the laptop's IP, e.g. `http://192.168.1.20:8000`.
- Put the catalogue photo of the kurta at `backend/assets/ORD1499.jpg`.
- Quick test from the terminal:
  ```bash
  curl -X POST localhost:8000/returns/ORD1499/verify -F otp=4821 -F "photo=@kurta.jpg;type=image/jpeg"
  curl -X POST localhost:8000/demo/reset
  ```

Never commit `.env` or any API key (`.gitignore` already blocks `.env`).

## Run the apps

- iOS: see [ios/README.md](ios/README.md). Set the backend URL in `ios/Wapas/Config.swift`.
- Android: see [android/README.md](android/README.md). Set `BASE_URL` in `android/app/build.gradle.kts`.

## Demo order (4 minutes)

1. Show the sandbox order: ₹1,499 kurta, cash on delivery, delivered and paid. Tap **Reset demo** first.
2. Customer has booked a return; the rider app shows the pickup.
3. At the "door" the customer reads out the return OTP (`4821`).
4. Rider photographs the real kurta on stage, plus the numbered seal bag.
5. AI verdict in about 10 seconds: match, tags on, no wear, full refund.
6. Customer phone: wallet goes from ₹0 to ₹1,499 with the credit animation.
7. Fraud try: Reset, then a different colour kurta, then a phone screen showing the catalogue picture. Both are held.
8. Close on the slide: refund time 10 seconds against 6 days, loss rate as the pilot metric.

Keep a recorded video of the full flow in case the venue Wi-Fi fails, and switch the backend to `AI_PROVIDER=mock` as a last resort.

## What is real and what is sandbox

| Real | Sandbox / faked |
|---|---|
| Phone camera photos | Paytm wallet API (local SQLite wallet) |
| Vision model call (Claude or Gemini) | Courier and pickup assignment |
| Refund rules and ledger | KYC (OTP-only "basic" wallet) |
| Return OTP check | Brand dashboard (slide) |

Say this plainly to the judges.
