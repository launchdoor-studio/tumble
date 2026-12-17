# Tumble growth diagnosis + action plan

## Context
Tumble 3.1.1 has 0 paying users. The user wants to know where the funnel breaks (impressions → page views → downloads → retention → purchase), whether the cause is distribution or product, which feature should lead, and how to make Instagram work. Data was pulled read-only (ASC web analytics for app 6788386458, Aug 29–Nov 26 2026, plus code, metadata and web research). On approval, I'll write the findings up as a shareable report (artifact) and then make the changes listed below, one batch at a time.

## What the data shows (90 days)
| Stage | Number | Rate | Benchmark / note |
|---|---|---|---|
| Impressions | 6,325 (up from ~260/wk to ~720/wk) | — | Rising since the 3.1 keyword change |
| Product page views | 349 (flat at ~25–30/wk) | **5.5% tap-through**, falling to ~4% in Nov | Healthy is 10–20%+ |
| First-time downloads | 88 | ~25% page→download | Fine; the page itself converts |
| Sessions (opted-in devices) | 125 total, ~2 active devices/wk | — | Uninstalls 22 vs installs 25 (opted-in) → most people try it once |
| Paid | 0, with 1 $0 restore | — | A freemium median of 2.1% predicts ~2 buyers from 88 downloads |

**Diagnosis, in order of impact**
1. **Volume is the real problem.** At 88 downloads, even a median freemium app would have about 2 buyers. Nothing about monetization can be read until downloads are 10× higher.
2. **Impressions → page views is the leak the user noticed.** The new broad keywords (sepia, monochrome, black white, golden hour…) put Tumble into searches where it ranks low against big apps. Searchers see only the icon, the title "Vintage Photo Editor" (generic) and the first 3 screenshots, so they scroll past. More impressions with flat views means the new keywords bring in low-intent traffic.
3. **The free tier is enough for most people.** Camera, import, all 4 postcard frames, notes, crop, Drawer, no watermark and 6 looks are all free. Paying buys only 15 more looks. The paywall appears only on exporting a premium look, and there's no onboarding offer, trial or price anchor. Competitors gate much harder: Stampa needs a subscription for everything; Dazz Cam has a weekly subscription plus a ~$19.99 lifetime option. RevenueCat 2026 benchmarks: hard paywall 10.7% vs freemium 2.1% at D35, and $2.32 vs $0.27 revenue per install at D14.
4. **Retention can't be measured.** PostHog has received nothing from any 3.x build, so we can't see where first sessions end.
5. **Instagram signal already exists.** Reels showing the framed postcard/print object got 1,305, 618, 555 and 441 views. Headline-over-model reels ("After the show", "One photo. Two moods.") got 46–152. With 6 followers, the reels reach almost no one beyond the first test audience. The content reads as polished ads with stock-looking models. There's no real person, no hand or phone, no before→after reveal in the first second, and posting is irregular.

## Lead feature decision (recommendation)
Lead with **"turn photos you already have into vintage postcards"**: editor-first import, with the postcard as the signature output. The camera stays as a secondary mode. Reasons: search intent is editor-shaped, the best-performing reels are the postcard object, and the 2026 stamp/scrapbook wave (Stampa, StampCam, Stampt, Stampo…) shows demand for a collectible output, not just another filter. Prequel and Picsart compete on breadth; Tumble can't win on breadth. The camera feedback from one friend isn't enough evidence to change direction.

**Update, Dec 17 2026:** decided to make the camera the first screen in 3.2, shaped like an instant camera. Home felt like a menu in front of the app. The postcard stays the output, and Library sits next to the shutter, so library-first use (28 of 31 picks) is still one tap away. Measure it with `camera_viewed`, `source_selected` and `film_shelf_opened`.

## Actions (to execute after approval)
**A. Instrument first (blocking)**
- Fix the PostHog token injection for Xcode Cloud (`app/project.yml`, `app/ci_scripts/`, `TumbleAnalytics`). Verify events arrive from a TestFlight build. Track the funnel: onboarding → first import → first look applied → premium look previewed → paywall shown → export.

**B. Search result tap-through (ASO)**
- Rework the title/subtitle toward postcard + film intent (e.g. "Tumble: Vintage Postcard Cam"). Check candidates in Astro MCP for popularity vs difficulty and drop keywords where rank is >50.
- Redo the first 3 screenshots as big before→after transformations and the postcard print (`mockups-appstore-v*`, `metadata/version/`). Use the screenshot pipeline from commit b0e23e2.
- Run Product Page Optimization for icon and screenshot variants.

**C. Monetization**: see "Free vs paid" and "Onboarding & paywall design" below.

**D. Instagram / TikTok system**
- Make 3 formats repeatable from the existing Remotion `ad` pipeline, post daily for 30 days, and cross-post to TikTok:
  1. 1-second before→after reveal on an ordinary phone photo, ending on the postcard.
  2. Hands/phone POV: "turning my camera roll into postcards", photo-dump style.
  3. Carousel/slideshow: "your trip photos as 1998 postcards" (slides 1–10).
- Drop headline-over-stock-model creative. Real or real-looking everyday photos only, per CLAIMS.md.
- Seed 5–10 micro-creators (film/photo-dump niche) with free Complete codes.
- Publish only on your explicit request per AGENTS.md (Goggles, `--destination gettumbleapp`).

## Verification
- Weekly: `asc web analytics metrics --app 6788386458 --frequency week --measures impressionsTotal,pageViewCount,units,conversionRate`. Target tap-through ≥10% and downloads ≥5/day within 4 weeks of B+D.
- Confirm PostHog 3.x events via HogQL; read the funnel drop-offs after 2 weeks.
- RevenueCat dashboard: paywall views → trials → purchases after C ships.

---

## Product direction

**Positioning:** Tumble turns your camera roll into keepsakes: postcards, stamps, scrapbook pages. It isn't another filter app. Filters are a commodity: Dazz Cam has dozens of cameras, and Prequel and Picsart have AI and endless effects. The finished object is what Tumble can own. Instagram already agrees: the postcard reels got 4–10× the views of the others.

**Changes to current features**
- Postcard becomes the main feature: front and back, a postmark with date and place, stamp styles, paper textures.
- No new looks. Improve the most-used ones, and make sure the strongest looks include some free ones.
- Drawer → Collection: albums, the monthly roll recap, and scrapbook pages exported from it.
- The camera is the first screen (an instant camera), with Library next to the shutter.
- Free postcards carry a small postmark watermark that Complete removes.

**New features, in order:** photo dump batch (10 photos, one look, a 4:5 carousel) → stamp maker (photo + sticker) → flip video (built with the postcard back) → scrapbook page (9:16).

**Added after the competitor review (Eight Shot, Pico Cam, 2026-12-16):**
- **Translated App Store listing.** Pico Cam ships in 16 languages. Downloads are the biggest problem, and translating the listing is the cheapest way to show up in more countries' searches. The listing comes first; the app's own text follows later.
- **Drawing on the postcard back.** Pico Cam lets people draw on the print. A finger-drawn signature or doodle beside the typed note makes the card feel more like theirs (endowment), using PencilKit.
- **Photo-booth strip.** Eight Shot sells a four-shot strip. Here it's 4 photos from the camera roll in one look, as a vertical strip. It's a well-known keepsake, it works on Instagram, and it reuses the photo dump's multi-photo picker.
- **Seasonal postcard and stamp designs.** Eight Shot drops limited film packs for Halloween and Christmas. Tumble drops seasonal postcard and stamp designs instead of filters: a reason to come back and something to post. Call a design "limited" only if it really goes away (CLAIMS.md).

**Looked at and not doing:** shared albums (needs a server and accounts, and would break the "no Tumble photo cloud" claim), make-your-own-film sliders, double exposure, a shot counter and a Dynamic Island camera (revisit now that the camera is the first screen).

**Not doing:** AI effects, more filter packs as the paid product, or a public Android launch before iOS converts.

**Build order:** see "Release roadmap" at the end. Every feature is mapped to a version there.

## Free vs paid

| | Free | Tumble Complete |
|---|---|---|
| Looks | 6 (include 1–2 of the best) | All 21 |
| Plain photo export | Clean, no mark | Clean |
| Postcards | 2 styles, front only, "Posted with Tumble" postmark | All styles, back side + note, custom postmark, no Tumble mark |
| Flip video | — | ✓ |
| Drawing on the back | — (part of the back side) | ✓ |
| Stamps, photo dump, photo-booth strip, scrapbook | Try once, with the postmark | Unlimited, clean |
| Seasonal designs | One free design per drop | All |
| Collection | ✓ | ✓ + monthly roll recap export |

Free must be good enough to deliver a real "wow" and to spread (every free postcard advertises Tumble). Paid buys the things people want to show off, not just more filters.

---

## Onboarding & paywall design

### The psychology it's built on
| Principle | What it means here |
|---|---|
| **Aha before ask** | No one pays for something they haven't felt. The first postcard of *their own* photo is the aha, and nothing comes before it. |
| **Endowment / IKEA effect** | People value what they made and what feels already theirs. The paywall shows *their* postcard, not stock images. Premium items are previewed on their photo, so locking them feels like losing something they already have. |
| **Loss aversion** | "Remove the postmark from *your* card" converts better than "Get premium frames". Show the clean version next to the marked one. |
| **Peak-end rule** | Ask at the emotional peak (the card flipping over with their photo), never after a frustration. |
| **Commitment & consistency** | One small choice in onboarding ("What are you making?") makes people more likely to follow through, and it personalises the result. |
| **Goal gradient** | Show a short progress indicator (3 steps), so people feel they're almost done. |
| **Anchoring & default effect** | Show the higher price first or alongside, and pre-select the plan you want most people to take. |
| **Reducing purchase anxiety** | State the terms plainly: "Pay once, yours forever", or for a trial, a timeline with a reminder before it charges. Anxiety, not price, is the most common reason people back out. |
| **Reciprocity** | Give a real gift before asking: a free postcard, saved and shareable, with no strings attached. |

**Hard rules (CLAIMS.md + App Review 3.1.2):** no fake reviews or user counts, no fake countdowns or "only today" unless the offer really ends, a visible close button, a clear price, and Restore Purchases.

### Onboarding flow (target: under 20 s to the first postcard, under 60 s total)

1. **Welcome (one screen, about 3 s)**
   - Looping 4 s animation: a plain phone photo turns into a postcard, which flips to a handwritten back.
   - Headline: "Turn your camera roll into keepsakes."
   - Button: "Make your first postcard". No sign-in, no slides.
2. **One question (commitment + personalisation)**
   - "What are you making today?" Options: Trip · Friends · Family · Just a moment.
   - The answer picks the default look and the postmark text (e.g. Trip → Golden Hour + "Greetings from…").
   - It also gives analytics a segment. Make it skippable.
3. **Pick a photo**
   - System photo picker, no permission prompt.
   - Hint: "Pick one you love that looks a bit plain."
4. **The reveal (aha + peak)**
   - The photo develops into the chosen look over about 1.5 s, slides into a postcard with today's postmark, and flips once to the back with a pre-filled editable note ("Wish you were here.").
   - A light haptic on the flip.
   - Below it: swipe through looks (premium ones show a small lock but still preview), plus "Write on the back".
5. **Save, the gift (reciprocity)**
   - "Save postcard" saves the free version (with postmark) to Photos and the Collection.
   - Confetti-free. A paper "thunk" sound and a "Saved to your Collection" toast.
6. **Paywall #1: onboarding offer, at the peak**
   - Shown once, right after the first save. Hero: *their* postcard, cycling through 3 premium looks and with the postmark removed (details below).
   - If they close it, they go straight to the home screen.
7. **Notification ask, only now, with a reason**
   - "Get your monthly roll: a recap of your keepsakes on the 1st." This sets up the return trigger.
8. **Analytics consent:** move it here or to the first launch of the home screen. It must come after the aha, not before.

**Measure:** onboarding started → question answered → photo picked → postcard revealed → saved → paywall seen → purchase. Targets for the first month: ≥70% reach the reveal, ≥50% save.

### Paywall design (one template, shown with different context)

```
┌──────────────────────────────────┐
│ ✕                       Restore  │  ← close visible from the start
│   ┌──────────────────────────┐   │
│   │  [THEIR postcard, auto-  │   │  ← cycles 3 premium looks +
│   │   cycling, postmark off] │   │    flips to show the back
│   └──────────────────────────┘   │
│  Make every photo a keepsake.    │  ← outcome, not "unlock 15 looks"
│  ✓ All 21 film looks             │
│  ✓ No Tumble postmark            │
│  ✓ Postcard backs, notes, flip video │
│  ✓ Stamps, photo dumps, scrapbooks │
│  ┌────────────┐ ┌──────────────┐ │
│  │ Lifetime   │ │ Yearly       │ │  ← lifetime pre-selected
│  │ $19.99     │ │ $9.99/yr     │ │    (see pricing decision)
│  │ BEST VALUE │ │ 7 days free  │ │
│  └────────────┘ └──────────────┘ │
│  [      Make it mine      ]      │  ← ownership verb
│  Pay once · Yours forever        │  ← anxiety reducer under the CTA
│  Terms · Privacy                 │
└──────────────────────────────────┘
```

**Copy rules:**
- Benefits are written as outcomes and in the order people value them, with the postmark second because it's the loss.
- The CTA verb fits ownership: "Make it mine" or "Keep them all", not "Purchase" or "Upgrade".
- Never show a feature list without their photo above it.

### Where the paywall appears (contextual, each with a specific headline)
| Trigger | Headline | Why it works |
|---|---|---|
| End of onboarding (once) | "Make every photo a keepsake." | Peak-end, high intent on day 0, when most purchases in photo apps happen |
| Tapping "Remove postmark" on the save screen | "Your card, without our stamp." Clean and marked side by side | Loss aversion on their own work |
| Saving with a premium look they previewed | "Keep [Golden Hour] on this postcard." | Endowment: they already "had" it |
| Tapping the postcard back, flip video, stamp or photo dump after the free try | "[Feature] is part of Complete." | Desire is highest at the moment of intent |
| 3rd saved keepsake (once) | "You've made 3 keepsakes. Keep going with everything." | Goal gradient and identity ("I'm someone who makes these") |
| Settings / Collection banner | Quiet, never a popup | Always available |

**Frequency cap:** at most one unprompted paywall per session. Contextual ones show only when the user taps something locked.

### Pricing (decided 2026-11-27): yearly + lifetime
| Plan | Price | Paywall role |
|---|---|---|
| **Lifetime** | $19.99 one-time | Pre-selected, "Best value". Keeps the "own it" promise. |
| **Yearly** | $9.99/yr with a 7-day free trial | The low-risk way in, and the only plan that can have a trial. |

**Why only two plans**
- **No weekly:** Tumble is used in bursts (trips, birthdays, the monthly roll). A weekly charge bills people for weeks they don't use the app, which leads to refunds and "scam" reviews. It also contradicts "a slower camera you can own".
- **No monthly for now:** people would subscribe for one trip and cancel. A third option also slows the decision and spreads the tiny volume across more plans.
- **Lifetime vs yearly:** lifetime costs 2× the yearly price and pays for itself in 2 years, so it's an easy choice.

**Paywall details**
- When yearly is selected, show the trial timeline: Today → full access; Day 5 → reminder; Day 7 → billed $9.99. Send a real reminder on day 5 (local notification).
- Under the CTA, the line changes with the plan:
  - Lifetime: "Pay once · Yours forever".
  - Yearly: "Free for 7 days, then $9.99/year · Cancel anytime".
- **Regional pricing:** check India and other lower-income markets (the only transaction so far was from India). Use the asc-ppp-pricing skill.

**Store / code setup**
- **Lifetime:** keep the existing non-consumable `com.tumble.pack.all` and change its price from $4.99 to $19.99, so current owners and restored legacy Plus/Unlimited purchases keep Complete.
- **Yearly:** add an auto-renewable subscription (a new subscription group, e.g. `com.tumble.complete.yearly`) with a 7-day free-trial introductory offer. It needs subscription review screenshots and metadata.
- **RevenueCat:** both products grant the same `complete` entitlement. Use one offering with two packages, `$rc_lifetime` and `$rc_annual`. Sync with the asc-revenuecat-catalog-sync skill.
- **App Review 3.1.2:** the paywall must show price, period, trial terms, Terms and Privacy links, and Restore.

**Wording to change everywhere** (from "No subscription" to "Pay once, or try it free"):
- App Store description ("PAY ONCE" section) and promotional text
- Instagram bio
- Website
- `marketing/PRODUCT.md` and `marketing/CLAIMS.md` (the verified claims "no subscription" and "Tumble Complete is a one-time purchase")
- Paywall copy in `CompletePaywallView.swift`

**Judging it:** at 1–3 downloads a day, A/B tests won't reach significance. Run this setup for 4 weeks unchanged, then check:
- paywall view → trial start
- trial → paid
- lifetime vs yearly split

Change one thing at a time, and act only on big differences (2× or more). If almost nobody picks yearly, add a monthly plan at about $3.99 as a price anchor.

### After the first session (retention → late conversions)
- **Monthly roll on the 1st:** a local notification and an in-app recap ("Your November roll: 6 keepsakes"), shareable. People come back and share it.
- **Day-2 local notification (if allowed):** "Your postcard is waiting for a back: write a note to someone." This leads to the back side, which is a premium touchpoint.
- **Dismissed-paywall follow-up:** after 3+ keepsakes and 7 days, offer a real introductory price once (Apple introductory or promotional offer). It must be real and time-boxed, never a fake countdown.

### Implementation map (when we build it)
- Onboarding: rewrite `app/Tumble/Screens/TumbleThreeOnboarding.swift` (it currently shows film chips on a sample image, and the analytics consent comes before the aha).
- Paywall: rebuild `app/Tumble/Screens/CompletePaywallView.swift`, which today says "Unlock fifteen more looks" over one price. Give it a `source`-driven headline, and fold `PackPaywallView.swift` into it.
- Gates: `FinishView.swift` (premium export already triggers a paywall; add the postmark toggle), `PostcardSaveSheet.swift`, `LookPickerView.swift`.
- Store: `app/TumbleKit/Store/PurchaseManager.swift`, plus RevenueCat offerings and paywall experiments (asc-revenuecat-catalog-sync skill for new products).
- Events: add `onboarding_step`, `paywall_shown{source}`, `paywall_plan_selected`, `purchase{source,plan}` to TumbleAnalytics. This depends on the PostHog fix landing first.

---

## Release roadmap (from 3.1.1)

**Rules for the roadmap**
- **Features ship when the thing they depend on exists:**
  - The onboarding reveal needs the postcard back and postmark.
  - The postmark watermark needs a way to remove it, which is the new paywall.
  - The paywall may only list features that have already shipped.
- **One theme per version,** so each release's effect is visible in analytics.
- **3.4–3.6 can swap order:** post a hand-made reel of each feature's result before building it, and build whichever gets the most views first.
- **App Store listing changes with every version:** title, subtitle and keywords need a version submission, and screenshots should show the new feature.

### 3.1.2 — See the funnel (patch)
**App**
- Fix PostHog token injection in Xcode Cloud (`app/project.yml`, `app/ci_scripts/`, TumbleAnalytics); verify 3.x events arrive from TestFlight.
- Track the current funnel with events: app open → import or capture → look applied → premium look previewed → paywall shown → export / purchase, each with `source`.

**Store and marketing** (no new features)
- New title and subtitle with postcard + film intent (e.g. "Tumble: Vintage Postcard Cam"), checked in Astro MCP. Drop keywords ranking >50.
- First 3 screenshots redone as before→after and postcard prints of the current app.
- Start a Product Page Optimization test for the icon and screenshots (no release needed).
- Translate the App Store listing (title, subtitle, keywords, description, promotional text) into the largest markets first, e.g. Spanish, Portuguese (Brazil), French, German, Japanese, Korean, Italian. Use the asc-localize-metadata skill, and check translated keywords in Astro MCP per country. The app's own text stays English for now.
- Start the daily Instagram/TikTok formats (before→after reveal, hands POV, photo-dump carousel). Stop the headline-over-model creative.

**Before 3.2:** 2 weeks of event data. Record the baseline: tap-through, downloads/day, how many reach a second session, and the most-used looks.

**Baseline, recorded 2026-12-16 (App Store Connect; PostHog still to add)**

| | 3.1.1 listing (Nov 20–30, 11 days) | 3.1.2 listing (Dec 1–14, 14 days) |
|---|---|---|
| Title / subtitle | Vintage Photo Editor / Retro Film Camera & Filters | Vintage Camera & Film / Retro Filters, Y2K & Postcards |
| Impressions per day | ~253 | ~38 |
| Product page views | 50 | 27 |
| Tap-through (views ÷ impressions) | 1.8% | 5.1% |
| First-time downloads | 13 (1.2/day) | 15 (1.1/day) |
| Page → download | 26% | 56% |
| Purchases | 0 | 0 |

- Impressions fell ~85% from 1 December, when the 3.1.2 listing went live. The title dropped "Photo Editor" and the keywords dropped "grain" and "faded". Downloads held at about 1 a day, so the lost impressions were mostly people who never tapped.
- Downloads are still about 1 a day against the target of 5. Getting into more searches (the translated listing, better keywords) matters more than raising tap-through.
- Retention (opted-in devices only): 21 sessions in two weeks, about 2 active devices a week.

**PostHog, App Store installs, Nov 27 – Dec 14** (project 771740, `build_channel = app_store`, test-account cohort excluded). Only 17 people, so read these as directions, not rates.

| Step | People | Of installs |
|---|---|---|
| Installed | 17 | 100% |
| Home viewed | 16 | 94% |
| Picked a photo | 13 | 76% |
| Opened Studio | 13 | 76% |
| Previewed a look | 12 | 71% |
| Opened Finish | 7 | 41% |
| Chose postcard | 3 | 18% |
| Saved or shared | 3 | 18% |
| Saw a paywall | 2 | 12% |
| Came back on another day | 4 | 24% |
| Purchased | 0 | 0% |

- **The biggest leaks are Studio → Finish (13 → 7) and Finish → save (7 → 3).** Most people try a few looks and leave without a finished photo, so they never get the "aha". This is what the 3.2 onboarding reveal and the postcard-first flow have to fix.
- **People edit photos they already have, not new shots.** 28 photo picks came from the library and 3 from the camera. That backs keeping Library one tap from the first screen. The 3.2 camera has Library right next to the shutter.
- **Postcards win when people get to Finish.** Postcard was picked in 6 of 8 format choices, and 2 of the 3 saves were postcards (Bordered Film, Classic Instant).
- **Most-used looks are the free Core ones**, partly because they come first: Sunbleached (10 people), Warm Archive (9), Everyday (8), Overcast (8), Faded Instant (5). The most-previewed premium looks were Sepia Print and Pool Party (4 each), then Fogged, Platinum, Camcorder and Date Stamp (3 each). 4 of 10 Finish visits used "Original", with no film applied.
- **The paywall barely shows:** 3 views from 2 people (2 from Settings, 1 when saving with Charcoal), and no purchases. That fits the plan's view that the free tier gives almost everything away.
- **Data quality:** on Dec 5, events from another app (`glow_*`, `onboarding_focus_chosen`, no `build_channel`) arrived in this project. Always filter on `build_channel = app_store`, and check which app shares this project token.

### 3.2.0 — Postcard-first front door
**The camera is the app** (decided Dec 17 2026, replacing the Home "desk" and tabs)
- Home is removed. The app opens on an instant camera: a cream body, a square viewfinder showing the loaded film live, a print slot, and Film · shutter · Library along the bottom. Collection and Settings are buttons on the body; the Collection button is a little pile of your last two prints, so a saved print visibly lands somewhere.
- Film opens a shelf of film boxes grouped by pack. Each box shows a sample through its film; Complete films carry a padlock and open the Complete paywall.
- A shot comes out of the slot as a print once, develops, then opens in Finish. A library pick is already a picture, so it skips the print and opens straight in Adjust (Done → Finish). Share or Save is the last step. Closing without either asks "Throw this print away?", so a print never comes back out of the camera.
- Adjust (from Finish): swap the base film, or lay a second film on top of the first film's result, each with its own strength; plus crop. A Complete film on top is gated at export like a Complete base film. Measure with `film_layer_added`.
- Drawer is renamed Collection (done): same prints grouped by month, including the "From the roll" legacy prints. Only the name changed, so stored prints need no migration; analytics keeps the `drawer` screen name.

**Postcard 2.0**
- Front and back. The back holds the handwritten-style note, with an editable pre-filled "Wish you were here."
- Postmark with date and place. Place comes from the photo's location data if present, otherwise typed. Never ask for location permission.
- Stamp styles (decorative postage stamp on the back) and paper textures.
- In-app flip animation with a haptic.
- Draw on the back with a finger (PencilKit): a signature or doodle beside the typed note, with undo and one pen colour to start.

**Onboarding (new, built Dec 17 2026)**
- Welcome + "Make your first postcard".
- The question "What are you making today?" (A trip · Friends · Family · Just a moment, skippable). The answer loads a free film and writes the first line on the back: Sunbleached "Wish you were here." · Faded Instant "Miss you already." · Warm Archive "Thinking of you." · Everyday "A good day." (also Skip).
- The real camera with that film loaded and one hint. Film opens a shelf of only the free films with one line, "15 more films with Tumble Complete", so onboarding never shows the paywall; Collection and Settings wait until the first postcard is done. The camera asks for access only when the shutter is tapped; Library needs no permission.
- The first photo (shot or library) always develops as a print, then opens as a postcard (not Finish): "There it is." → turn it over → first line written, editable → Save postcard (front and back to Photos and the Collection) with a toast. If Photos is refused it can be kept in Tumble only.
- Analytics consent moved to after the first save, only where required. Then the ordinary camera.
- Events: onboarding_started, onboarding_answered, onboarding_step_completed, onboarding_completed (see ANALYTICS.md).
- 3.3 inserts the onboarding paywall after the save, before consent.

**Free vs Complete:** unchanged in this version (all postcard features free, no watermark). The goal is to measure the new aha and retention cleanly before monetizing.

**Store:** screenshots and preview video rebuilt around the postcard flip; description rewritten for "camera roll → keepsakes".

**Before 3.3:**
- ≥70% of new users reach the reveal and ≥50% save a postcard.
- Second-session rate is better than the 3.1.2 baseline.

### 3.3.0 — Tumble Complete (monetization)
**Pricing and store**
- Lifetime: `com.tumble.pack.all` raised to $19.99. Existing owners and restored Plus/Unlimited purchases keep Complete.
- Yearly: new auto-renewable `com.tumble.complete.yearly`, $9.99 with a 7-day free trial. Submit it with subscription review screenshots early, because it needs Apple's review.
- RevenueCat: one offering with `$rc_lifetime` + `$rc_annual`, both granting the `complete` entitlement.
- Regional (PPP) prices, India first.
- App Store offer codes, used to seed 5–10 creators.

**Free/paid split** (matches the "Free vs paid" table)
- Free: 6 looks (re-chosen with 3.1.2 data so 1–2 of the best are free), 2 postcard styles, front only, and a "Posted with Tumble" postmark on postcards. Plain photo exports stay clean.
- Complete: all 21 looks, all postcard styles, the back side + note, custom postmark, no Tumble mark, and flip video export.

**New premium feature:** flip video export, an on-device short video of the card flipping from photo to back. It's the headline reason to pay in this release.

**Paywall (new template, replaces CompletePaywallView + PackPaywallView)**
- Their own postcard as the hero, cycling premium looks with the postmark removed.
- Outcome headline and benefits listing only shipped features.
- Lifetime pre-selected.
- Trial timeline shown when yearly is selected.
- CTA "Make it mine", with the line under it changing per plan.
- Visible close button, Restore, Terms, Privacy.
- **Plans are read from the RevenueCat offering,** so a monthly anchor plan can be added later without an app release.

**Paywall triggers**
- Once after the first save in onboarding (onboarding step 6).
- Tapping "Remove postmark" (clean vs marked side by side).
- Saving with a previewed premium look.
- Tapping the back side or flip video.
- After the 3rd saved keepsake (once).
- A quiet banner in Settings and the Collection.
- Cap: one unprompted paywall per session.

**Notifications (first use)**
- Permission asked at trial start ("we'll remind you before day 7").
- Day-5 trial reminder (local).
- Day-2 nudge "Your postcard is waiting for a back" for those who allowed notifications.

**Events:** `paywall_shown{source}`, `paywall_plan_selected`, `trial_started`, `purchase{source,plan}`.

**Wording changes shipped with this version:** "No subscription" → "Pay once, or try it free" in:
- the App Store description and promotional text
- the Instagram bio
- the website
- `marketing/PRODUCT.md` and `marketing/CLAIMS.md`

**Existing free users** will start seeing the postmark on new postcards. Old exports are untouched. With this few users, no grandfathering is needed; mention it in What's New.

**Before 3.4:** 4 weeks of data on:
- paywall view → trial / purchase
- trial → paid
- lifetime vs yearly split

If almost nobody picks yearly, add the monthly ~$3.99 anchor plan through RevenueCat (no release needed).

### 3.4.0 — Photo dump
- Pick up to 10 photos and apply one look to all, with per-photo crop optional.
- Export as 4:5 in the order they were picked, shared as one set to the share sheet so Instagram posts it as a single carousel.
- **Free vs Complete:** free can do one photo dump, with the postmark. Complete is unlimited and clean.
- Add Photo dump to the home shortcuts and paywall benefits (paywall trigger on the second dump).
- Refine the 3–5 most-used looks using the analytics data (improve only, no new looks).
- Dismissed-paywall follow-up: after 3+ keepsakes and 7 days, a real one-time introductory or promotional offer. No fake countdown.
- **Photo-booth strip:** pick 4 photos, apply one look, and export a vertical strip (classic white or black border, optional date line). It reuses the photo dump picker.
  - Free vs Complete: free gets one strip, with the postmark. Complete is unlimited and clean.
  - Add it to the home shortcuts and paywall benefits.
- Store: a screenshot and reel for photo dumps and the photo-booth strip.

### 3.5.0 — Stamps
- Stamp maker: any photo in any look, cut out as a postage stamp with a serrated edge, denomination and postmark.
- Save as a photo or as a sticker (transparent PNG to Photos or the share sheet, usable in iMessage and Instagram stories).
- Stamps can be placed on the postcard back, linking to Postcard 2.0's stamp styles.
- **Free vs Complete:** free gets one stamp, with the Tumble postmark. Complete is unlimited, with all stamp shapes.
- Add Stamp to the home shortcuts, paywall benefits and the Collection.
- Store: a screenshot and reel for stamps.

### 3.6.0 — Collection & scrapbook
- Collection grows from a monthly list into albums (trip, people, custom) plus all postcards, stamps and photo dumps in one place.
- Monthly roll recap on the 1st: an in-app recap ("Your November roll: 6 keepsakes"), shareable as an image. Free to view; exporting it is Complete.
- Notification ask for non-trial users with the reason "Get your monthly roll on the 1st", then the monthly local notification.
- Scrapbook page: arrange several postcards, stamps and photos on one 9:16 page, with paper backgrounds and tape/corner details, and export it for stories.
  - Free: one page, with the postmark. Complete: unlimited and clean.
- Add Scrapbook to the home shortcuts and paywall benefits.
- Store: a screenshot and reel for scrapbook pages.

### Outside app releases (ongoing)
- **ASO:** a keyword and Product Page Optimization review each version; weekly `asc web analytics metrics` check.
- **Instagram/TikTok:** daily posting from 3.1.2 on. A test reel for each upcoming feature 2–3 weeks before it's built. Creator seeding from 3.3 (offer codes).
- **Seasonal drops (from 3.5):** a few postcard and stamp designs per season (Halloween, the holidays, Valentine's, summer), shipped with that season's release, part of Complete, with one free design per drop. Post a reel for each drop. Mark a design "limited" only if it is really removed afterwards.
- **App translation:** after 3.3, translate the app's own text into the languages whose translated listings bring the most downloads.
- **Android:** stays in closed beta. Before any public launch, add the yearly and lifetime products to Google Play under the same RevenueCat entitlement.
- **Not on the roadmap:** AI effects, new filter packs as the paid product, weekly plans.

### Every feature → version (checklist)
| Feature / change | Version |
|---|---|
| PostHog fix + funnel events | 3.1.2 |
| New title / subtitle / keywords / first screenshots | 3.1.2 |
| Product Page Optimization test | 3.1.2 (no release) |
| Translated App Store listing | 3.1.2 |
| Camera first: instant camera, film shelf, print eject → Finish + Adjust (Home removed) | 3.2 |
| Drawer renamed Collection (with migration) | 3.2 |
| Postcard front + back, note on back | 3.2 |
| Postmark with date and place | 3.2 |
| Stamp styles on postcard, paper textures | 3.2 |
| In-app flip animation | 3.2 |
| Drawing on the postcard back | 3.2 |
| New onboarding (welcome, question, picker, reveal, save gift) | 3.2 |
| Analytics consent moved after first save | 3.2 |
| Onboarding events | 3.2 |
| Flip video export | 3.3 |
| Free/paid split (6 looks, 2 styles, front only) | 3.3 |
| Re-chosen free looks | 3.3 |
| "Posted with Tumble" postmark watermark (free) | 3.3 |
| Lifetime $19.99 (`com.tumble.pack.all`) | 3.3 |
| Yearly $9.99 + 7-day trial | 3.3 |
| RevenueCat offering (lifetime + annual) | 3.3 |
| Regional / PPP pricing | 3.3 |
| Offer codes for creators | 3.3 |
| New paywall template (personal hero, outcome copy, trial timeline) | 3.3 |
| Onboarding paywall (step 6) | 3.3 |
| Contextual paywall triggers + frequency cap | 3.3 |
| Trial-start notification ask, day-5 reminder, day-2 nudge | 3.3 |
| Paywall and purchase events | 3.3 |
| "Pay once, or try it free" wording everywhere | 3.3 |
| Monthly anchor plan (if yearly underperforms) | after 3.3 data (no release) |
| Photo dump batch (10 photos, 4:5, ordered carousel) | 3.4 |
| Photo-booth strip (4 photos, vertical) | 3.4 |
| Refine most-used looks | 3.4 |
| Dismissed-paywall follow-up offer | 3.4 |
| Stamp maker (photo + sticker, serrated edge) | 3.5 |
| Stamps placed on postcard back | 3.5 |
| Collection albums | 3.6 |
| Monthly roll recap + notification | 3.6 |
| General notification ask (monthly roll reason) | 3.6 |
| Scrapbook page (9:16) | 3.6 |
| Seasonal postcard and stamp designs | each season from 3.5 |
| App text translated | after 3.3 data |
| Instagram/TikTok formats, creator seeding | ongoing from 3.1.2 / 3.3 |
| Android public launch | not planned yet |
