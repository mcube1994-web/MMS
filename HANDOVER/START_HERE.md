# MMS — START HERE FOR EVERY NEW CHAT

**Current repository:** https://github.com/mcube1994-web/MMS  
**ONLY canonical product specification:** [HANDOVER/MMS_COMPLETE_IMPLEMENTATION_HANDOVER.md](https://github.com/mcube1994-web/MMS/blob/main/HANDOVER/MMS_COMPLETE_IMPLEMENTATION_HANDOVER.md)

## Mandatory first step
Before asking the user anything about MMS or editing source, read the entire canonical handover above from beginning to end. It is the single source of truth. Do not rely on memory, a short summary, a previous chat, a generated APK or an old Cube repository in place of the complete handover.

## Latest user scope override — 2026-12-02
The user said: **“E books bade complete everything”**. Complete every MMS feature except eBooks. eBook catalogue/acquisition, reader, narration/bookmarks/page animation, Late Night Radio book content, and Hey Joy's Mahabharata download workflow are excluded from this completion target. Do not claim them complete. All other non-eBook requirements remain in scope.

Detailed scope and acceptance boundaries: [HANDOVER/USER_SCOPE_OVERRIDE_2026-12-02.md](USER_SCOPE_OVERRIDE_2026-12-02.md).

## Current important directions
1. **MMS is the product identity.** The earlier Cube app/repository is a reference only; keep it unchanged.
2. Preserve the approved Home direction and latest Explore reference. The Explore screen now has seven vertical items: Online Music, Offline Music, E-books (out of scope), Visualization, Equalizer, Offline Movies, Online Movies. Do not misrepresent unavailable destinations as functional.
3. **Global animated GIF wallpaper** starts on the Opening/Home screen and remains continuous across screens; selects from weather/location/six time periods, refreshes about every two hours without unconditional rotation, preloads/crossfades, and pauses rendering when the display is off.
4. **All controls must be real.** No fake playback, downloads, DSP, reactive visuals, catalogues or success messages.
5. **MMS itself is free.** No subscription, premium upgrade, paywall or artificial feature locks. Respect third-party provider rights/terms and required attribution.
6. **Visual quality is first-class.** Premium glass UI, rainy beach/ocean reference direction, actual animated wallpaper and 30 genuinely distinct visualizer worlds. Do not reduce quality solely to shrink APK size.
7. Implement Assistive Touch as a user-opt-in invisible narrow edge touch zone; tapping it reveals a white bubble, then a shortcut panel for owner-selected installed apps. Use disclosed Android overlay permission and avoid broad AccessibilityService surveillance or intercepting normal touches.
8. Preserve all non-eBook requirements in the canonical handover. EBooks are explicitly excluded until the user re-enables them.

## Execution restriction
The user previously said “code run korba na.” Do not run app code, project scripts, tests, Gradle/Flutter builds, APK/AAB builds, GitHub Actions or CI until the user explicitly authorizes execution. Source edits and commits are allowed. Never imply an unrun build/test passed.

## Status and evidence rules
- Keep SPECIFIED, IMPLEMENTED, TESTED and DEVICE VERIFIED separate.
- A handover entry or source screen is not proof that a feature works.
- Do not claim APK build, passing tests or device verification without fresh evidence.
- Update the relevant handover whenever the user changes requirements.
- Preserve earlier requirements unless explicitly replaced by the latest dated user correction.

## Historical repository references
Some older master sections contain historical issue links and old repository names. Verify current MMS branch/repository state before treating them as current.

## Permanent continuation rule
Read the complete canonical handover and current scope override. Continue from the actual MMS repository state. Do not ask the user to repeat requirements already recorded.
