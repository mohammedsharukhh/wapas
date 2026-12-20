"""The demo order, in one place. EDIT these to match the phone you bring on stage."""

DEMO_PRODUCT_NAME = "iPhone 15 (128 GB, Black)"
DEMO_PRODUCT_DESCRIPTION = (
    "Apple iPhone 15, 128 GB, Black. Screen and back glass intact, no scratches. "
    "Returned in the original box with the USB-C cable."
)
# EDIT: the price your demo order shows. A placeholder until you set it.
DEMO_PRICE_RUPEES = 69900
# EDIT: last 4 digits of the demo phone's IMEI (Settings > General > About).
DEMO_IMEI_LAST4 = "0000"
# Catalogue photo in backend/assets/ (optional). The AI compares the rider's photo with it.
DEMO_PRODUCT_IMAGE = "ORD1001.jpg"

# Items above this price are refunded in full at the door only when the IMEI matches.
# Otherwise they get a part refund now and the rest after the hub check.
INSTANT_FULL_REFUND_LIMIT_RUPEES = 10000
