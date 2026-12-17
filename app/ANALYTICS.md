# Tumble analytics contract

Tumble sends anonymous product analytics to PostHog project `771740`
("Tumble iOS", US cloud) from 3.1.2 on. Builds 3.0.0–3.1.1 shipped without a
project token and sent nothing; the retired project `585380` only holds 2.0.2
data. Schema version 3 describes the canvas-first 3.1 product. The app does not
call `identify`.

## Consent model (3.1.2+)

| Situation | Product events + crashes | Masked session replay |
|---|---|---|
| Storefront outside EU/EEA/UK/CH, no choice made | On by default (notice in Settings) | Off |
| Storefront in EU/EEA/UK/CH, or region unknown | Off until "Allow" | On only with that "Allow" |
| User chose after the first postcard (3.2+) or in Settings | Their choice | Separate Settings switch |
| Allowed via the pre-3.1.2 prompt | On | On (that prompt named replay) |

- The region comes from `Storefront.current` at launch, falling back to the
  device region; unknown fails closed. See `TumbleAnalytics.consentRequiredRegions`.
- An explicit "Not now" or Settings switch-off is never overridden.
- Every event carries `consent_basis` (`default` or `explicit`).
- Turning replay on in Settings applies from the next launch; turning it off
  stops recording immediately.
- PostHog project setting "Discard client IP data" must stay on.

Every event includes `schema_version`, `build_channel`, and `entitlement`.
Production insights must filter to `build_channel = app_store`.

## Primary funnel

From 3.2 the camera is the first screen:

`camera_viewed → source_selected → finish_opened → export_completed`

Before 3.2 (Home first): `home_viewed → source_selected → studio_opened → finish_opened → export_completed`

| Event | Properties |
| --- | --- |
| `camera_viewed` | `permission`: `authorized`, `denied`, `restricted` or `not_determined` (3.2+) |
| `film_shelf_opened` | `loaded_film_stock_id` (3.2+) |
| `adjust_opened` | common properties; Finish's Adjust button (3.2+) |
| `film_layer_added` | `base_film_stock_id`, `top_film_stock_id`, `premium`; a second film laid on top in Adjust (3.2+) |
| `home_viewed` | common properties (before 3.2) |
| `home_entry_selected` | `entry_point`; optional `film_stock_id`, `intended_format` |
| `source_selected` | `source`: `library` or `camera` |
| `source_preparation_finished` | `source`, `outcome`; safe optional `reason` |
| `studio_opened` | `source`, `initial_film_stock_id` |
| `film_previewed` | `film_stock_id`, `pack_id`, `premium` |
| `original_comparison_used` | common properties |
| `finish_opened` | `film_stock_id`, `premium` |
| `finish_format_selected` | `format`: `photo` or `postcard` |
| `postcard_configured` | `frame_style`, `has_note` (boolean only) |
| `premium_export_gated` | `film_stock_id`, `action` |
| `export_started` | `format`, `action`, `premium` |
| `export_completed` | `format`, `action`, `frame_style` |
| `export_failed` | safe `reason`, `format`, `action` |
| `paywall_viewed` | `type`, `source` |
| `purchase_started` / `purchase_finished` | product, source, safe outcome |
| `restore_finished` | source, safe outcome, entitlement |
| `permission_responded` | permission, outcome, context |

Legacy 3.0 events remain defined only so upgrades and extension code keep
working. They are not part of the 3.1 funnel.

## Onboarding funnel (3.2+)

`onboarding_started → onboarding_answered → onboarding_step_completed{first_photo} → {reveal} → {saved} → onboarding_completed`

| Event | Properties |
| --- | --- |
| `onboarding_started` | none |
| `onboarding_step_completed` | `step`: `welcome`, `question`, `first_photo`, `reveal`, `saved` |
| `onboarding_answered` | `intent`: `trip`, `friends`, `family`, `moment` or `skipped` |
| `onboarding_completed` | `path`: `camera` or `library`; `tier`: `free` |

Screens: `onboarding_welcome`, `onboarding_question`, `onboarding_capture`,
`onboarding_develop`, `onboarding_payoff`.

The consent question comes after the first save, so in EU/EEA/UK/CH
storefronts nothing before it is recorded: there the funnel is only
`onboarding_completed` from those who allow. Compare 3.2 targets (≥70% reach
`reveal`, ≥50% reach `saved`) on non-consent storefronts.

## Privacy constraints

- Never send pixels, image data, filenames, photo IDs, note content, captions,
  crop coordinates, URLs, contacts, location, or advertising identifiers.
- `has_note` is a boolean. The handwritten note itself never crosses the
  analytics boundary.
- Session replay masks all text, images, and sandboxed system views. Logs and
  network telemetry are disabled, and replay pauses while the camera is open.
- `TumbleAnalytics` is the sole SDK boundary. UI and domain files must not
  import PostHog directly.

## Measurement views

| View | Definition |
| --- | --- |
| Home discovery | `home_entry_selected → studio_opened`, broken down by `entry_point` |
| Editing funnel | Primary funnel, seven-day conversion window, broken down by source |
| Studio completion | `studio_opened → export_completed`, broken down by format |
| Film discovery | `film_previewed`, broken down by pack and premium |
| Complete conversion | `premium_export_gated → paywall_viewed → purchase_finished(completed)` |
| Export reliability | `export_failed / (export_completed + export_failed)`, by reason and action |
| Postcard adoption | `finish_format_selected`, photo versus postcard |

Initial launch targets are approximately 3% App Store conversion and at least
40% Studio-to-export completion among consenting users. Recalibrate after the
first 30 days because current volume is low.

`AppPrivacy.json` remains the canonical App Store Connect privacy declaration.

The Collection screen (named the Drawer before 3.2) still reports `$screen` = `drawer`, so charts carry across the rename. `collection` belongs to the retired day-collection view.
