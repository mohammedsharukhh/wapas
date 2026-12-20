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

# Refund rule for the demo: the photo shows this iPhone (right model, a real phone,
# not a photo of a screen) -> full refund. Any other item -> no refund (hold).
# The IMEI is checked if it's visible, but it doesn't block the refund.
