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
    serial_last4 TEXT,             -- last 4 of IMEI / serial the AI should see, optional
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

from . import demo_config as cfg

# Demo data, all sandbox. Edit the phone and price in demo_config.py.
SEED_ORDER = dict(
    id="ORD1001",
    customer_id="CUST1",
    brand="Demo Electronics Store",
    product_name=cfg.DEMO_PRODUCT_NAME,
    product_description=cfg.DEMO_PRODUCT_DESCRIPTION,
    product_image=cfg.DEMO_PRODUCT_IMAGE,
    serial_last4=cfg.DEMO_IMEI_LAST4,
    amount_paise=cfg.DEMO_PRICE_RUPEES * 100,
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
        cols = [r[1] for r in conn.execute("PRAGMA table_info(orders)").fetchall()]
        if cols and "serial_last4" not in cols:
            reset = True  # old kurta-era database: rebuild it
        if reset:
            conn.executescript("DROP TABLE IF EXISTS orders; DROP TABLE IF EXISTS wallets; DROP TABLE IF EXISTS ledger;")
        conn.executescript(SCHEMA)
        if conn.execute("SELECT COUNT(*) FROM orders").fetchone()[0] == 0:
            conn.execute(
                "INSERT INTO orders (id,customer_id,brand,product_name,product_description,product_image,"
                "serial_last4,amount_paise,payment_mode,return_otp,status) VALUES (:id,:customer_id,:brand,"
                ":product_name,:product_description,:product_image,:serial_last4,:amount_paise,"
                ":payment_mode,:return_otp,:status)",
                SEED_ORDER,
            )
            conn.execute(
                "INSERT INTO wallets (customer_id,name,phone,balance_paise) VALUES (:customer_id,:name,:phone,:balance_paise)",
                SEED_WALLET,
            )
