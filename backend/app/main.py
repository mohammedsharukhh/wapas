"""Wapas backend: verify a COD return at the door and credit the customer's (sandbox) wallet."""
import json
import os

from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware

try:
    from dotenv import load_dotenv

    load_dotenv(os.path.join(os.path.dirname(__file__), "..", ".env"))
except ImportError:
    pass

from . import ai, db
from .demo_config import INSTANT_FULL_REFUND_LIMIT_RUPEES

PARTIAL_PCT = int(os.getenv("PARTIAL_REFUND_PERCENT", "50"))
MAX_PHOTO_BYTES = 8 * 1024 * 1024

app = FastAPI(title="Wapas", version="0.1.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])


@app.on_event("startup")
def _startup() -> None:
    db.init_db()


def _order_out(row) -> dict:
    d = dict(row)
    d.pop("return_otp", None)  # never sent to the apps
    d["amount_rupees"] = d["amount_paise"] / 100
    return d


@app.get("/health")
def health():
    return {"ok": True, "ai_provider": ai._provider()}


@app.get("/orders/{order_id}")
def get_order(order_id: str):
    with db.connect() as conn:
        row = conn.execute("SELECT * FROM orders WHERE id=?", (order_id,)).fetchone()
    if not row:
        raise HTTPException(404, "order not found")
    return _order_out(row)


@app.get("/pickups")
def pickups():
    """Rider's list: orders waiting for a return pickup."""
    with db.connect() as conn:
        rows = conn.execute("SELECT * FROM orders WHERE status='return_requested'").fetchall()
    return [_order_out(r) for r in rows]


@app.get("/wallet/{customer_id}")
def get_wallet(customer_id: str):
    with db.connect() as conn:
        w = conn.execute("SELECT * FROM wallets WHERE customer_id=?", (customer_id,)).fetchone()
        if not w:
            raise HTTPException(404, "wallet not found")
        txns = conn.execute(
            "SELECT order_id, amount_paise, decision, reason, created_at FROM ledger "
            "WHERE customer_id=? ORDER BY id DESC",
            (customer_id,),
        ).fetchall()
    out = dict(w)
    out["balance_rupees"] = out["balance_paise"] / 100
    out["transactions"] = [dict(t) | {"amount_rupees": t["amount_paise"] / 100} for t in txns]
    return out


async def _read_image(f: UploadFile | None) -> tuple[bytes | None, str | None]:
    if f is None:
        return None, None
    data = await f.read()
    if len(data) > MAX_PHOTO_BYTES:
        raise HTTPException(413, "photo too large (8 MB max); send a JPEG at about 1600px")
    ctype = f.content_type or "image/jpeg"
    if ctype not in ("image/jpeg", "image/png", "image/webp"):
        raise HTTPException(415, f"unsupported image type {ctype}")
    return data, ctype


@app.post("/returns/{order_id}/verify")
async def verify_return(
    order_id: str,
    otp: str = Form(...),
    photo: UploadFile = File(...),
    seal_photo: UploadFile | None = File(None),
    mock_case: str | None = Form(None),  # only used when AI_PROVIDER=mock: ok | partial | wrong | screen
):
    with db.connect() as conn:
        order = conn.execute("SELECT * FROM orders WHERE id=?", (order_id,)).fetchone()
    if not order:
        raise HTTPException(404, "order not found")
    if otp != order["return_otp"]:
        raise HTTPException(401, "wrong return OTP")
    if order["status"] != "return_requested":
        raise HTTPException(409, f"return already settled ({order['status']})")

    photo_bytes, photo_type = await _read_image(photo)
    seal_bytes, seal_type = await _read_image(seal_photo)

    try:
        verdict, provider = ai.check_return(order, photo_bytes, photo_type, seal_bytes, seal_type, mock_case)
    except Exception as e:  # noqa: BLE001 - surface AI failures as a hold, never as a refund
        verdict = dict(match=False, screen_intact=False, packaging_ok=False, damage="none", used=False,
                       serial_match=False, screen_photo=False, seal_number="", decision="hold", confidence=0.0,
                       reason=f"Could not check the photo, so the refund is on hold ({type(e).__name__}).")
        provider = "error"

    # Server-side guard rails: the model suggests, these rules decide.
    decision = verdict.get("decision", "hold")
    if (not verdict.get("match") or verdict.get("screen_photo") or verdict.get("damage") == "major"
            or not verdict.get("screen_intact")):
        decision = "hold"
    if decision == "full_refund" and (not verdict.get("packaging_ok") or verdict.get("used")
                                      or verdict.get("damage") != "none"):
        decision = "partial_refund"
    # Costly items (phones): full refund at the door only when the IMEI matches the order.
    if (decision == "full_refund" and order["amount_paise"] > INSTANT_FULL_REFUND_LIMIT_RUPEES * 100
            and not verdict.get("serial_match")):
        decision = "partial_refund"
        if "IMEI" not in verdict.get("reason", ""):
            verdict["reason"] = verdict.get("reason", "") + " IMEI not confirmed, so the rest comes after the hub check."
    verdict["decision"] = decision

    amount = order["amount_paise"]
    credit = {"full_refund": amount, "partial_refund": amount * PARTIAL_PCT // 100, "hold": 0}[decision]
    status = {"full_refund": "refunded", "partial_refund": "partially_refunded", "hold": "held"}[decision]

    with db.connect() as conn:
        # Holds stay retryable for the demo (rider can re-shoot); refunds settle the order.
        if decision != "hold":
            conn.execute("UPDATE orders SET status=? WHERE id=? AND status='return_requested'", (status, order_id))
            conn.execute("UPDATE wallets SET balance_paise = balance_paise + ? WHERE customer_id=?",
                         (credit, order["customer_id"]))
        conn.execute(
            "INSERT INTO ledger (order_id, customer_id, amount_paise, decision, reason, ai_json) VALUES (?,?,?,?,?,?)",
            (order_id, order["customer_id"], credit, decision, verdict.get("reason", ""), json.dumps(verdict)),
        )
        bal = conn.execute("SELECT balance_paise FROM wallets WHERE customer_id=?", (order["customer_id"],)).fetchone()[0]

    return {
        "order_id": order_id,
        "verdict": verdict,
        "credited_paise": credit,
        "credited_rupees": credit / 100,
        "wallet_balance_rupees": bal / 100,
        "ai_provider": provider,
        "sandbox": True,
    }


@app.post("/demo/reset")
def demo_reset():
    """Put the demo back to the start: order waiting for pickup, wallet at 0."""
    db.init_db(reset=True)
    return {"ok": True}
