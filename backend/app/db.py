"""SQLite store: one demo order, one customer wallet, a ledger of refunds."""
import os
import sqlite3
from contextlib import contextmanager

DB_PATH = os.getenv("WAPAS_DB", os.path.join(os.path.dirname(__file__), "..", "wapas.db"))

SCHEMA = """
CREATE TABLE IF NOT EXISTS orders (
    id TEXT PRIMARY KEY,
    customer_id TEXT NOT NULL,
    brand TEXT NOT NULL,
    product_name TEXT NOT NULL,
    product_description TEXT NOT NULL,
    product_image TEXT,            -- file name in backend/assets/, optional
    amount_paise INTEGER NOT NULL,
    payment_mode TEXT NOT NULL,    -- COD
    return_otp TEXT NOT NULL,
    status TEXT NOT NULL           -- delivered | return_requested | refunded | partially_refunded | held
);
CREATE TABLE IF NOT EXISTS wallets (
    customer_id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    phone TEXT NOT NULL,
    balance_paise INTEGER NOT NULL DEFAULT 0,
    kyc TEXT NOT NULL DEFAULT 'otp_basic'
);
CREATE TABLE IF NOT EXISTS ledger (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id TEXT NOT NULL,
    customer_id TEXT NOT NULL,
    amount_paise INTEGER NOT NULL,
    decision TEXT NOT NULL,
    reason TEXT NOT NULL,
    ai_json TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
"""

# Demo data, all sandbox. Change freely.
SEED_ORDER = dict(
    id="ORD1499",
    customer_id="CUST1",
    brand="Demo D2C Store",
    product_name="Cotton kurta",
    product_description=(
        "Indigo blue straight-cut cotton kurta, size M, white thread embroidery at the neck, "
        "full sleeves. Should arrive with the brand hang tag and the swing tag still attached."
    ),
    product_image="ORD1499.jpg",
    amount_paise=149900,
    payment_mode="COD",
    return_otp="4821",
    status="return_requested",
)
SEED_WALLET = dict(customer_id="CUST1", name="Priya", phone="98XXXXXX10", balance_paise=0)


@contextmanager
def connect():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    try:
        yield conn
        conn.commit()
    finally:
        conn.close()


def init_db(reset: bool = False) -> None:
    with connect() as conn:
        if reset:
            conn.executescript("DROP TABLE IF EXISTS orders; DROP TABLE IF EXISTS wallets; DROP TABLE IF EXISTS ledger;")
        conn.executescript(SCHEMA)
        if conn.execute("SELECT COUNT(*) FROM orders").fetchone()[0] == 0:
            conn.execute(
                "INSERT INTO orders VALUES (:id,:customer_id,:brand,:product_name,:product_description,"
                ":product_image,:amount_paise,:payment_mode,:return_otp,:status)",
                SEED_ORDER,
            )
            conn.execute(
                "INSERT INTO wallets (customer_id,name,phone,balance_paise) VALUES (:customer_id,:name,:phone,:balance_paise)",
                SEED_WALLET,
            )
