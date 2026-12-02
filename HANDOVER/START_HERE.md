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


## Latest visual-reference update (2026-12-02)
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


## Visualizer implementation update (2026-12-02)
- First source slice added six procedural audio-reactive worlds and Android playback-session FFT capture on `feature/todays-debug-apk`.
- This is not the complete 30-scene requirement and is not yet tested or device verified. See Section 24 of the canonical master for exact status and remaining work.
- The no-code-execution restriction remains active; no tests/builds/CI should be run without explicit authorization.

## Latest Hey Joy, eBook and lost-device requirements (2026-12-02)
- Assistant name is **Hey Joy**. User requires supported lock-screen commands (play, pause, next, previous, stop) with real media-session dispatch, plus “Hey Joy, download Mahabharata for me.”
- Initial source slice now fixes command parsing after the wake phrase and handles microphone permission states for tap-to-talk. Parser tests are authored but unrun. Always-on wake listening, lock-screen service/media controls, voice settings and lawful complete-book download remain unimplemented; see Section 48 for evidence/status.
- Background wake listening must use Android's disclosed microphone permission, visible foreground-service notification and privacy indicators; respect Android/device restrictions and never promise hidden/uninterrupted listening when prohibited. Include voice settings and honest fallback states.
- Mahabharata must be found through lawful sources, checked as a genuinely complete edition (not an abridgment/sample/partial volume), downloaded with visible resumable progress and integrity checks, and saved to eBooks for offline use only where rights permit. Never claim completion before verification.
- Anti-theft must be transparent and owner-controlled: trusted-device enrollment, owner verification, access alerts, Lost Mode, app lock, remote sign-out and optional secure wipe. Location reporting must be disclosed and permissioned. No covert listening, secret recording, hidden microphone, indicator bypass or spyware.
- Full requirements and acceptance criteria are in Section 48 of the canonical master. Status is SPECIFIED; implementation/device verification is not established.
- Wallpaper collection must remain photorealistic/cinematic live-action only. Add multiple distinct offline-ready scenes per time/weather theme, rotate daily without repeating the previous day's selected scene, and retain supplied GIFs as fallbacks. Candidate footage links discussed in chat have NOT been downloaded or integrated; do not claim otherwise.
- The user's release preference is one Debug APK followed by one Final APK, avoiding experimental/repeated builds. The no-execution restriction remains active until explicit authorization to run code/tests/build/CI.
