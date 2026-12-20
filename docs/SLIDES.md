# Wapas pitch deck (text version)

The designed deck is [Wapas_pitch.pptx](Wapas_pitch.pptx). Speaker notes for the full story are in [PLAN.md](PLAN.md).

## 1. Wapas
*Parcel wapas, paisa turant.* Return a cash-on-delivery parcel and get your money in your Paytm wallet before the rider leaves.
Team Bitbytecoders · Paytm Build for India AI Hackathon · Wallet theme

## 2. COD buyers wait a week for their own money
- **60%** of Indian e-commerce orders are cash on delivery
- **26%** of COD orders come back
- **5 to 7 days** to refund, because there is no account to refund to
- **₹561** cost to a brand for each COD return

The brand waits for the warehouse to inspect the item, because nobody at the door can judge it. (Source: Razorpay, Oct 2026, rough figures)

## 3. Wapas: the refund lands before the rider leaves
1. **Photo at the door:** after the return OTP, the rider photographs the item and the numbered seal bag
2. **AI verdict in ~10 s:** a vision model checks it against the order: right item, tags on, not used, not a screen
3. **Wallet credited:** full refund, part refund or hold, into the customer's Paytm wallet

*Remove the AI and every refund waits for the warehouse again. The AI is the product.*

## 4. How the AI decides at the doorstep
1. Order context: catalogue photo, SKU, colour, size, price
2. Guided capture: live camera only, after the OTP; time and GPS on each photo
3. Item match: vision model returns a JSON verdict
4. Fraud signals: screen photos, reused photos, GPS mismatch
5. Refund decision: risk score picks full, part or hold
6. Learning loop: hub scan confirms or overturns, and resets limits

## 5. Live demo: two phones, one real return
1. iPhone ordered on COD, delivered and paid
2. Customer gives the return OTP
3. Rider (phone) shoots the iPhone with its IMEI showing, and the seal bag
4. AI verdict: same model, screen intact, IMEI matches, full refund
5. Customer (phone) sees the refund land
6. Fraud try: wrong model, then a photo of a screen, both held
7. ₹300 spent at a mock kirana QR

Real: camera photos, model call, refund rules and ledger, OTP check. Sandbox: Paytm wallet API, courier, KYC, brand dashboard.

## 6. Fraud is capped before money moves
- **Rider fakes a return:** no delivery means no cash paid, so no refund is owed; camera opens only after the OTP
- **Old or screen photo:** live camera only, image hash check, screen-photo detection
- **Rider and customer collude:** numbered seal bag scanned at the hub; refund taken back from the courier
- **AI approves a wrong item:** limits per brand and category cap the loss; costly items get part refund or hold

## 7. Why brands pay and why Paytm wins
**Brands:** each COD return already costs about ₹561 plus support calls; instant refunds bring 23% more repeat buys; fee of about ₹8 to ₹15 per instant refund (team estimate).
**Paytm:** PPSL already holds brand settlements, so no extra float; 1.64 crore Soundbox merchants to spend at; new funded wallets at almost no acquisition cost.

## 8. A route that fits today's rules
- **Pilot rails:** PPSL, as payment aggregator, pays from the brand's pending settlement; instant UPI refund until the wallet is live
- **Wallet credit:** once PPSL's PPI authorisation is final (in-principle approval reported Nov 2026)
- **Customer choice:** wallet or UPI at the door, every time
- **DPDP Act:** item-only photos, consent notice, deletion 30 days after the hub check

## 9. A 45-day pilot with one metric
**≤ 0.5%** loss on AI-approved instant refunds (above 2% stops the pilot). 2 to 3 D2C brands, one courier, Bengaluru, about 5,000 COD returns.

## 10. Our ask to Paytm
- Sandbox access to the refund and wallet APIs
- An introduction to one D2C brand and one courier
- A mentor for the PPI wallet rules

Team Bitbytecoders: iOS (Rider app) · Android (Customer app) · Senior Android (backend and AI)
