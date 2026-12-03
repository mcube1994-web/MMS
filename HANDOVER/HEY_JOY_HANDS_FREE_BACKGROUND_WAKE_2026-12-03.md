# MMS — Hands-free Hey Juno background wake requirement
**Date:** 2026-12-03
**Applies to:** Hey Juno / voice control / playback service / Android permissions

## User correction — replace the tiny in-app microphone-button interpretation
The user does NOT want a feature that requires opening MMS, tapping a small microphone icon, and then saying “play a song.” That is not hands-free and does not satisfy the product requirement.

The intended use case is:
- The user enables Hey Juno once in MMS settings/onboarding and grants microphone permission.
- The phone can be in a pocket or bag, the screen can be off, and MMS UI can be closed/not visible.
- The user wears headphones/IEM and says the wake phrase plus a command, e.g. **“Hey Juno, play a song.”**
- MMS detects the wake phrase while its explicitly enabled, compliant background listening service is active, recognizes the command, and starts/resumes music through the single authoritative MMS playback service/media session.
- Further hands-free commands include play/pause/stop/next/previous and “play [song title]” where a unique authorized match exists.
- No requirement to open the app or touch an on-screen mic button for each command.

## Required UX
- Hey Juno is an opt-in setting with clear status: Off / Starting / Listening / Temporarily unavailable.
- Explain that background wake detection uses the microphone and show the required persistent Android foreground-service notification/indicator.
- Provide a prominent immediate disable action in MMS and a reliable notification action to stop listening.
- Use on-device wake-word detection and on-device command recognition wherever feasible. Do not continuously upload microphone audio. Do not retain raw microphone recordings.
- A tiny microphone icon may remain as a manual push-to-talk fallback, but it is NOT the primary or complete Hey Juno implementation.
- If headphones have a hardware media button, support standard headset play/pause/next/previous controls through Android media-session callbacks as a complementary control path. Do not claim arbitrary headphone microphones or Bluetooth buttons can trigger a custom wake phrase unless actually supported by the device route.

## Android service and lifecycle
- Implement a dedicated, minimal microphone foreground service for wake-word detection, separate from UI lifecycle but integrated with the single playback service.
- Start listening only after explicit user opt-in and while the app is in a state where Android permits starting the microphone foreground service (normally from a visible user action). Maintain the required persistent notification and microphone privacy indicator.
- The service must continue when the MMS Activity is closed or the user navigates away, as long as the service is legitimately running. “Close app” means closing/hiding the UI or removing the task; it does NOT mean Android force-stop, user force-stop in Settings, reboot before permitted restart, revoked permission, or OS termination. Never claim operation after force-stop or where Android/OEM policy disallows it.
- Respect Android version-specific foreground service types/permissions, background-start restrictions, microphone permission, notification permission, battery optimization and OEM power management. Detect and explain when the OS suspends/blocks listening; provide user-controlled battery settings guidance only where appropriate.
- Handle process/service recreation, audio focus, calls, microphone contention, wired/USB/Bluetooth headset connect/disconnect, screen off/on, Doze and low battery. Do not create duplicate listeners or duplicate playback players.
- Use a bounded low-power audio capture loop and a real on-device wake-word model/engine; a timer, amplitude threshold, simulated callback or ordinary TTS is not wake-word detection.
- Wake detection should be followed by a short command capture window; release the microphone back to low-power wake detection after the command. Avoid keeping full speech recognition continuously active if not needed.
- Route commands into the existing authoritative playback queue/service. “Play a song” should resume a valid current/queued item or select from the user's configured library/discovery policy; if no unique selection exists, use a sensible deterministic default or ask only when interaction is possible. Do not start fake/demo audio.
- Do not launch arbitrary UI or bypass the lock screen. Playback may begin through the compliant foreground media service/media session while the phone is locked; any screen/UI interaction remains subject to Android lock-screen policy.

## Acceptance tests
1. Enable Hey Juno from visible MMS UI, grant permission and confirm the persistent listening indicator/notification.
2. Close/hide the MMS Activity, turn the screen off, place phone in pocket/bag, connect supported headphones/IEM, and say “Hey Juno, play a song.” Confirm a real authorized/local track starts without touching the phone.
3. Repeat with “pause”, “stop”, “next song”, “previous song” and a uniquely resolvable “play [title]”.
4. Confirm command handling uses the same player, queue, notification and media session as touch controls.
5. Confirm no wake-word or command audio is uploaded/stored; inspect network behavior and storage.
6. Disable Hey Juno from the notification and MMS settings; microphone capture stops promptly.
7. Test permission denied/revoked, notification denied, app task removed, Android force-stop, reboot, Doze, battery saver, call interruption, microphone busy, Bluetooth/wired/USB route changes and service process death.
8. Test supported Android versions and OEM devices; document device-specific restrictions. Never mark “always listening” supported solely from source inspection.
9. Manual push-to-talk is only a fallback; it does not satisfy the background hands-free acceptance test.

## Execution and delivery order
- Complete source implementation before the first full integration build.
- Then run the authorized build/test/debug cycle, fix all compilation/runtime/integration faults found, and repeat until the agreed acceptance baseline is met.
- Produce a test Debug APK for installation/device validation. Do NOT produce a Final APK until the user explicitly asks after device testing.
- Keep SPECIFIED, IMPLEMENTED, TESTED and DEVICE VERIFIED separate. No claims without evidence.
