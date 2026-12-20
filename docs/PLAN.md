# Wapas: the plan

**Parcel wapas, paisa turant.** (Parcel back, money right away.)

Return your cash-on-delivery parcel and get your money in your Paytm wallet before the rider leaves.

Team Bitbytecoders · Paytm Build for India AI Hackathon · Wallet theme · Finale 20 Dec 2026, Bengaluru

Contents: [Problem](#the-problem) · [Solution](#the-solution) · [How the AI works](#how-the-ai-works) · [Why Paytm](#why-paytm-can-win-this) · [Business and regulation](#business-model) · [Risks](#risks-and-answers) · [Demo](#demo-script-4-minutes) · [Today's build](#todays-build-team-of-3) · [Judge questions](#likely-judge-questions) · [One-pager](#one-page-submission)

---

## The hackathon brief

Wallet statement, word for word: *"2. Wallet: use the Paytm wallet to gain market share"*

- Make the wallet the default balance.
- The wallet as the way into the rest of BFSI (credit, insurance, investing).
- The wallet as a merchant and platform play.

Ground rules the judges score on: AI must be core (remove it and the idea stops working), size of prize, Paytm's right to win, regulatory realism (RBI, NPCI, DPDP Act, licensed route for wallets), and a 30 to 60 day pilot with one metric.

Shortlist round: a detailed case study and a **functional prototype**. A deck alone is not enough, and mock screens do not count.

## Why the obvious wallet ideas will be crowded

| Common pitch | Why it is weak here |
|---|---|
| AI spend categoriser or budget chatbot | The wallet works fine without the AI |
| Savings goals and round-ups | No AI needed; already in many apps |
| Voice payments in Indian languages | Paytm already has vernacular voice |
| Scam alert pop-ups | Alerts do not create wallet balances |
| Credit score from wallet history | Needs bureau and lender partners |
| Instant gig worker payouts | The payout itself needs no AI |
| AI agent that pays your bills | NPCI's agent protocol is still a proposal |

The gap: none of these brings new money into the wallet. A COD refund does.

## The problem

- About **60%** of Indian e-commerce orders are cash on delivery, and about **26%** of COD orders come back (Razorpay, Oct 2026; vendor blog, treat as rough).
- A COD buyer paid cash, so the brand has no card or UPI account to refund. Brands chase bank details by SMS or payout link, and the refund takes **5 to 7 days** (Razorpay).
- Brands wait for the warehouse to inspect the item, because nobody at the door can judge it. That wait is most of the delay.
- Each COD return costs a brand about **₹561** in shipping, blocked cash and damage (Razorpay), plus "where is my refund" support calls.
- Buyers who get instant refunds buy again **23%** more often in the next 30 days (Razorpay).

### Who it is for

- **Customer:** a COD buyer, often in a tier 2 or 3 town and often without a card, who waits a week for ₹1,500.
- **Brand:** a D2C fashion, footwear or accessories brand on Paytm's payment gateway with 20 to 35% of COD orders coming back.
- **Courier:** the reverse pickup partner, which already pays for wrong items it collects.

### User story

Priya orders a ₹1,499 kurta on cash on delivery and pays the rider in cash. It doesn't fit, so she books a return. Next day the rider comes and she gives her return OTP. The rider's app asks for photos (front, back, brand tag, MRP tag) and the seal number of the return bag. In about 10 seconds the AI says it matches the order: same design and colour, tags on, no wear. Priya picks Paytm wallet, and ₹1,499 lands before the rider leaves her door. She had no Paytm wallet, so she verifies her mobile number by OTP and gets a basic wallet. That evening she spends ₹300 at a kirana with a Paytm Soundbox. A week later Paytm offers full KYC to unlock transfers.

## The solution

At the door, the rider photographs the returned item; a vision model checks it against the order and a risk model picks a full, part or held refund; the money lands in the customer's Paytm wallet before the rider leaves.

**Remove the AI and the idea stops working:** without a reliable item check at the door, no brand will refund before the warehouse inspects the item, and the refund goes back to 5 to 7 days.

## How the AI works

1. **Order context:** the order ID pulls the brand's catalogue images, SKU, colour, size, price and any serial number.
2. **Guided capture:** live camera only, blur and light check; front, back, brand tag, MRP tag and the seal number. Each photo carries time and GPS, and the camera only opens inside a return pickup after the customer's OTP.
3. **Item match:** a vision-language model compares the photos with the catalogue and returns a structured verdict: right product, colour and size, tags present, signs of use or damage, serial number by OCR for electronics.
4. **Fraud signals:** photos of a screen, reused photos (image hash against past pickups, including the forward delivery photo), GPS that doesn't match the address.
5. **Refund decision:** a risk score (match confidence, price, category, customer and rider history) picks full refund now, part refund now with the rest after the hub check, or hold for the warehouse.
6. **Learning loop:** every hub scan confirms or overturns the doorstep verdict and resets next week's limits per brand and category.

**Data:** catalogue and order data through Paytm's gateway, rider photos, seal numbers, hub scans, return history. Photos show only the item, never the person, and are deleted 30 days after the hub check.

### How it answers the three wallet bullets

| Wallet bullet | How Wapas answers it |
|---|---|
| Make the wallet the default balance | COD buyers get a funded wallet without loading money; the refund stays and gets spent at Paytm merchants |
| Wallet as the way into BFSI | A basic OTP wallet gives a reason to do full KYC; repeat refunds build a payment history |
| Wallet as a merchant and platform play | Brands pay refunds through Paytm instantly; couriers plug in through one API |

## Why Paytm can win this

- PPSL already holds the brand's settlement as its payment aggregator, so the refund comes straight out of the brand's pending settlement with no extra float.
- Paytm owns the spend side: 1.64 crore Soundbox merchants where the refund can be spent (Q2 FY27 results).
- Razorpay already sends refunds to a wallet once a brand clicks refund, but that still waits for the brand's own inspection. Paytm's wallet is spendable anywhere, not tied to one brand.
- Shadowfax runs visual AI checks at reverse pickup to catch wrong items, but those checks release no money. Wapas connects the check to the refund.

### Paytm wallet status (Dec 2026)

- RBI cancelled Paytm Payments Bank's licence on 24 Apr 2026; the old wallet sat in that bank.
- PPSL got RBI in-principle approval to issue prepaid instruments, including wallets (reported 13 Nov 2026). Final approval needs a systems and cyber audit within six months.
- PPSL holds payment aggregator approval: online from 26 Nov 2025, offline and cross-border from 17 Dec 2025.
- RBI draft wallet rules (Apr 2026): full-KYC wallets up to ₹2 lakh, small wallets ₹10,000 with no transfers.

## Market and capture

- **Size (team to fill in):** COD orders a year × 26% returned × average order value. Use one public figure for annual e-commerce orders and show its source.
- **Capture:** start with D2C brands already on Paytm's gateway; each brand brings every COD buyer who returns.
- **Wallet value:** new wallets created, rupees refunded into wallets, share spent within 30 days.

## Business model

- Brands pay a small fee per instant refund (team estimate ₹8 to ₹15), less than payout links, support calls and lost repeat orders cost them.
- Paytm gains wallet balances, new wallet users at almost no acquisition cost, and spend at its merchants.
- Couriers lose less on wrong pickups and can be paid per verified pickup.

## Regulatory route

- **Pilot rails:** PPSL, as the brand's payment aggregator, pays the refund from pending settlement. Until the wallet is live, the pilot refunds to the customer's UPI ID, which is still instant.
- **Wallet credit:** once PPSL's PPI authorisation is final. RBI's draft PPI rules ask for refunds to be credited immediately.
- **Customer choice:** wallet or UPI at the door every time; nothing is preset.
- **Open questions to name on stage:** whether a basic OTP wallet can take a merchant refund under the final rules, and the limits for new users.
- **DPDP Act:** item-only photos, a consent notice in the rider app, deletion 30 days after the hub check.

## Risks and answers

| Risk | Answer |
|---|---|
| Rider never delivers but photographs the item | No delivery means no cash paid, so no refund is owed. Return photos only open after the customer's return OTP. |
| An old photo is reused | Live camera only, image hash check, time and GPS must match the pickup |
| Rider and customer collude and the customer keeps the item | Numbered seal bag in the photo, scanned at the hub in 1 to 2 days; if missing or different, the refund is taken back from the courier and both accounts are flagged |
| Used, damaged or swapped item | The model checks tags, wear and serial number; costly items get a part refund or a hold |
| The AI approves a wrong item | Losses capped per brand and category, tracked as the pilot metric |
| Customer wants a bank refund | UPI refund offered at the door |
| Brand doesn't trust it | The brand picks which categories and price bands qualify and sees every verdict on a dashboard |

## 30 to 60 day pilot

45 days, 2 to 3 D2C brands on Paytm's gateway, one courier, Bengaluru, about 5,000 COD returns.
**Metric:** loss on AI-approved instant refunds. **Target:** 0.5% of refund value or less. Above 2% stops the pilot.

---

## Demo script (4 minutes)

Two phones: **Rider app on the iPhone, Customer app on the Android phone**, one backend on a laptop.

1. Show the sandbox order: an iPhone (price set in `backend/app/demo_config.py`), cash on delivery, delivered and paid. Tap **Reset demo** first.
2. The customer has booked a return; the rider app shows the pickup.
3. At the "door" the customer gives the return OTP (`4821`), and the rider opens the camera.
4. The rider photographs the real iPhone on stage with its IMEI showing (box label or About screen), plus the seal bag number.
5. The AI verdict appears in about 10 seconds: same model and colour, screen intact, IMEI matches, full refund now.
6. Customer phone: the full price is credited with the animation.
7. Fraud try: a different phone model, then a screen showing the catalogue picture. Both are held.
8. The customer pays ₹300 at a mock kirana QR, then the app offers full KYC.
9. Close: refund time 10 seconds against 6 days, loss rate as the pilot metric.

**Bring:** the demo iPhone, a second phone of a different model for the fraud try, a printed seal bag, and a recorded backup video in case the Wi-Fi fails.

**Phones and the refund rule:** full refund at the door only when the IMEI matches the order. If the IMEI isn't visible, the customer gets a part refund now and the rest after the hub check.

**Keep it honest:** say which parts are real (camera, model call, ledger) and which are sandbox (Paytm wallet API, courier, KYC, brand dashboard).

## Today's build (team of 3)

| Who | Builds | Done when |
|---|---|---|
| iOS dev | Rider app in `ios/`: pickup list, OTP, camera (item + seal), upload, verdict screen | A real photo goes from the iPhone to the backend and the verdict shows |
| Android dev | Customer app in `android/`: wallet balance, refund credit animation, mock kirana QR spend | The balance moves within 2 seconds of the rider's check |
| Senior Android dev | `backend/` and the AI check; tests on about 10 photos of the right and wrong iPhone plus a photo of a screen; hosts it on one laptop on the venue Wi-Fi; leads integration | Right iPhone refunds, wrong model and screen photo hold, both phones reach the laptop |
| All three | Two full rehearsals and the backup video before the last hour | Demo runs in under 4 minutes |

Suggested order for the day:
1. First hour: backend running on the laptop (mock mode is fine), both apps hitting `/health` and `/pickups`.
2. Next: real AI key in, prompt tuned on the test photos; iOS camera and verdict; Android wallet animation.
3. Then: join everything, fraud demo, mock QR spend.
4. Last stretch: slides, two rehearsals, backup video.

---

## Likely judge questions

| Question | Answer |
|---|---|
| What if the AI approves a wrong item? | Limits per brand and category cap the loss, costly items get a part refund or a hold, and the hub check takes money back. Loss rate is the pilot metric. |
| Can the rider fake a return? | No delivery means no refund is owed; the camera only opens after the return OTP; live camera, GPS and time checks; the seal bag is scanned at the hub. |
| What if the rider and customer collude? | A missing or different item at the hub means the refund is taken back from the courier, which already pays for wrong pickups, and both lose their instant limits. |
| Isn't this just Shadowfax's AI check? | Shadowfax checks items to cut its own losses but releases no money. Wapas connects the check to an instant refund into a wallet. |
| Razorpay already refunds to a wallet. | That still waits for the brand to inspect and click refund. Wapas checks at the door, and Paytm's wallet works at any Paytm merchant. |
| Is a wallet refund allowed? | The customer chooses wallet or UPI each time. Wallet credit starts once PPSL's PPI authorisation is final; the pilot uses UPI refunds through PPSL as aggregator. |
| Why would a brand pay? | Each COD return already costs about ₹561 plus support time, and instant refunds bring 23% more repeat buys. |
| What about privacy? | Item-only photos, a notice in the app, deletion 30 days after the hub check. |
| Why would money stay in the wallet? | It's already there, it can be spent at nearby Soundbox merchants, and KYC unlocks more. |
| What does the pilot prove? | That AI-approved instant refunds lose 0.5% of refund value or less. |

## One-page submission

1. **Team and theme:** Bitbytecoders, wallet theme. iOS, Android and backend/AI roles.
2. **Customer and problem:** COD buyers wait 5 to 7 days for return refunds, because brands have no account to refund to and wait for the warehouse check. About 60% of orders are COD and about 26% of COD orders come back.
3. **Idea and how AI is core:** at the door, the rider photographs the returned item; a vision model checks it against the order and a risk model picks a full, part or held refund; the money lands in the customer's Paytm wallet before the rider leaves. Without the AI, brands must wait for the warehouse.
4. **Market and capture:** start with D2C brands on Paytm's gateway; every COD buyer who returns becomes a funded wallet user.
5. **Why Paytm:** PPSL already holds brand settlements as a payment aggregator, 1.64 crore Soundbox merchants to spend at, and the wallet is spendable anywhere.
6. **Regulatory and partner route:** PPSL as payment aggregator pays refunds from settlement; wallet credit once PPSL's PPI authorisation is final, UPI refunds until then; one courier partner; item-only photos under the DPDP Act.
7. **Pilot:** 45 days, 2 to 3 D2C brands, one courier, Bengaluru, about 5,000 COD returns. Metric: loss on AI-approved instant refunds, target 0.5% or less, above 2% stops the pilot.
8. **What we need:** sandbox access to Paytm's refund and wallet APIs, an introduction to one brand and one courier, and a Paytm mentor for the PPI rules.

## Sources

Figures as read on 10 to 12 Dec 2026: Razorpay (COD share, return rate, refund time, cost per return, repeat purchase), Paytm Q2 FY27 results, NewsBytes (PPSL wallet approval), Business Standard (PPSL aggregator licences), Business Today (RBI draft PPI rules), Shadowfax (visual AI at reverse pickup). Check each figure before putting it on a slide.
