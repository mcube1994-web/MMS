# MMS — START HERE FOR EVERY NEW CHAT

**Repository:** https://github.com/mmms1994-web/The-MMS-Android  
**ONLY canonical product specification:** [HANDOVER/THE_CUBE_COMPLETE_IMPLEMENTATION_HANDOVER.md](https://github.com/mmms1994-web/The-MMS-Android/blob/main/HANDOVER/THE_CUBE_COMPLETE_IMPLEMENTATION_HANDOVER.md)

## Mandatory: do not make the user repeat requirements
Before asking the user any question or making any MMS change, read the complete canonical specification above from beginning to end, including every section and acceptance test. It is the single source of truth for the entire MMS application.

Do not create another master handover, partial competing specification or summary that replaces it. This START_HERE file is only an entry pointer.

The canonical specification includes the complete product requirements and implementation/QA criteria. Latest 2026-12-02 updates: the four central Opening Screen gateways (Online Song, Offline Song, eBook, Movie); four first-run permission groups (Notifications, Music & Media/Storage, Microphone, Location); one continuous global animated GIF from Opening Screen through all screens, weather/location/six-time-period matching, two-hour information refresh without forced wallpaper rotation, and pause when the device screen is off; automatic in-app book discovery with one-tap in-app download/read/play; vizz.fm as a visualizer-quality reference (not an EQ reference); separate real 10-band EQ with continuously adaptive Dynamic Bass Control; and the user's full Bengali dream-project description in Section 41. Section 42 restores the complete Late Night Radio storytelling experience: expressive narrated books (not flat generic TTS), Home mini-player continuity, brainwave-style ambience, one shared animated book, bookmark/page-turn behavior, screen-off rendering pause with audio continuing, exact sentence/word resume, and user-selected sleep timers (5-minute increments to 60 minutes, 90 minutes, 2 hours/custom, or no timer). Earlier requirements remain in Sections 1–40 unless explicitly corrected by the latest sections.

## Non-negotiable working rules
1. Preserve the user's exact requirements; do not reinterpret, simplify, omit or invent.
2. Audit the whole repository against the entire master spec, not only the newest request.
3. Distinguish documented requirements from actual implementation. A screen or plan is not proof that a feature works.
4. Track each requirement with evidence: files, commits/PRs, test output and device verification.
5. Never claim completion without the relevant tests and real-device checks.
6. Never commit API keys, signing keys, tokens or private user data.
7. Never ask the user to repeat a requirement already in the canonical file.
8. Update the canonical file after every meaningful correction or implementation batch. Keep this pointer in sync when the canonical location changes.

## Current key GitHub records
- [Issue #12 — Hybrid MMS AI: offline commands, BOTH Gemini and OpenAI, wake word and natural voice](https://github.com/mmms1994-web/The-MMS-Android/issues/12)
- [Issue #16 — Flutter `_dependents.isEmpty` assertion crash](https://github.com/mmms1994-web/The-MMS-Android/issues/16)

**First response in a new chat:** confirm the full canonical file was read, then give a concise evidence-based whole-app status. Do not ask the user to explain MMS again.


## Permanent rules added (2026-12-02)
- **ZERO FAKE FEATURE POLICY (master Section 43.1):** not one fake feature or fake button anywhere in MMS. Every visible control must perform its real advertised action; incomplete features must not masquerade as working controls; success requires verification; whole-app/device testing is mandatory.
- **AUTOMATIC HANDOVER MAINTENANCE (master Section 43.2):** whenever the user adds, changes or corrects any MMS requirement, the assistant/developer must automatically place it in the appropriate existing section/subsection (or create the next numbered section if genuinely new), update relevant acceptance criteria and this START_HERE summary, preserve prior requirements, and commit/verify the canonical handover when repository access permits. The user must never need to ask separately for a handover update or remember where something belongs.
- **NEW-CHAT CONTINUITY (master Section 43.3):** every new chat reads this file and the entire latest canonical master before asking the user to repeat anything or making changes. The canonical handover is the single source of truth.

- **FULL-DETAIL REQUIREMENT PRESERVATION (master Section 43.2):** Record every new user request in the same full level of detail and intent in which the user expressed it. Never save only a heading, feature name, one-line note or generic summary. Preserve examples, behaviors, conditions, exceptions and preferences; verify against the original request before committing.

- **Audio hardware/output routing (master Section 5):** test whether the phone's built-in speakers are genuinely mono or stereo; use real left/right stereo when two-speaker stereo is supported, otherwise safe mono downmix; default to phone speakers when no external device is connected; follow wired/USB/Bluetooth headphone routes when connected; treat IEM as the user's preferred high-quality listening route without falsely claiming Android can always auto-identify IEM hardware. Includes real-device channel and route-change tests.
