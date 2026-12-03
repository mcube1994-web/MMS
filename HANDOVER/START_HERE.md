# MMS — START HERE FOR EVERY NEW CHAT

**Current repository:** https://github.com/mcube1994-web/MMS  
**ONLY canonical product specification:** [HANDOVER/MMS_COMPLETE_IMPLEMENTATION_HANDOVER.md](https://github.com/mcube1994-web/MMS/blob/main/HANDOVER/MMS_COMPLETE_IMPLEMENTATION_HANDOVER.md)

## Mandatory first step
Before asking the user anything about MMS or editing source, read the entire canonical handover above from beginning to end. It is the single source of truth. Do not rely on memory, a short summary, a previous chat, a generated APK or an old Cube repository in place of the complete handover.

The user must not have to explain MMS again. The master file preserves the user's requirements in detail across Home design, the four gateways, global GIF wallpaper, weather/location/six time periods, online/offline music, music languages and country selection, eBooks and Vedic Audio, Late Night Radio, Movies, Anime/Manga, the supplied third-party All Site Hub destination, player, lyrics, notification, visualizers, real 10-band EQ, sound modes, AI/voice control, pricing, privacy, device/performance constraints and acceptance tests.

## Current important directions
1. **MMS is the new app identity.** The earlier Cube app/repository is a reference only; keep it unchanged. Do not ship Cube branding or blindly copy old faults.
2. **Home has exactly four central gateways:** Online Song, Offline Song, eBook and Movie. Other destinations are discoverable through the side-slide menu and relevant player/library entry points.
3. **Global animated GIF wallpaper** starts on the Opening Screen and remains continuous across screens; it selects from weather, location and six time periods, checks conditions approximately every two hours without unconditional rotation, and pauses rendering when the display is off.
4. **All controls must be real.** Zero fake buttons, fake playback, fake downloads, fake DSP, fake reactive visuals, fake catalogues or false success messages. Hide unimplemented controls or show an honest non-interactive status.
5. **MMS itself is free.** No subscription, premium upgrade, paywall, mandatory payment or artificial feature locks. Third-party provider charges/rights must be disclosed accurately.
6. **Visual quality is a first-class requirement.** Premium photorealistic glass UI, the user's beach/rain/sea/seagull reference direction, real animated wallpaper and 30 genuinely distinct visualizer worlds. Do not degrade quality solely to shrink the APK.
7. **Full product scope and acceptance criteria are in Sections 1–44 of the master.** Do not use this START_HERE file as a replacement or create another competing master.
8. **Execution restriction (2026-12-02): the user said “code run korba na.”** Do not run app code, project scripts, tests, Gradle/Flutter builds, APK/AAB builds, GitHub Actions or CI until the user explicitly authorizes execution. Documentation reading/editing is allowed. Never imply that an unrun build/test passed.

## Status and evidence rules
- Keep SPECIFIED, IMPLEMENTED, TESTED and DEVICE VERIFIED separate.
- A handover entry or source-code screen is not proof a feature works.
- Do not claim a source migration, APK build, passing tests or device verification without fresh repository/build/device evidence.
- For any new user correction, update the relevant master section in full detail and update this pointer summary. The user should not need to separately ask for a handover update.
- Preserve earlier requirements unless the user explicitly replaces them; where two instructions conflict, follow the latest dated user correction and record the resolution.

## Historical repository references
Some older sections contain issue links and source findings from the earlier repository named mmms1994-web/The-MMS-Android. Those are historical references only; they are not verified current issues in mcube1994-web/MMS. Do not treat them as current MMS status without checking the actual repository.

## Permanent new-chat rule
Read the complete master first. Continue from the actual MMS repository state. Do not ask the user to repeat any requirement already contained in the handover.


## Latest eBook catalogue update (2026-12-03)\n- The in-app catalogue now supports source-backed pagination for Project Gutenberg and Bengali/Hindi Wikisource, with a deduplicating Load more action. Source commits: `83c8c0a` and `6e4b2d9`. This is source implementation only, not tested or device verified; broader title/edition coverage and natural narration verification remain incomplete.\n\n## Latest visual-reference update (2026-12-02)
- User supplied an Explore-screen screenshot and a short screen recording as visual references: rainy glass, ocean/harbor horizon, frosted-glass controls/cards, purple featured card and bottom navigation.
- User reports the previous app closed/crashed when automatic live-background switching was being debugged. Exact root cause is not yet known; do not guess.
- MMS wallpaper must automatically select real animated GIFs using local time (six periods) and weather, with best-effort location; refresh about every two hours, but do not rotate if conditions still match. Preload before crossfade, keep the old GIF visible on failure, use one lifecycle-aware coordinator, bounded decoding/cache, and safe offline/permission-denied fallback.
- Full requirements and crash-resilience acceptance criteria are in Section 45 of the canonical master. The earlier no-code-execution restriction remains active.


## Latest music and All Site Hub requirements (2026-12-02)
- Music must crossfade smoothly between supported tracks; preload the next item when allowed, ramp gains naturally (about 4 seconds default), make duration adjustable, and fall back gracefully where a provider forbids overlap. Keep queue, player, lyrics, EQ and notification state synchronized. Never crossfade spoken narration/live sources inappropriately.
- Use third-party music sources only where rights/API terms permit. Keep MMS's UI provider-neutral: no third-party names/logos/badges/watermarks in ordinary MMS surfaces where white-label presentation is permitted. Never conceal required attribution or misrepresent third-party content as MMS-owned; reject sources that require branding if the user requires a clean white-label UI. No scraping, DRM/paywall/login bypass, unauthorized downloads or credential exposure.
- Online All Site Hub needs three genuinely distinct playback/visual presentation modes (“3 visual studio” in the user's wording), with a cinema/immersive mode and 3D/spatial presentation only where the source, device and licensed playback pipeline truly support it. Do not claim IMAX certification or use its branding without authorization.
- Provide capable-player controls where supported: HW/SW decoding fallback, seek/speed, aspect ratio/zoom, audio tracks, subtitles, gestures, PiP/background playback and immersive full-screen. These are MX Player-inspired usability references, not a clone; expose only real supported features.
- Keep All Site Hub as a third-party destination, verify its URL and respect site terms, rights, login, ads, region and DRM. No stream extraction, scraping, DRM bypass or fake downloads.
- User-facing recoverable playback messages should be calm and actionable rather than a generic “failed/failure” label; internal diagnostics and truthful technical logs must remain intact. Never hide required safety/rights/security disclosures.
- Full details, acceptance criteria and execution restrictions are in Section 46 of the canonical master. Requirements remain SPECIFIED until source/test/device evidence exists. “Code run korba na” remains active.


## Latest internal video player requirement (2026-12-02)
- All Site Hub must use an MMS-native **internal video player** as the normal viewing experience wherever the site/provider authorizes internal playback. External handoff is only a fallback when internal playback is not permitted.
- Three genuinely distinct modes: Standard/Adaptive, Cinema Immersive, and real 3D/Spatial only when source and device support it. Never fake 3D or claim unsupported IMAX/HDR/Atmos/4K capabilities.
- Push graphics quality to the highest safe level supported by source and handset: hardware-accelerated decoding/compositing, correct color/HDR where supported, stable frame pacing, source-preserving aspect ratio/resolution and optional real enhancement controls. Prioritize quality while protecting thermal, memory and battery safety.
- Advanced controls where supported: seek/speed, fit/fill/zoom/rotate, audio/subtitle tracks and styling/sync, gestures, immersive full-screen, PiP/background where permitted, and hardware/software decoding only when genuinely implemented.
- Coordinate media session, notifications, audio focus, lifecycle and resource cleanup. Pause global animated wallpaper rendering while an opaque video player covers it to avoid GPU competition; resume smoothly on exit.
- This is a premium differentiation goal, not a factual claim that no competitor has these features or permission to copy proprietary UI/code/assets. Respect All Site Hub terms, rights and playback protections; no scraping, stream extraction, DRM/paywall bypass or unauthorized downloads.
- Full specification and acceptance criteria are in Section 47 of the canonical master. Status remains SPECIFIED until implementation/tests/device evidence. The no-code-execution instruction remains active.


## Latest one-tap Books and Night Radio correction (2026-12-02)
- eBook opens to an automatically populated MMS catalogue. MMS discovers/indexes books from legitimate public-domain, open-access and licensed catalogues/APIs/feeds. The user must not upload, import, paste files/URLs or manually search outside MMS.
- For an edition with verified download permission, one tap on **Download** starts an MMS-managed download; after completion it appears in the MMS Library and works offline within its licence. Online-only items must be labelled honestly and must not show fake download controls. No hidden purchase, paywall bypass, piracy, scraping or DRM circumvention.
- Books use expressive, natural storyteller narration / authorized recordings, not generic robotic system TTS as the promised experience. Voice/language availability and offline support must be truthful.
- Narration continues on Home/background/lock screen with a synchronized Now Listening player and media notification. Gentle background ambience/music is independently adjustable and automatically ducked under speech. Show an audio-reactive waveform only when driven by real audio analysis; otherwise label it ambient animation.
- Late Night Radio remains a separate discoverable storytelling category within Mind Space, with warm radio-style narration and ambience. Preserve exact bookmark/resume position and screen-off rendering rules.
- Full details and acceptance criteria are in Section 48 of the canonical master. Status remains SPECIFIED until implementation, test and device evidence. The no-code-execution restriction remains active.


## Latest lock-screen timer and Hey Joy requirement (2026-12-02)
- While listening with the screen locked, provide a user-selected **15–120 minute** listening/sleep timer. At zero, gracefully stop/pause playback, save exact position and update the media session. It must **not** shut down/force-stop MMS, close screens, clear the queue or turn off the phone. This is a listening timer, not an app-shutdown timer.
- Add an opt-in hands-free wake phrase **“Hey Joy”** for the MMS assistant. After wake, Joy must acknowledge with the exact phrase **“Yes bro.”**
- Prefer on-device wake-word detection; no continuous ambient audio upload. Require contextual microphone permission, clear listening indicator/foreground-service notification when needed, immediate disable/pause control and battery-aware operation. Follow Android background microphone restrictions; provide a manual activation fallback where locked/background wake is not allowed. Do not claim universal always-on support without device tests.
- After acknowledgement, accept only allowlisted MMS commands, with confirmation for ambiguous/consequential actions.
- Full details and acceptance criteria are in Section 49 of the canonical master. Status is SPECIFIED, not implemented/tested/device-verified. The no-code-execution restriction remains active.


## Lock-screen playback launch requirement (2026-12-02)
- User must be able to start music or book narration from the locked screen, not only control playback that was already running.
- Provide genuine lock-screen media notification Play/Resume where Android permits. Hey Joy must be able to accept “play music”, “play my last song”, “play my book” and “start Night Radio” while locked after the exact “Yes bro.” acknowledgement. Resolve only a clear selected/queued item; ask if ambiguous.
- Respect Android notification, background microphone, foreground-service and device-lock privacy rules. Do not bypass the lock or fake unsupported launch controls. Provide a compliant fallback when a device/OS blocks background launch.
- Full detail and acceptance test are in Section 49.4 of the canonical master. SPECIFIED only; no implementation/device verification claimed. No-code-execution restriction remains active.


## Latest first-launch permission onboarding requirement (2026-12-02)
- On first app launch, show an MMS Permission Setup screen and introduce four permission groups: Location (weather/time-aware wallpaper), device audio/media access (Offline Song scanning), Microphone (opt-in Hey Joy voice control), and Notifications (media/lock-screen controls and foreground-service visibility).
- Explain each permission and request real Android runtime permissions sequentially; do not imitate system prompts or request unrelated/all-files access. Use Android-version-appropriate media and notification permissions.
- Denial must not trap or crash the user: use wallpaper fallback without location, disable offline scanning without audio access, keep manual controls without microphone, and explain notification/lock-screen limitations without notification permission. Provide Settings recovery and detect later revocation.
- Full details and acceptance criteria are in Section 52 of the canonical master. Status is SPECIFIED only; no source implementation, tests, build or device verification claimed. Existing no-code-execution restriction remains active until the user explicitly authorizes execution.


## Latest notification-shade waveform requirement (2026-12-02)
- Add a simple compact **wave-only** visualizer to the MMS playback notification/notification shade where Android permits. Its motion must react to the actual playing song signal and bass energy; song/audio character should influence its color within the MMS midnight-blue, violet, purple, electric-blue and premium-gold palette.
- No fake/random waveform, full visualizer scene, spectrum bars or heavy animation. Pause/stop must settle/freeze or hide the wave. Keep media controls and metadata synchronized and optimize update cadence/battery.
- Android 13+ system media controls may not permit arbitrary custom animated content on every OEM/lock-screen surface; preserve standard controls and use a compliant companion notification presentation where supported.
- Full detail and acceptance criteria are in Section 53 of the canonical master. Status is SPECIFIED only; no source implementation, tests, build or device verification claimed. No-code-execution restriction remains active.


### Notification playback controls clarification (2026-12-02)
- The notification-shade wave must sit alongside real **Previous, Play/Pause and Next** controls, with Stop where the platform/action layout permits. Previous/Next operate on the actual queue; Play/Pause controls the real media session. These are required functional controls, not decorative buttons.
- Full detail is in Section 53 of the canonical master. SPECIFIED only; not yet implemented or tested.


## Latest personal all-in-one media clarification (2026-12-02)
- The user's goal is to replace the day-to-day need for multiple separate media apps with one MMS app, aiming for 100% of the supported personal entertainment workflow—not merely 90%.
- The user's phone-local music is already playable through existing local-player apps and is not the primary problem to solve. MMS should still retain its own local library/player, but prioritize the missing online music experience.
- The user wants a large online music catalogue comparable in breadth to YouTube Music, presented entirely in MMS's own UI and played through MMS's own player, without needing a YouTube Premium subscription.
- Do not extract, scrape, proxy, rehost, download or play streams from cracked YouTube Music or other cracked APKs; do not bypass DRM, authentication, subscription, ads or provider access controls. Personal use does not authorize those bypasses.
- Investigate legitimate provider APIs/catalogues and independent-artist/public-domain/Creative-Commons sources. Clearly distinguish metadata-only search from a genuinely playable full-length stream, disclose region/rights/attribution restrictions, and never show a Play action for a metadata-only result. Do not promise YouTube-scale catalogue coverage or full-length playback unless verified for the actual provider and territory.
- The user also has separate movie/TV apps and local video players. MMS should provide its own local video player and a lawful All Site Hub/internal player where the source permits; for third-party apps/sites that cannot be integrated, offer transparent app shortcuts or supported deep links rather than pretending their protected streams are imported into MMS.
- The user's requested outcome is one polished MMS interface with stronger supported features, while keeping the original apps installed until the MMS replacements have been tested on the user's device. Never advise uninstalling them before verified parity.
- APK size target remains approximately 350–400 MB for the installed app itself; user-downloaded media/cache is separate. Treat this as a target to measure, not a guarantee.
- Current code review found a federated music repository for Audius and Internet Archive with explicit license checks; JioSaavn mirrors are metadata-only and deliberately have no playback URL. This is not evidence of a YouTube Music-sized playable catalogue. Current repository branch has no GitHub Actions workflow runs returned for this branch at the time of review.
- Status remains SPECIFIED/partially implemented, not completed or device verified. The user said “বানাও” to proceed with implementation; this does not override the documented restriction on running tests/builds/CI. Source edits and commits may proceed, but do not run Flutter/Gradle/build/test/CI until the user explicitly authorizes execution.


## Latest Online Music provider integration (2026-12-02)
- Integrated the provider repository with the existing MMS Online Music screen without changing that screen's UI: Audius and Internet Archive search/discovery are now connected through the public repository search method and the existing MMS playback bridge.
- Playable URLs remain restricted to provider-specific stream/file endpoints with the existing license checks; metadata-only results are not queued.
- The uploaded modified YouTube Music APK is not a reusable backend. Its private endpoints were not scraped or copied. MusicAPI YouTube auth still requires a verified backend exchange before YouTube Music playback can be claimed.
- Source commit: `724202723b80b96c56832bee34738618c3b38a15`. Canonical details are in Section 63 of the master handover.
- No code execution, tests, APK build, device verification or CI run performed; existing no-code-execution restriction remains active.

- Follow-up review corrected provider file-extension validation in commit `b0d1cc9f3d910109b86d1b4e0e01e77e183978be`; still not runtime-tested.


## Latest Quick Bubble and Online Music update (2026-12-02)
- User confirms the Quick Bubble only needs to operate inside MMS. Do not implement a system-wide floating overlay, Android AccessibilityService or draw-over-other-apps permission for this feature.
- Keep the existing Anime browser chips; the user has not asked to remove them.
- Online Music should have a Spotify-inspired library experience with persistent Favorites and Recently Played visible inside the Music screen.
- Source-level Favorites and Recently Played UI/persistence was committed in `lib/screens/online_music_screen.dart` (commit `9f59e1c04fad4c2ad2ee1b6b544d2e4e8bd45e7b`). It is NOT tested or build-verified.
- See Section 64 of the canonical master for exact scope and status. The no-code-execution restriction remains active; do not run builds/tests until the user authorizes execution.

- Additional source edit: `lib/screens/mms_ebook_library_screen.dart` now guards overlapping book searches with a generation token and captures query/language per request (commit `58edda5e0c61528a6b997eca163d06865738bd8e`). Source-only; not formatted/analyzed/tested/built.


## Latest user correction — Online Music and Movie (2026-12-02)
- Both Online Music and Movie are in the active scope.
- Online Music must hide every track shorter than 120 seconds and every track with unknown duration. Provider discovery/search and persisted Favorites/Recently Played must enforce the same floor.
- Movie opens the user's All Site Hub destination `https://www.allsitehub.site/Animate` inside MMS WebView, without an address bar; keep back/reload and honest error/retry states.
- Source commits: `28d2c46` (provider 120-second filter), `6a6d015` (saved collection filter), `5e827b6` (Movie → All Site Hub WebView).
- Do not scrape cracked/private endpoints, bypass DRM, authentication, subscriptions, ads or provider restrictions. No claims of verified playback or downloads without evidence.
- Source-only edits; no formatter, analyzer, tests, build, APK or device verification. The previously recorded explicit no-execution instruction remains until the user explicitly authorizes execution. No separate G2F-server dependency is required.


## Latest wallpaper and scope implementation updates (2026-12-02)
- Wallpaper dayparts are now exactly midnight, morning, noon, afternoon, evening and night. Source commits: `18731417` and `a17010b`.
- The scenic GIF manifest is still empty; only the animated painter fallback exists until licensed GIF assets and manifest records are committed. This remains an open implementation item.
- Online Music and Movie scope update is recorded above: minimum 120-second tracks; Movie gateway opens the supplied All Site Hub URL in-app.
- No G2F-server dependency exists. The previously recorded explicit no-code-execution restriction remains until the user explicitly authorizes execution.
- Latest source commits: `28d2c46`, `6a6d015`, `5e827b6`, `1873141`, `a17010b`. All source-only; no tests/build/device verification.


- Wallpaper weather follow-up: `d2501db` now uses a manually selected city first, otherwise already-granted device location (last-known or bounded low-accuracy fix); it never prompts for location from the background widget. No GIF assets have yet been added to the empty scenic manifest.

- Wallpaper painter palette follow-up: `bdb2bcd` aligns midnight/night with dark sky, stars and moonlight palettes instead of dawn colors.

- Hey Joy consent fix: `bfcc581` defers speech-recognition initialization until the user taps the microphone. No always-on wake-word claim; source-only and not runtime-tested.

- Critical Online Music cleanup: `bebc9c4` removed a duplicated malformed aggregator tail (including an orphaned code fragment and stale 90-second filter), retaining the first complete 120-second implementation. Source-only; analyzer/compile not run.

- Online Music exact cutoff: `c1407ed` preserves fractional provider durations and compares against 120,000 ms, so 119.6-second tracks do not round up into the catalogue.


## Latest Hey Joy automatic-listening correction (2026-12-02)
- This supersedes the earlier microphone-button / tap-to-speak activation wording: after the first-launch explanation and real Android microphone permission grant, Hey Joy should start its local wake-word listener automatically whenever MMS opens and the feature remains enabled.
- No microphone button is required for normal use. The assistant screen should show listening/paused/permission/service status and a clear pause/disable control.
- User wants low-power “Hey Joy” detection to continue with the screen off. This requires a genuine on-device wake-word engine and Android microphone foreground service started from an allowed foreground state, with the required persistent notification and microphone privacy indicator. Android SpeechRecognizer short sessions are not an always-on detector.
- After “Hey Joy”, answer exactly “Yes bro.” and accept allowlisted commands such as “play this song / এই গানটা চালু করো”; play only an authorized result with known duration >=120,000 ms. Unknown-duration and shorter tracks are excluded from all collections and queues.
- Current source still has the microphone button/short SpeechToText sessions and no microphone foreground service or offline wake-word model. Do not claim implementation. A real compatible, licensed on-device wake engine must be selected/integrated; if unavailable, state the limitation and retain an honest manual fallback.
- Android background/lock-screen behavior, battery drain and wake reliability need real-device testing. The no-code-execution restriction remains active; no tests/build/CI until explicit authorization.
- Full requirement and acceptance criteria: Section 72 of the canonical master handover.


## Final Debug APK delivery instruction (2026-12-02)
- User explicitly does not want an interim/partial APK. Complete all agreed MMS implementation and integration first; then perform the final debug/test/build pass; only then deliver the final Debug APK.
- Continue source-only implementation until the completion gate is reached. The new request authorizes the eventual final verification/build phase after implementation, not a premature build or interim APK.
- Before APK delivery, report real analyzer/test/build results, APK size and exact verified artifact link. Never fabricate success or an artifact.
- Full stage-gate and current status: Section 73 of the canonical master handover.

## Mandatory rule for every MMS chat/session — exact handover updates
- User instruction: “Pura app er coading complete kore de. R ... যেকোনো চ্যাট যখনই এই MMS এর কাজ করবে তখনই যেন ওটাতে যে চেঞ্জ হচ্ছে একদম একুরেট ... আপডেট থাকে.”
- Every chat/agent working on MMS MUST read this file and the complete canonical master before editing.
- In every MMS work session, update BOTH this START_HERE file and `HANDOVER/MMS_COMPLETE_IMPLEMENTATION_HANDOVER.md` with the user's exact latest wording/meaning, decisions/corrections, changed feature and paths, implementation details, source commit, truthful status/evidence, remaining work and blockers.
- Preserve Bangla/Banglish/Hindi/English wording and emphasis where practical; never weaken, silently reinterpret or omit a user correction. Record what newer instructions supersede.
- Do not equate source edits with tests, builds or device verification. Never invent commits or APK links. Keep the canonical master as the single source of truth; do not create competing handover files.
- Continue the full agreed app implementation. Final Debug APK only after the completion and final verification gate in Section 73.
- Full protocol: Section 74 of the canonical master handover.


## Conversation journal requirement — read before continuing any MMS work
- The user explicitly says the handover must preserve the conversation “একদম একুরেট ... ডিটেইলসে” because when they open another ChatGPT chat, the previous chat context can be lost and they have to explain everything again.
- Treat the canonical master as BOTH the technical specification and a detailed dated conversation journal. For every MMS chat/session, append the actual user wording (original language/script where visible), assistant explanation/commitment, interpretation, decisions, corrections/superseded instructions, exact changed paths, commit SHA, honest implementation/verification status, blockers and next actions.
- Do not write only a short summary. Preserve the conversational sequence and level of detail. Do not fabricate verbatim historical messages that are no longer visible; clearly label any reconstructed summary.
- Update this START_HERE pointer in the same session to identify the newest master conversation-log section. Keep the full journal in the master; do not create a competing handover.
- Latest detailed conversation journal: Section 75 of `HANDOVER/MMS_COMPLETE_IMPLEMENTATION_HANDOVER.md` (2026-12-02). It records Hey Joy automatic listening, final Debug APK only after completion, two-hour Live Wallpaper, whole-app coding, and the user's request for a detailed handover journal.


## Automatic update timing — latest user correction (2026-12-02)
- User clarified: “What theyer কর এটা আমি বলার পরে না যখনই কথা হবে তখনই ওটা আপডেট হবে অটোমেটিক”.
- Do not wait for a reminder or end-of-session recap. Whenever an MMS-related exchange adds/clarifies/corrects requirements, decisions, implementation or status, proactively append the actual exchange to the canonical master journal and update this START_HERE pointer/summary during that turn.
- Preserve original user wording/script and assistant response/decision; include paths, commit, status/evidence/blockers where relevant. Group only very short consecutive messages that form one instruction; never omit a material correction.
- This applies to every future MMS chat/agent. Read this START_HERE and the complete master first.
- Honest limitation: this is an automatic assistant workflow when processing each MMS-related turn, not a continuously running background sync. No silent GitHub writes occur between turns; if GitHub access/update fails, disclose it and mark the sync pending.
- Detailed entry: Section 76 of the master. No app source code changed in this update.


## Latest coding instruction and progress (2026-12-02)
- User said: “Puro coading ses kore dao” — continue implementing the entire agreed MMS app scope; do not stop at a plan or handover-only work.
- Current source progress: Online Music now rechecks known duration >=120,000 ms at the final queue boundary and on Favorites/History/download/playlist actions. Source commit 77b2d6c23b57c61d688e2cacce114f599f322e15.
- This change is committed but not formatted/analyzed/tested/built/device-verified. No code execution was run.
- Confirmed open work: Hey Joy still lacks a genuine offline wake-word engine + microphone foreground service; the scenic GIF manifest remains empty (although the widget already precaches and crossfades a present asset); other incomplete scope remains in the canonical master.
- Continue source implementation. Final Debug APK only after all coding and final verification. Full exchange and evidence: Section 77 of the master.


## Latest source progress — eBook storage hardening (2026-12-02)
- Continued coding after the user's “Next” instruction. `lib/audio/mms_ebook_repository.dart` now validates Gutenberg final redirect host/scheme, limits downloaded book text to 10 MiB, and verifies saved files remain within MMS's private eBook directory before listing/reading.
- Source commit: `505bf7f59b498d7a1e1b5da2fbe7f7dea192771a` (source only; not formatted/analyzed/tested/built/device-verified).
- eBook acceptance criteria still have open work; Hey Joy offline wake service, licensed wallpaper GIF catalogue and All Site Hub full internal player are still blockers. See master Section 78 and earlier detailed sections.

## Latest continuation — full implementation then final Debug APK (2026-12-02)
- User said: “Ja echha full banao then aph d bug” — continue the complete MMS implementation independently, then final debugging/verification and final Debug APK only; no interim APK.
- User confirmed up to six additional test/build runs can be used at final verification. Inspect the six existing runs first; do not trigger extra runs during source implementation.
- Fixed an eBook catalogue search compile defect in lib/screens/mms_ebook_library_screen.dart: changed the invalid _query.text access (String getter) to _search.text (TextEditingController), preserving genre fallback.
- Source commit: 3d49b345989cb98f758da60c505c7d8db3d20977. Source-only; not formatted/analyzed/tested/built/device-verified.
- Full exchange, exact implementation and final APK stage gate: master Section 79. Full MMS coding and final Debug APK are still pending.

## Latest source progress — Night Radio timer range (2026-12-02)
- Updated lib/screens/mms_ebook_reader_screen.dart to offer only 15–120 minute sleep timers (15, 20, 30, 45, 60, 90, 120) and apply/restore the shared playback timer only when at least 15 minutes remain.
- Source commit: d45d4ce49feff29f5172f7b0935ad5b334e13de3. Source-only; not formatted/analyzed/tested/built/device-verified.
- Full details: master Section 80. Final implementation and Debug APK remain pending.
## Latest source progress — shared sleep-timer validation (2026-12-02)
- Updated lib/audio/mms_playback_bridge.dart so setSleepTimer rejects durations below 15 minutes or above 120 minutes instead of silently clamping to the old 5-minute minimum.
- Source commit: 31607ad401dfc475bbc71a137b66ac96bab1b261. Source-only; not formatted/analyzed/tested/built/device-verified.
- Native timer implementation and end-to-end lock-screen behavior remain to be inspected. Full details: master Section 81.

## Latest continuation — native sleep timer contract (2026-12-02)
- User said: “Next r kotot time lagbe next coding die e ran kor” — asks for the remaining-time estimate and directs us to continue coding, then perform final verification/build.
- Aligned both Android native layers with the existing Dart/reader 15–120 minute contract:
  - `android/app/src/main/kotlin/com/mms/mms/MainActivity.kt`: MethodChannel now rejects values below 15 or above 120 minutes.
  - `android/app/src/main/kotlin/com/mms/mms/MmsPlaybackService.kt`: service scheduler independently enforces the same range; expiry pauses active/standby playback without shutting down MMS or clearing the queue.
- Source commits: `1e78f31bca9d12deaeb1d6dd92d6b8426664747e`, `19e313d9ac9beb4bdebac006d897532b4f77463b`.
- Source-only; no formatter/analyzer/tests/build/CI/device verification. Exact position persistence across process destruction and end-to-end lock-screen behavior remain to verify.
- Full record: master Section 82. Implementation is still incomplete; final run/build remains gated until coding is complete.


## Latest continuation — Night Radio timer startup race (2026-12-03)
- User said: “Next”.
- Fixed a native scheduling race in `android/app/src/main/kotlin/com/mms/mms/MmsPlaybackService.kt`: timer installation no longer fails just because Media3 is still preparing/buffering after the reader queues narration. It now requires a non-empty queue and rejects IDLE/ENDED states.
- Source commit: `71668eef67b1836bf1b72e3fb5a6c8f82f0477ec`.
- Source-only; no code execution, formatting, analysis, tests, build, CI or device verification. Deep-sleep/process-death behavior and exact position persistence remain open.
- Full record: master Section 83. Final implementation and Debug APK remain pending.


## Latest eBook narration resume-position work (2026-12-03)
- Added saved narration part index + millisecond position, keyed to the book and narration variant; same cached narration now requests a Media3 queue start at the saved position.
- Android queue handler and Dart playback bridge accept a non-negative start position.
- Source commits: `a2e56320de7c7eeac05e5141e28c4dfe3ce1e77`, `770144a1598c0037a57165be83339034fac3d10a`, `8d63ac19f48821ede5759884ad9a5006bf5809db`, `5053bef4844fce9c991ab19a4ad0cca4ffca8dc0`.
- Important limitation: periodic progress saving currently depends on the reader event subscription. Background playback after the reader is disposed and process/service restart are not yet covered; native service checkpointing remains next.
- Source-only; no tests, formatter, analyzer, build, CI or device verification performed. “Code run korba na” remains active.


## Latest native eBook background-resume fix (2026-12-03)
- Added a stable narration identity to queue items and native Media3 playback events.
- The Android playback service now checkpoints the queue, current item, exact millisecond offset, play/pause intent and speed every five seconds, and on key playback transitions/service destruction. It restores that queue and position when the service is recreated.
- Reopening the same narration now prefers the native-restored queue over stale reader-screen progress.
- Commits: `91101cd`, `542e0ed`, `6849f7d`, `5979a69`, `82e5d6b`, `41c11fa`, `3f9c445`, `ebb6c58`.
- Source-only, not tested or device-verified. Checkpointing is best-effort (up to roughly five seconds of progress may be lost on abrupt process/power loss). Sleep-timer deep-sleep/process-death behavior is separate and remains unresolved.


## Latest scope correction (2026-12-03)
- User explicitly confirms all **seven** workstreams are in scope, **including eBooks**. Do not omit books from plans or progress summaries.
- Current coding-only priority: video player; global live wallpaper; Hey Joy; online music; eBook catalogue/reader/narration; visualizer/EQ; app-wide integration (permissions, Quick Bubble, notification controls/wave, lock-screen/media session and lifecycle).
- User requests a 20-minute completion target. This is an aspiration, not a promise; do not claim completion without actual source evidence and disclose any remaining dependencies honestly.
- “Code run korba na” remains active: source edits/docs only; no app execution, scripts, formatter, analyzer, tests, builds, APK or CI until explicit authorization.
- Full exact user wording and scope decision are recorded in Section 86 of the canonical master.


## Latest coding progress (2026-12-03)
- User confirms all seven workstreams include eBooks and requests urgent coding-only completion; 20 minutes is a requested target, not a verified guarantee.
- eBook reader timer handoff corrected in commit `3eee23e92ade06a813f2d0db3d6dfb5c499bd5a0`: both native restore and timer install now respect the 15-minute minimum already enforced by the bridge and Android service. Full details in master Section 87.
- This is a single source-level integration fix, not completion of eBook or all seven workstreams. No execution, formatting, analysis, tests, build, APK or CI run performed; “code run korba na” remains active.


## Latest coding progress — eBook timer and narration locale (2026-12-03)
- User said: “Next don't stop until coading complete for exactly 20 minutes”. Continue coding across all seven workstreams, including eBooks; 20 minutes is the requested work window, not a guarantee that the full scope is complete.
- In `lib/screens/mms_ebook_reader_screen.dart`, removed obsolete 5- and 10-minute timer choices so the reader offers 15, 20, 30, 45, 60, 90 and 120 minutes, consistent with the bridge/native contract.
- The narration locale dropdown now offers only locales matching the selected book's source language; it no longer implies automatic translation between Bengali, Hindi and English.
- Source commit: `52f55c8deb98ef1c5a76745d03e34bf5f11eb3a4`. Full detail: master Section 88.
- Source-only; no app code, scripts, formatter, analyzer, tests, build, APK or CI run. No build/device verification claimed. The “code run korba na” restriction remains active.


## Latest source correction — shared sleep timer contract (2026-12-03)
- Re-inspection found `lib/audio/mms_playback_bridge.dart` still allowed 5–120 minutes despite the reader and Android layers having moved to a 15-minute minimum.
- Corrected the shared bridge to reject values below 15 or above 120 minutes; error text now matches the actual contract.
- Source commit: `277e9fdbbfc0f7341a14f8d6979896d4310b5c00`. Full detail: master Section 89.
- Source-only; no code execution, formatter, analyzer, tests, build, APK or CI. Not device verified. The no-execution restriction remains active.


## Latest Hey Joy + eBook integration (2026-12-03)
- Added allowlisted “play my book”, “play book”, “resume my book”, “start night radio” and Bengali book-command phrases in `lib/screens/voice_assistant_screen.dart`.
- These foreground voice commands open `MmsEbookLibraryScreen(resumeCurrentBook: true)` and use its existing saved-book resume path. On-screen command help was updated.
- Source commit: `303ff05f0864391e5141aab3307f49c0f42ecf8a`. Full details: master Section 90.
- This is foreground command routing only; offline always-on wake-word detection, microphone foreground service and locked-screen operation remain unimplemented. No tests/build/device verification.


## Latest eBook catalogue interaction (2026-12-03)
- Catalogue taps now open an in-app book detail sheet (title, author, source/language, description and availability note) instead of silently downloading immediately.
- The user explicitly chooses **Download & read** or **Read book**; the existing repository's guarded download/read flow remains in use.
- Source commit: `b838c8145ffb29779d29f1b0751fcd3605bf30d8`. Full details: master Section 91.
- Source-only; no tests, formatter, analyzer, build, APK, CI or device verification. No new rights claim is made.


## Latest native timer correction (2026-12-03)
- Current-branch re-inspection found Android MainActivity and Media3 service still accepted 5–120 minutes despite earlier notes saying 15–120.
- Corrected `MainActivity.kt` to validate 15–120 minutes (commit `1b79631c1a6c3013f7914894f26a1f38c36e0977`) and `MmsPlaybackService.kt` to enforce the same range independently (commit `61cee4bac10ae521bef23fb717be06a2698c1ed6`).
- Combined with the Dart bridge and reader changes, source-level timer bounds now agree. Deep-sleep/process-death behavior is still unverified.
- Full record: master Section 92. No app execution, tests, build, APK, CI or device verification; no-code-execution restriction remains active.


## Latest video player source implementation (2026-12-03)
- Added permission-gated Android MediaStore video discovery (`READ_MEDIA_VIDEO`, no all-files access), a typed Dart bridge, a first-launch Video library permission step, and a new in-app local video list/player using the existing `video_player` dependency.
- Added “Local Videos” to the Home side menu. The Movie gateway remains the All Site Hub WebView; this new feature handles videos already stored on the device and does not extract protected web streams.
- Commits: `427cc89299b614466c6d9cd6847a9edeb320a1dd`, `e427889c9a2a4601725f205a7841777f49c1c705`, `d5c0bad57b45b3b2490436a7a5ea2c047d09be44`, `4541bf12ee0cfee8d46c0deb9ea1ea19361109e0`, `6559244f27780e0133722e18e34846406043a6f1`, `650370936c07b19faa4e96fcf46338a9de603f3e`, `7dacfc9b9bf10625ccbef0cd73bb150c511d637c`.
- Full implementation details and limitations: master Section 93. Source-only; no formatter/analyzer/tests/build/CI/device verification. Android 14 partial media access and player API/codec behavior remain to verify.


## Latest Hey Joy playback command (2026-12-03)
- Added “play my last song”, “play my last track” and “শেষ গান চালাও” to the existing Media3 resume route in `lib/screens/voice_assistant_screen.dart`; these resume the current queue rather than searching for a new track.
- Source commit: `8d1eb5617cf209b7fcc341ee2d998719c25df780`. Full detail: master Section 94.
- Foreground push-to-talk only; offline always-on wake-word engine and locked-screen operation remain incomplete. No execution/tests/build/device verification.


## Latest Hey Joy Stop/Pause correction (2026-12-03)
- “Stop music” previously called pause and left the queue intact. It now calls the actual Media3 stop action; “pause” remains pause-only. Added Bengali stop aliases and updated the command guide.
- Source commit: `5d47a119d5752146b716f308c977b4509db896e8`. Full detail: master Section 95.
- Source-only; foreground push-to-talk only; no tests/build/device verification. Always-on offline wake-word remains unimplemented.


## Latest eBook reader progress (2026-12-03)
- Added per-book text reading-position persistence in `lib/screens/mms_ebook_reader_screen.dart`: debounced scroll-offset save, first-frame restore (clamped to content extent), and flush on reader disposal.
- Source commit: `fbaf4579f8c764c42f246c460af375220b595b2f`. Full details: master Section 96.
- This restores text scroll position but is not yet a paginated book engine or the requested animated paper bookmark synchronized to the exact narration sentence/word. Source-only; no tests/build/device verification.


## Latest Local Videos navigation integration (2026-12-03)
- Added “Local Videos” to the in-app Quick Bubble and its settings shortcut list; wired the `videos` destination in both app-root and Home navigation.
- Commits: `6c45b3c874f9d6b439ac850a5dcea484df5f5d4d`, `ccc1226dfbe4b712072b199f91f931fb0c49e604`, `0dd4f73488ddca972d248adf4f1ab599860708ca`, `c2b6dbb030fc5f79c336552cca7217761ea52fba`.
- Full detail: master Section 97. Quick Bubble remains MMS-only; no app execution/tests/build/device verification.


## Latest Android 14 video permission hardening (2026-12-03)
- Added `READ_MEDIA_VISUAL_USER_SELECTED` support: Android 14+ requests both full and selected-video permissions and accepts either grant; Android 13 and older retain their version-appropriate permission paths.
- Commits: `1351a6eeea7328ddb951f8aac525fd1522fecf38`, `ccd080f0b93cf3c4a0c34ac56cd0e56f41b10703`. Full details: master Section 98.
- Source-only; Android 14 behavior remains untested and not device verified. No build/tests/CI.


## Latest Android 14 video callback correction (2026-12-03)
- Fixed the direct local-video scan permission callback to accept any granted permission, including Android 14 selected-video access when full `READ_MEDIA_VIDEO` is denied.
- Source commit: `0ff1f6117bad4b02b6b40b4d0beae77c172a0bc1`. Full detail: master Section 99.
- Source-only; Android 14 selected-media behavior remains untested and not device verified.


## Latest Hey Joy video command integration (2026-12-03)
- Added “open local videos”, “my videos” and “লোকাল ভিডিও” commands to open the MMS local video library; updated the assistant command guide.
- Source commit: `f3c20a271a0b7df84f49b9d25f92d947d23bb175`. Full detail: master Section 100.
- Foreground voice command only; offline always-on wake and locked-screen operation remain incomplete. No tests/build/device verification.


## Latest Night Radio timer persistence (2026-12-03)
- Added a wall-clock timer deadline in private SharedPreferences. The MediaSessionService restores the remaining 15–120 minute listening timer after service recreation; expiry/cancel clears it, while onDestroy preserves it for restoration.
- Source commit: `c85e620f0184a142b7ebb259ec7a634ad7bb32cd`. Full detail: master Section 101.
- Source-only; no tests/build/device verification. Force-stop, reboot, OEM process management and deep-Doze behavior remain unverified.


## Latest local video control correction (2026-12-03)
- Added a `VideoPlayerController` listener so the local video play/pause icon tracks asynchronous controller state; the listener is removed on disposal.
- Source commit: `cf93803838f243ed5496fc7a99111625bc2507c6`. Full detail: master Section 102.
- Source-only; no playback tests/build/device verification.


## Latest coding progress — shared playback timer contract (2026-12-03)
- Continued after user said “Next”.
- Updated `lib/audio/mms_playback_bridge.dart`: shared Dart playback bridge now rejects durations below 15 minutes and above 120 minutes, matching the eBook reader UI and native service contract.
- No tests, scripts, formatter, analyzer, builds, APK or CI run; source-only due to the active “code run korba na” instruction.
- Full detail in master Section 89. Continue through remaining workstreams; no full-completion or device-verification claim.


## Latest coding progress (2026-12-03)
- Source-only changes on `migration/mms-native-app-port`: local video playback-speed control (`d5f64c9`); native EQ enabled-state attach and release-on-dispose (`f61be9c`); safe confirmed deletion of downloaded eBooks from MMS private storage (`31c0705` repository, `2f5ec04` library UI).
- Earlier eBook reader timer and source-language narration choices are in Section 88.
- All seven workstreams remain in scope, including eBooks. These targeted changes do not mean all seven are complete.
- No app execution, formatter, analyzer, tests, build, APK or CI run. Existing “code run korba na” restriction remains active. Full details in master Section 89.


## Latest Assistive Touch overlay update (2026-12-03)
- Replaced the in-app-only floating shortcut with an opt-in Android system overlay: invisible 18dp edge hit area → small draggable white MMS bubble → selectable app-shortcut panel.
- Requires Android “Display over other apps” permission. User selects up to 30 launchable apps; selected apps open via their normal launcher activities. Uses no AccessibilityService and does not inspect other apps' UI.
- Uses an ongoing foreground notification and Android 14+ special-use service declaration. Device/OEM compatibility and permission/notification behavior remain unverified.
- Source implementation is recorded in Section 119 of the canonical master. Still NOT BUILT / NOT TESTED / NOT DEVICE VERIFIED. The existing no-code-execution and user-reserved final testing instructions remain in force.


## Latest first debug APK playback continuity report (2026-12-03)
- User reports the first debug APK still stops music after about 3 minutes and/or after one song instead of continuing the queued tracks.
- Open defect; root cause unknown. Do not mark fixed based on the guarded crossfade or wake-mode source edits alone.
- Next debug investigation: reproduce with a queue of at least two verified tracks (each >=2 minutes), repeat with crossfade Off, capture the exact stop time/player state and full Android logcat for Media3/ExoPlayer/MediaSession/source errors and service/process lifecycle.
- Full investigation checklist and related source-change caveats: HANDOVER/MMS_COMPLETE_IMPLEMENTATION_HANDOVER.md, Section 131.
- No fresh APK, tests or CI run by the assistant in this handover update; no APK hash/build run ID or device log is currently recorded.


## Latest pass: visualizer and background playback — 2026-12-03
- Exactly 15 distinct engines (5 reference-inspired + 10 MMS original); unique renderer branches.
- Stickman Planet Party includes cigarette/ember/smoke and beer mug props.
- Added Media3 wake mode; crossfade preload no longer pauses primary queue at item end. Playback diagnostics/task removal handling added.
- TinyFish official Media3 review completed. Luma asset generation blocked by zero team balance/no active plan.
- Not built, tested or phone-verified. See Section 133.


## Crossfade safety status (2026-12-03)
- Dual-player crossfade is temporarily forced Off. Ordinary Media3 playlist progression remains enabled.
- The Now Playing menu displays the temporary limitation instead of permitting a user to re-enable the unstable optional path.
- Restore crossfade only after background multi-track playback passes device tests. Details: handover Section 134.


## Latest Juno voice-assistant direction (2026-12-03)
- Assistant name is **Juno** (replaces Hey Joy); the existing screen wake phrase/recognition text has been renamed in source, commit `c4b1a88706ceb6d9ad205a7cc7c5bb4da9833b99`.
- User wants deterministic hands-free music commands first; conversational/advanced AI is deferred. Target: “Hey Juno, play song” while pocketed/locked, with “Yes bro.” acknowledgement and commands routed through the existing MediaSession queue.
- Current speech recognizer is only tap-activated and route-bound. There is no on-device always-on wake-word model or microphone foreground service yet. Pocket/lock-screen wake is NOT IMPLEMENTED and must not be claimed.
- Next: choose a distributable on-device wake-word engine, implement compliant microphone foreground service/notification/permission/disable controls, and add lock-screen fallback according to Android restrictions. See Section 135 of the master handover.
- No build, test or device verification; no-code-execution restriction remains active.


## Latest Juno always-available voice requirement (2026-12-03)
- Latest user correction supersedes tap-to-talk-only: wants on-device “Hey Juno” wake while MMS Activity is backgrounded and display locked/off; Juno says “Yes bro.”
- “Play the song” should use a clear current/last queue or ask if ambiguous. “Play Akon” / “Play Michael Jackson” should search authorized online catalogues and play verified full-length playable results through MMS Media3; local files are not required if online play is permitted.
- Without internet, only matching local/offline tracks can play; online search/stream cannot work offline.
- Requires opt-in on-device wake-word model + compliant microphone foreground service, visible listening notification, permission and disable controls. Cannot promise wake after Android force-stop, device power-off, revoked permission or OS/OEM restrictions.
- Conversational AI remains deferred. See Section 136. Current source only has tap-to-talk recognition; always-on wake is not implemented, built or device-verified. No-code-execution restriction remains active.


## Online music requirement (2026-12-03)
- User has no Michael Jackson / Akon songs stored locally; Juno must search online and play genuinely playable, authorized full-length tracks through MMS Media3. Local library cannot be the only source.
- Do not count 30-second previews, metadata results or non-working links as success. Internet required; offline mode can only play locally stored/downloaded tracks.
- Implementation/provider and full-track playback remain pending and unverified. See Section 137.
