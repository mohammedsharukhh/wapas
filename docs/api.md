# Wapas API contract

Base URL: `http://<laptop-ip>:8000` (iOS Simulator `http://127.0.0.1:8000`, Android emulator `http://10.0.2.2:8000`).
All amounts are sandbox. Interactive docs while the backend runs: `/docs`.

## GET /health
```json
{ "ok": true, "ai_provider": "gemini" }
```
`ai_provider` is `gemini` (default), `claude` or `mock`.

## GET /pickups
Orders waiting for a return pickup (rider's list).
```json
[
  {
    "id": "ORD1001",
    "customer_id": "CUST1",
    "brand": "Demo Electronics Store",
    "product_name": "iPhone 15 (128 GB, Black)",
    "product_description": "Apple iPhone 15, 128 GB, Black. Screen and back glass intact, ...",
    "product_image": "ORD1001.jpg",
    "serial_last4": "0000",
    "amount_paise": 6990000,
    "amount_rupees": 69900.0,
    "payment_mode": "COD",
    "status": "return_requested"
  }
]
```
`status`: `return_requested` | `refunded` | `held`. The return OTP is never sent to the apps.
The demo phone, its price and its IMEI ending are set in `backend/app/demo_config.py` (placeholders until you edit them).

## GET /orders/{order_id}
One order, same shape as an item above.

## POST /returns/{order_id}/verify
`multipart/form-data`:

| Field | Required | Notes |
|---|---|---|
| `otp` | yes | Return OTP the customer reads out. Demo value: `4821` |
| `photo` | yes | JPEG/PNG/WebP of the returned iPhone, up to 8 MB (send ~1600px JPEG). Showing the IMEI is optional |
| `seal_photo` | no | Photo of the numbered seal bag |
| `mock_case` | no | Only when the backend runs in mock mode: `ok`, `wrong` (not the ordered iPhone) or `screen` (photo of a screen) |

Response 200:
```json
{
  "order_id": "ORD1001",
  "verdict": {
    "match": true,
    "screen_intact": true,
    "packaging_ok": true,
    "damage": "none",
    "used": false,
    "serial_match": true,
    "screen_photo": false,
    "seal_number": "WP-000123",
    "decision": "full_refund",
    "confidence": 0.93,
    "reason": "This is the ordered iPhone: same model and colour."
  },
  "credited_paise": 6990000,
  "credited_rupees": 69900.0,
  "wallet_balance_rupees": 69900.0,
  "ai_provider": "gemini",
  "sandbox": true
}
```
- `decision`: `full_refund` (100%) or `hold` (no refund; the rider can re-shoot).
- The server overrides the model: no match, a cracked screen, a photo of a screen or major damage is always `hold`; missing box or accessories, use or minor damage can never be `full_refund`.
- Demo rule, decided by the server: the photo shows the ordered iPhone (`match` true) and it is a real phone, not a photo of a screen (`screen_photo` false) → `full_refund`. Anything else → `hold`.
- `screen_intact`, `packaging_ok`, `damage`, `used` and `serial_match` (IMEI) are shown on the verdict screen but don't block the refund.
- If the AI call fails, the result is a `hold`, never a refund.

Errors (`{"detail": "..."}`): 401 wrong OTP, 404 unknown order, 409 already refunded, 413 photo too large, 415 wrong image type.

## GET /wallet/{customer_id}
```json
{
  "customer_id": "CUST1",
  "name": "Priya",
  "phone": "98XXXXXX10",
  "balance_paise": 6990000,
  "balance_rupees": 69900.0,
  "kyc": "otp_basic",
  "transactions": [
    { "order_id": "ORD1001", "amount_paise": 6990000, "amount_rupees": 69900.0,
      "decision": "full_refund", "reason": "...", "created_at": "2026-12-20 10:15:02" }
  ]
}
```

## POST /demo/reset
Puts the demo back to the start (order waiting for pickup, wallet at ₹0). Use between rehearsals.
