# Wapas

Instant refunds for cash-on-delivery returns. When a COD order is returned, the rider photographs the item at the door, a vision model checks it against the order (right item, tags on, not used, not a photo of a screen), and the refund lands in the customer's Paytm wallet in about 10 seconds instead of 5 to 7 days.

Team Bitbytecoders, Paytm Build for India AI Hackathon finale, 20 Dec 2026.

**Start here:** [the plan](docs/PLAN.md) · [pitch deck](docs/Wapas_pitch.pptx) ([text version](docs/SLIDES.md)) · [API contract](docs/api.md)

```
backend/   FastAPI + SQLite: orders, wallet, refund ledger, AI check
ios/       SwiftUI app: Rider tab + Customer tab
android/   Kotlin + Jetpack Compose app: Rider tab + Customer tab
docs/      PLAN.md (the full plan), Wapas_pitch.pptx + SLIDES.md (deck), api.md (the JSON contract)
```

## Who builds what (team of 3)

The demo runs on two phones, so the judges watch the refund land on a second phone: **Rider on the iPhone, Customer on the Android phone**, both talking to one backend on a laptop.

| Who | Owns | Builds |
|---|---|---|
| Sharuk (iOS) | `ios/`, Rider tab | The Rider app: pickup screen, return OTP entry, camera (item + seal bag), upload, AI verdict screen |
| Android dev | `android/`, Customer tab | The Customer app: wallet balance, the refund credit animation, and a mock kirana QR spend screen |
| Senior Android dev | `backend/` (`main.py`, `db.py`, `ai.py`) | The backend and the AI check: real photo check working and tested on about 10 photos of the right and wrong iPhone (plus a photo of a screen), hosted on one laptop on the venue Wi-Fi so both phones reach it. Leads connecting all three parts. |
| All three | demo | Rehearse the full demo twice and record the backup video before the last hour |

Notes:
- Both apps were started with both tabs. iOS only needs to polish the **Rider** tab and Android only the **Customer** tab; the other tab can stay as it is or be removed.
- The mock kirana QR spend can stay inside the Android app (balance goes down locally, labelled sandbox). If it needs the backend, add the endpoint to `docs/api.md` first and agree it with the senior Android dev.
- Change the JSON shape only in `docs/api.md` first, then tell the other two.

## Run the backend (one laptop, everyone points at it)

```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp ../.env.example .env        # put your Gemini key after GEMINI_API_KEY=
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

- Check: open `http://localhost:8000/health`, then `http://localhost:8000/docs` to try every endpoint.
- The AI is **Gemini** by default (`GEMINI_MODEL`, default `gemini-3.8-flash`). Claude is only an optional fallback if `GEMINI_API_KEY` is empty and `ANTHROPIC_API_KEY` is set.
- No key yet? It runs in mock mode (fixed verdicts), so the apps can be built in parallel.
- Phones on the same Wi-Fi use the laptop's IP, e.g. `http://192.168.1.20:8000`.
- Set the demo phone, its price and the last 4 digits of its IMEI in `backend/app/demo_config.py` (the price is a placeholder until you do). Put a catalogue photo of that model at `backend/assets/ORD1001.jpg`.
- Quick test from the terminal:
  ```bash
  curl -X POST localhost:8000/returns/ORD1001/verify -F otp=4821 -F "photo=@iphone.jpg;type=image/jpeg"
  curl -X POST localhost:8000/demo/reset
  ```

Never commit `.env` or any API key (`.gitignore` already blocks `.env`).

## Run the apps

- iOS: see [ios/README.md](ios/README.md). Starts in mock mode; set the backend URL in the app under Settings.
- Android: see [android/README.md](android/README.md). Set `BASE_URL` in `android/app/build.gradle.kts`.

## Demo order (4 minutes)

1. Show the sandbox order: an iPhone, cash on delivery, delivered and paid. Tap **Reset demo** on the Rider phone first.
2. Customer has booked a return; the Rider app shows the pickup.
3. At the "door" the customer reads out the return OTP (`4821`).
4. Rider photographs the real iPhone on stage with its IMEI showing (box label, or Settings > General > About on the phone), plus the numbered seal bag.
5. AI verdict in about 10 seconds: same model, screen intact, IMEI matches, full refund.
6. Customer phone: the wallet goes from ₹0 to the phone's price with the credit animation, then a mock kirana QR spend.
7. Fraud try: Reset, then a different phone model, then a laptop or phone screen showing the catalogue picture. Both are held.
8. Close on the slide: refund time 10 seconds against 6 days, loss rate as the pilot metric.

Phones cost more, so the rule is: full refund at the door only when the IMEI matches the order. If the IMEI isn't visible, the customer gets a part refund now and the rest after the hub check.

Keep a recorded video of the full flow in case the venue Wi-Fi fails, and switch the backend to `AI_PROVIDER=mock` as a last resort.

## What is real and what is sandbox

| Real | Sandbox / faked |
|---|---|
| Phone camera photos | Paytm wallet API (local SQLite wallet) |
| Vision model call (Gemini; Claude optional) | Courier and pickup assignment |
| Refund rules and ledger | KYC (OTP-only "basic" wallet) |
| Return OTP check | Brand dashboard (slide) |

Say this plainly to the judges.
