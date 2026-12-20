"""Vision check: rider photo vs the order. Returns the verdict JSON described in docs/api.md."""
import base64
import json
import os

import httpx

VERDICT_SCHEMA = {
    "type": "object",
    "properties": {
        "match": {"type": "boolean", "description": "Same product as the order (type, colour, pattern)."},
        "tags_on": {"type": "boolean", "description": "Brand/swing tags visibly attached."},
        "damage": {"type": "string", "enum": ["none", "minor", "major"]},
        "used": {"type": "boolean", "description": "Signs of wear, washing, stains or creases from use."},
        "screen_photo": {"type": "boolean", "description": "Photo is of a screen/printout, not a real item."},
        "seal_number": {"type": "string", "description": "Seal bag number read from the photo, or empty."},
        "decision": {"type": "string", "enum": ["full_refund", "partial_refund", "hold"]},
        "confidence": {"type": "number"},
        "reason": {"type": "string", "description": "One short sentence the rider and customer can read."},
    },
    "required": ["match", "tags_on", "damage", "used", "screen_photo", "seal_number", "decision", "confidence", "reason"],
    "additionalProperties": False,
}

PROMPT = """You check returned items at the customer's door for an instant refund.

Order: {product_name}
Catalogue description: {product_description}
Price: Rs {amount}

The first image is the rider's photo of the returned item{seal_note}.{ref_note}

Rules:
- match = false if the item type, colour or pattern differs from the order.
- screen_photo = true if the photo shows a phone/laptop screen or a printout instead of a real item (moire, bezels, glare, pixels). Then decision = hold.
- decision = full_refund only if match, tags_on, damage = none, not used and not screen_photo.
- decision = partial_refund if it matches but tags are missing or damage is minor.
- decision = hold for anything else, or if you are unsure.
- reason: one plain sentence.
Return only the JSON object."""


DEFAULT_GEMINI_MODEL = "gemini-3.8-flash"


def _provider() -> str:
    """Gemini by default. Claude only if Gemini has no key (or AI_PROVIDER says so). Mock with no keys."""
    p = (os.getenv("AI_PROVIDER") or "").strip().lower()
    if p:
        return p
    if os.getenv("GEMINI_API_KEY"):
        return "gemini"
    if os.getenv("ANTHROPIC_API_KEY"):
        return "claude"
    return "mock"


def _build_prompt(order, has_seal: bool, has_ref: bool) -> str:
    return PROMPT.format(
        product_name=order["product_name"],
        product_description=order["product_description"],
        amount=order["amount_paise"] // 100,
        seal_note=" (the second image is the numbered seal bag)" if has_seal else "",
        ref_note=" The last image is the catalogue photo of what was ordered." if has_ref else "",
    )


def _images(photo: bytes, photo_type: str, seal: bytes | None, seal_type: str | None, ref: bytes | None):
    imgs = [(photo, photo_type)]
    if seal:
        imgs.append((seal, seal_type or "image/jpeg"))
    if ref:
        imgs.append((ref, "image/jpeg"))
    return imgs


def _check_claude(prompt: str, imgs) -> dict:
    import anthropic

    client = anthropic.Anthropic()  # reads ANTHROPIC_API_KEY
    content = [
        {"type": "image", "source": {"type": "base64", "media_type": t, "data": base64.standard_b64encode(b).decode()}}
        for b, t in imgs
    ]
    content.append({"type": "text", "text": prompt})
    resp = client.beta.messages.create(
        model=os.getenv("CLAUDE_MODEL", "claude-opus-5-5"),
        max_tokens=4000,
        betas=["server-side-fallback-2026-07-01"],
        fallbacks="default",  # if the model declines, the API retries on a fallback model
        output_config={"effort": "low", "format": {"type": "json_schema", "schema": VERDICT_SCHEMA}},
        messages=[{"role": "user", "content": content}],
    )
    if resp.stop_reason == "refusal":
        raise RuntimeError("model declined the request")
    text = next(b.text for b in resp.content if b.type == "text")
    return json.loads(text)


def _check_gemini(prompt: str, imgs) -> dict:
    model = os.getenv("GEMINI_MODEL") or DEFAULT_GEMINI_MODEL
    parts = [{"inline_data": {"mime_type": t, "data": base64.b64encode(b).decode()}} for b, t in imgs]
    parts.append({"text": prompt})
    schema = {k: v for k, v in VERDICT_SCHEMA.items() if k != "additionalProperties"}
    body = {
        "contents": [{"role": "user", "parts": parts}],
        "generationConfig": {"responseMimeType": "application/json", "responseSchema": schema},
    }
    r = httpx.post(
        f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
        headers={"x-goog-api-key": os.environ["GEMINI_API_KEY"]},
        json=body,
        timeout=60,
    )
    if r.status_code >= 400:
        raise RuntimeError(f"Gemini error {r.status_code}: {r.text[:300]}")
    parts = r.json()["candidates"][0]["content"]["parts"]
    text = "".join(p.get("text", "") for p in parts if not p.get("thought"))
    return json.loads(text)


def _check_mock(mock_case: str | None) -> dict:
    """Offline backup for dev and for the demo if Wi-Fi dies. mock_case: ok | wrong | screen."""
    base = dict(match=True, tags_on=True, damage="none", used=False, screen_photo=False,
                seal_number="WP-000123", decision="full_refund", confidence=0.93,
                reason="Matches the order, tags on, no signs of use.")
    if mock_case == "wrong":
        base.update(match=False, decision="hold", confidence=0.9,
                    reason="Colour does not match the ordered indigo kurta.")
    elif mock_case == "screen":
        base.update(screen_photo=True, decision="hold", confidence=0.95,
                    reason="This is a photo of a screen, not the real item.")
    return base


def check_return(order, photo: bytes, photo_type: str, seal: bytes | None = None,
                 seal_type: str | None = None, mock_case: str | None = None) -> tuple[dict, str]:
    ref = None
    if order["product_image"]:
        path = os.path.join(os.path.dirname(__file__), "..", "assets", order["product_image"])
        if os.path.exists(path):
            with open(path, "rb") as f:
                ref = f.read()
    provider = _provider()
    if provider == "mock":
        return _check_mock(mock_case), provider
    prompt = _build_prompt(order, seal is not None, ref is not None)
    imgs = _images(photo, photo_type, seal, seal_type, ref)
    if provider == "claude":
        return _check_claude(prompt, imgs), provider
    if provider == "gemini":
        return _check_gemini(prompt, imgs), provider
    raise ValueError(f"unknown AI_PROVIDER {provider!r}")
