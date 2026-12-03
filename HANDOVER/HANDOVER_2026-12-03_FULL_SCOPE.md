# MMS Full Project Handover — 2026-12-03

## Purpose and source of truth

This handover consolidates the user's requirements and the implementation gaps reported in the current conversation. It is a work plan and status record, **not a claim that every feature is complete**. Distinguish source code present, CI build success, runtime tests, and physical-device verification.

Target repository: `mcube1994-web/MMS`
Working branch: `migration/mms-native-app-port`
Current known source head before this handover: `b9477f6c87f35f0274ebe4bf14c161a38d3cbcf3`

## User's product requirements

### 1. Global in-app animated background (NOT Android/home-screen wallpaper)
- Never change the user's phone wallpaper or Android live wallpaper.
- One app-owned global UI background must persist across Home and every MMS page/navigation route.
- Scene should change automatically based on local time, weather and location, with smooth transitions and no route-level reset/flicker.
- Keep foreground cards legible and background performance/memory bounded.
- User previously supplied/uses a preferred phone wallpaper and explicitly does not want it replaced.
- Existing source audit found a shared `MmsGlobalWallpaper` / `VideoLiveBackground` procedural implementation, but the scenic GIF manifest and catalog were empty. Do not claim GIF assets are present. Only add actual licensed assets if specifically chosen; user clarified that "wallpaper" here means the app's own UI background, not device wallpaper.

### 2. Hey Joy voice assistant / microphone lifecycle
- Hey Joy listening must be independent of the visible assistant screen.
- User wants microphone to keep listening after the MMS UI is dismissed from Recents, and stop only when the user explicitly presses the microphone Stop control (or Android revokes permission / system stops service).
- Build a dedicated Android microphone foreground service, not a patch to the music MediaSession service.
- Respect Android microphone foreground-service type, RECORD_AUDIO, notification disclosure, foreground-start restrictions, privacy indicators and OS permission lifecycle. Start listening while app is visibly foregrounded after permission.
- Provide explicit Start/Stop controls and Flutter/native state synchronization.
- Existing source review indicated `voice_assistant_screen.dart` owns speech listening and stops it on screen disposal; no dedicated microphone foreground service was identified. Existing Hey Joy video commands do not mean always-on wake word is implemented.
- Do not promise always-on after force-stop, reboot, permission revocation, or OS/OEM termination without implementing and verifying those cases.

### 3. Music playback / Online Music
- Local/offline music should be scanned into a persistent local library; do not force users to search/rescan for every playback. Refresh on demand and when media changes, with permission-aware MediaStore queries.
- Online Music must be a genuine discovery/search/catalog experience, not a placeholder or a list of 30-second previews.
- Support Bangla, Hindi and English discovery, artist/album/playlist browsing, artwork, queue, favorites, recently played, next/previous and accurate track metadata.
- Play full tracks only where the provider offers an authorized full-length stream. Never label a preview as a full track or fake playability. Show clear unavailable/preview/provider limitation states.
- Check provider terms, APIs, attribution and stream rights. Do not scrape or bypass access controls.
- Screen-off playback, MediaSession notification/lock-screen metadata and queue continuation must be tested.
- Current known state: Online Music search/discovery flow and favourites/recent/queue code exists, but user reports poor catalogue coverage and short previews (e.g. search for Enrique Iglesias' "Hero" yielded no full song). Full-song catalogue quality and playback are not verified.
- Crossfade is intentionally temporarily disabled (0ms) to isolate queue reliability. Restore only after successful device tests.

### 4. Offline video
- Scan device videos through MediaStore with Android-version-appropriate permissions (including Android 14 selected media access).
- Persist a local library, show thumbnails/duration, and play actual selected files in MMS's own video player.
- Test permission-denied, selected-only access, empty library, rotation, audio focus, seeking and background/foreground transitions.
- User reports previous Offline Video implementation did not work. Existing local video navigation and some permission/controller fixes are source changes only, not device-verified.

### 5. Online Movies / in-app web content
- User wants the movie source loaded inside MMS's embedded/inbuilt browser surface, with no visible address bar, URL, website name or Chrome launch; user-facing screen should retain MMS Movie UI and "Click to Play".
- Current requested source domain: `https://www.allsitehub.site/`.
- Use a constrained WebView with domain allowlist, safe navigation validation, JavaScript only when needed, safe browsing, mixed-content disabled, file/content access disabled unless essential, no unrestricted JS bridges, controlled popups/downloads/redirects, and clear exit/back handling.
- Website name hiding is a presentation requirement, not a security control. Do not spoof authorship, misrepresent third-party content as MMS-owned, suppress legally required attribution, or bypass DRM/login/paywalls/access controls.
- Play content inside embedded WebView when the site itself supports it. Do not claim native extraction of direct stream URLs unless authorized and technically supported.
- If the site cannot play embedded or requires an unsupported mechanism, show a clear supported playback fallback; no fake "Click to Play".
- User specifically does NOT want the website name displayed in the MMS UI.

### 6. Debug / diagnostics
- Debug must be functional, not an empty page. Include app/build version, device/Android version, permissions, service state, player state, queue count/current index, selected media provider, network state, and recent sanitized errors.
- Add export/share of diagnostic report and useful log capture with secrets, tokens, URLs containing private query data, and personal content redacted.
- Provide reproducible diagnostics for crashes, audio stops, video failures, WebView navigation, microphone lifecycle and visualizer attachment.
- User reports the previous Debug page contained nothing useful.

### 7. Equalizer, visualizers, notification and navigation
- EQ and visualizer must be accessible while listening within MMS; user-owned Quick Bubble is for navigation within MMS only, not app switching and not a notification.
- Do not confuse Quick Bubble with Android notification/lock-screen controls.
- Notification/media session must show currently playing track correctly when screen is off.
- Visualizer should respond to actual audio data, not be decorative color variants.
- Current source includes a catalog of 15 engine concepts (5 reference-inspired + 10 original) and shader branches. This was not shader-compiled or phone-verified; the latest user screenshot showed the Rhythm Party result was visually broken (stick-like characters, broken planet seams, unclear props). Treat it as a known visual defect; do not call it complete.
- User requested a Rhythm Party concept with stick figures dancing on a planet, one holding a cigarette and another a beer mug. Implement only as a fictional stylized visualizer scene, with clear silhouettes and smooth geometry; verify frame output. Do not imply the prior broken shader met this requirement.

### 8. eBook / TTS / Night Radio
- Preserve eBook functionality and finish reader/narration integration; user reports eBook currently does not work as expected.
- Bengali TTS must sound natural, not mechanical. Do not claim quality without listening tests.
- Night Radio and timers must behave consistently with service lifecycle and persist only as intended.
- Keep eBook as a required workstream; do not drop it from the handover.

### 9. App stability and crash prevention
- User reports app repeatedly stops working/crashes and previous debug APK playback stops after about three minutes or after one track.
- Treat crash root cause as unknown until reproduced with logs. Do not mark fixed from source-only changes.
- Test cold start, route navigation, memory pressure, background/foreground, screen-off playback, multiple queued tracks, permission denial/revocation, process recreation, and low-storage/network failures.
- Record exact exception/logcat, device, Android version, reproduction steps, and regression test.

### 10. Security, privacy and brand safety
- Protect MMS brand and users from malicious embedded content.
- WebView should be restricted to the intended domain and necessary subdomains; block unknown external navigation, dangerous downloads, intents and popup abuse.
- Never store provider credentials in client source or logs. No arbitrary JS bridge exposed to third-party pages.
- Do not bypass DRM or security controls.
- Explicitly disclose microphone listening via Android foreground notification and persistent user controls.

## Known implementation facts / caveats from prior source inspection

- Branch: `migration/mms-native-app-port`.
- A prior source commit introduced 15 visualizer catalog entries and shader branches; this was not built, shader-compiled or device tested.
- A prior playback change set Media3 local wake mode and added service diagnostics/task-removal handling. This is not proof of stable playback.
- Crossfade was deliberately forced Off to avoid the optional dual-player preload path interfering with normal queue progression.
- A shared global UI background component was found, but GIF catalog/manifest were empty. User does not want Android wallpaper changes.
- Hey Joy voice listening was screen-owned and stops on disposal; dedicated microphone service was not found in inspected paths.
- Local video permissions/navigation/controller changes exist but user says Offline Video still fails.
- Online Music discovery/search exists but full song availability is poor and unverified.
- The previous debug APK is reported by user to have failed; no new build hash or device test report was available at the time of writing.
- Do not assume every source path previously mentioned in chat exists. Re-check the actual branch before editing.

## Required delivery order

1. Establish baseline: inspect branch, workflow, dependencies and all module entry points; record current head.
2. Fix reproducible crash and playback queue failures first; add diagnostics and regression coverage.
3. Implement separate Hey Joy microphone foreground service and Start/Stop lifecycle.
4. Make local music library persistent and Offline Video playback work end-to-end.
5. Fix Online Music provider strategy and honest full-track handling.
6. Secure and implement in-app movie WebView for the requested domain, with no visible URL/site label and safe playback.
7. Complete global in-app UI background, weather/time scene transitions and visualizer integration; never alter Android wallpaper.
8. Finish EQ, notification, eBook/TTS/Night Radio and navigation integrations.
9. Build Debug APK in GitHub Actions, inspect logs/artifacts, fix failures, rerun until successful.
10. Device acceptance test. Report separately what passed in CI and what still needs the user's phone.

## Acceptance checklist

- [ ] Debug page shows meaningful sanitized diagnostics and export.
- [ ] App survives repeated navigation and normal lifecycle without unexplained crashes.
- [ ] Music continues through at least 3 consecutive full tracks and >5 minutes with screen off.
- [ ] Notification and lock screen show correct track metadata and controls.
- [ ] Offline music scan is persistent; user does not need to search every time.
- [ ] Offline video opens and plays selected local videos in MMS player.
- [ ] Online Music search returns honest full-track / preview / unavailable states, with Bangla/Hindi/English discovery.
- [ ] All Site Hub content opens only in embedded in-app browser; no visible URL/site title; safe navigation; supported content plays.
- [ ] Hey Joy keeps listening after UI dismissal while its foreground service is active; explicit Stop reliably stops mic and notification.
- [ ] Global UI background persists across every route, changes by local time/weather/location, and never modifies phone wallpaper.
- [ ] Visualizers are genuinely distinct, respond to audio and pass shader compilation; Rhythm Party looks correct.
- [ ] EQ works with the active audio session.
- [ ] eBook reader and natural Bengali TTS tested; Night Radio timer tested.
- [ ] Debug APK artifact exists, checksum recorded, and workflow run linked.
- [ ] Device test report is separate from CI build report.

## Build and reporting policy

The existing GitHub Actions workflow `.github/workflows/mms-android.yml` is configured for push to this branch and builds `app-debug.apk`, then uploads artifact `MMS-debug-APK`. Pushing this handover file will trigger that workflow. Check the resulting run status and artifact; do not claim build success until the workflow reports success and the APK artifact is present. CI success is not device verification.

## Status at handover creation

**Handover recorded; source implementation and build verification remain outstanding.** This file is not a completion certificate. Update it with commit SHA, workflow run ID, APK artifact ID, checksum, test results, and unresolved blockers after each verified step.
