# Postie 3.2 App Store assets

3.2 makes the camera the app and the postcard the result, so the store page
leads with the postcard and the print coming out of the camera. The first
three cards are the ones visible in search results.

1. **Your photos, made into postcards.** The front and back of one real exported postcard (eyebrow: "Postcard & Film Camera", matching the title).
2. **Shoot it. Watch it print.** The camera with a developed print in the slot.
3. **Turn it over. Write on the back.** Finish showing the back: note, postmark, stamp.
4. **Load a film, then shoot.** The film shelf.
5. **One film, then another on top.** Adjust with Warm Archive over Everyday; the film controls are magnified on a padded panel whose film row fades at the edges.
6. **Same moment, new feeling.** Original / Golden Hour split (carried over from 3.1).
7. **Every print, kept.** The Collection.
8. **Private by design. Pay once.** The Complete paywall, cropped above the price.

Every claim is on the Verified list in `marketing/CLAIMS.md`. Screens that show
Save use free Core films, so no lock appears.

## Rebuilding

```sh
scripts/capture-app-store-3.2.sh             # 6.9-inch Simulator → screenshots/3.2/raw
marketing/app-store-3.2/render.sh             # → screenshots/3.2/final and final-63, validated
marketing/app-store-3.2/record-preview.sh     # → screenshots/3.2/preview
```

| Slot | Size | Folder |
| --- | --- | --- |
| iPhone 6.9" screenshots | 1320 × 2868 | `screenshots/3.2/final` |
| iPhone 6.1"/6.3" screenshots | 1206 × 2622, resampled | `screenshots/3.2/final-63` |
| iPhone 6.9" App Preview | 886 × 1920, 30 fps, 28 s, AAC | `screenshots/3.2/preview` |

## App Preview

28 seconds of the real app, no edits or overlays, on the rooftop birthday
photo (the beach photo stays in the screenshots, but is kept out of the video
to stay clear of App Review): load Sunbleached from the shelf → shutter → the
print develops → Postcard → turn it over → Sunset stamp → turn back → Adjust,
Warm Archive on top → Done → Save ("Both sides saved to Photos") → back to
the camera. Apple requires an audio track; the sound bed is synthesised (shutter,
motor, flips, taps), because no music cue in `marketing/audio` has recorded
commercial-use rights yet. Replace it with a licensed cue when one is selected.

The 3.1 header, search-result and Duo sets are not rebuilt for 3.2 yet.
