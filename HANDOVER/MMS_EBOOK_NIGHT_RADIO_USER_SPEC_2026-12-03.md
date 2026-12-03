# MMS eBook + Night Radio — User's Exact Product Requirements
**Date:** 2026-12-03  
**Status:** Required product scope; carry forward across chats and implementation handovers.  
**Repository branch:** `migration/mms-native-app-port`

> This document records the user's requested behaviour. Do not silently simplify, omit, or reinterpret these requirements in later chats.

## User's requested experience

There will be one dedicated place inside the MMS application where all available eBooks are displayed. The user opens the library, taps a book, and the book downloads directly inside MMS from sources where it is legally free to obtain. The user must not have to leave MMS, search for a PDF link, open Wikipedia/Wikisource or another website, and manually download the book. The user should see real download progress as a percentage (for example, 35%, 68%, 100%). After the download finishes, the book is available in the user's MMS library.

Each book has a Play button beside it. Tapping Play automatically starts reading/narrating the book aloud. This is not meant to sound like ordinary robotic built-in Android TTS. The voice should tell the story in a very calm, slow, warm, natural **Night Radio storyteller** style — the kind of gentle narration that makes a listener feel relaxed. The narration should continue through the book, with progress/resume support.

While the narrator is speaking, a soft background music/ambient sound must play at the same time. The background should remain gentle and underneath the voice, never drown out the words. It can be relaxing music, ambient sound, rain/ocean/wind textures, or brainwave-style audio. The background sound is part of the listening experience, not a separate replacement for narration.

## Three listening moods — exactly these three

The user wants three selectable modes for the combined narration + background sound experience:

1. **Mind Fresh** — for refreshing/clearing the mind and feeling lighter.
2. **Tired / Recharge** — when the listener feels tired; use a distinct, more uplifting/revitalising background sound profile intended to help the listener feel refreshed and energised. Keep the Night Radio-style narration; do not replace the narrator with music.
3. **Normal** — a balanced everyday profile with calm, normal background sound and the same natural storyteller narration.

The user described the goal as helping a person feel relief from the day's tiredness. Treat this as a subjective relaxation/wellbeing listening experience; do not make medical or guaranteed claims that audio removes physical fatigue or changes brain function.

## Book catalogue — not a sleep-story catalogue

**Do not add a separate “sleep stories” category or make sleep stories a required feature.** The user explicitly said sleep stories are not wanted.

The library should search and offer as many legally free books as possible in:
- Bengali
- English
- Hindi

Include broad genres and subjects, especially:
- Mystery, detective, thriller, adventure, romance, fiction, classics, poetry and other literature.
- Epics and mythology, including the Mahabharata, Ramayana and available Puranas.
- Ancient/Vedic-era literature and other historical or religious texts where a lawful free edition exists.

The user's intention is a broad book collection, not a tiny demo list. Search multiple legitimate free/public-domain/openly licensed catalogues and editions. Availability differs by edition, territory and language; only download or distribute editions that the source permits. Never bypass paywalls, DRM, or copyright restrictions.

## Required interaction flow

1. User opens **MMS → eBook / Digital Library**.
2. User browses or searches Bengali, English and Hindi books, including the genres, epics and Puranic/Vedic works above.
3. User taps a book card.
4. MMS downloads the actual readable book file/content into MMS private storage, showing accurate live percentage progress, total/received bytes where available, and completion/error/retry states. Do not show a fake percentage.
5. When downloaded, the book remains available offline in the MMS library.
6. A Play button beside the downloaded book starts AI-quality Night Radio narration automatically.
7. The narration and selected background sound play together with separately adjustable levels.
8. The user can select Mind Fresh, Tired / Recharge or Normal at any time.
9. Playback must continue when the screen is locked or MMS is backgrounded, using Android media/background playback service and lock-screen controls.
10. Save narration position and resume from the same place. Cache generated narration locally so replay does not needlessly regenerate or re-download audio.

## Audio / technical expectations

- Natural, expressive, slow Night Radio storyteller narration; ordinary built-in robotic TTS is not an acceptable final experience.
- Support Bengali, Hindi and English narration, with suitable voices for each language.
- Narration and ambience must be mixed concurrently. Duck/keep ambience low while speech is active; provide independent volume controls.
- Three sound profiles must be meaningfully distinct: Mind Fresh, Tired / Recharge, Normal.
- Background sound should loop cleanly and continue alongside the narration.
- Screen-off/background playback, notification and lock-screen media controls, sleep timer if useful, playback progress, pause/resume and local audio cache.
- If a cloud AI voice provider/API key or internet connection is required, explain that clearly in the UI. Do not silently fall back to robotic TTS and pretend it is Night Radio quality. Offer a clear setup/availability state.
- Be transparent about provider quotas, costs, privacy and whether the book text is sent to a third party for voice generation.

## Current implementation notes (do not mistake these for completion)

At the time this scope was recorded, the codebase already had:
- An MMS eBook library screen and repository with Project Gutenberg English catalogue search and Bengali/Hindi Wikisource search.
- Download-to-app-storage and offline text reading.
- A reader screen with Fish Audio narration integration, locally cached generated audio, ambience choices, playback bridge, progress persistence and sleep timer foundations.
- Existing ambience choices include rain, ocean, wind, melody, ambient and alpha/theta/delta-style tones.

These are only foundations. The existing library currently does **not** meet the full requested scope:
- Download progress is not yet a true visible percentage for each book.
- The catalogue is not yet a sufficiently broad, unified Bengali/English/Hindi catalogue covering the requested works.
- Some Wikisource results may be individual pages rather than complete books/editions; verify full-book completeness and provide proper editions.
- A one-tap Play control directly beside each downloaded book must be implemented.
- The three explicit listening moods **Mind Fresh / Tired-Recharge / Normal** must be implemented as distinct combined voice-plus-background presets.
- Confirm natural narration quality and language suitability; don't assume API availability or quota.
- Verify simultaneous narration and ambience, screen-locked/background playback, notification controls, interruption handling, and resume on a real Android device.
- Do not claim any of these are complete until implemented and tested.

## Handover instruction for future chats

When continuing MMS work in another chat, read this file first and preserve the full scope. Do not remove eBook, do not replace the requested Night Radio experience with ordinary TTS, do not add a sleep-stories category, and do not reduce the three listening moods to a single generic ambience toggle. Implement and verify the actual user experience rather than only documenting or describing it.
