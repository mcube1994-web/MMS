# MMS scope override — 2026-12-02

## User's latest scope decision
The user explicitly requested: **“E books bade complete everything”** — complete every MMS requirement except eBooks.

### Excluded from this completion target
- Built-in eBook catalogue and acquisition/downloads.
- eBook reader, book narration and per-book bookmarks/page animation.
- Late Night Radio features that depend on eBook/story catalogue content.
- The “Hey Joy, download Mahabharata” workflow.

Do not spend implementation time on the excluded eBook work unless the user later re-enables it. Keep the existing eBook gateway visible only if the user wants it, but it must be clearly labelled unavailable/not in this delivery scope. Do not imply eBooks are complete.

### Included completion target
Everything else in the canonical MMS handover remains in scope, including:
- Home/Explore navigation and all non-eBook destinations.
- Global real animated GIF wallpaper with weather/location/time matching and lifecycle safety.
- Online and offline music, authorized full-length playback where available, crossfade, library functions and playback continuity.
- Offline movies and lawful online All Site Hub browsing/playback with genuine capability-aware modes.
- 30 genuinely distinct visualizer worlds with real audio reactivity.
- Real audio processing/EQ and route-aware sound behavior.
- Hey Joy voice controls and lock-screen/media integration, excluding its eBook download command.
- Assistive Touch: an invisible edge touch zone; tapping it reveals a small white floating assistive bubble; tapping the bubble opens a selectable app-shortcut panel. The overlay must be opt-in, require Android “display over other apps” permission, be user-controlled, dismissible, movable/configurable where supported, and must not intercept ordinary screen touches outside its narrow edge zone. Do not use an AccessibilityService to observe or control unrelated UI; a disclosed overlay is sufficient for the requested shortcut behavior. Launch only apps selected by the device owner.
- Transparent anti-theft/lost-device features, security/privacy, performance and all remaining non-eBook requirements in the canonical handover.
- Final integration, analysis, tests, Android compatibility, one Debug APK then one Final APK, only after explicit authorization to execute builds/tests/CI.

### Execution restriction
The user previously prohibited running code/project scripts/tests/builds/CI. This restriction remains active until the user explicitly authorizes execution. Source edits and commits are allowed. Never claim tests/build/device verification without evidence.

### Status
This file records scope only; it does not prove any included feature is implemented, tested or device verified.


## Latest delivery instruction — 2026-12-02
- Complete the integrated MMS source-code implementation for all agreed non-eBook features.
- eBook remains excluded unless the user explicitly re-enables it.
- An APK is **not required** for this delivery.
- After coding is complete and the user authorizes verification, the total build/test budget is at most **six attempts**. Record every attempt; never exceed six.
- No Flutter analysis, tests, Gradle builds, APK/AAB builds or CI have been authorized yet. Current verification-attempt count: **0 of 6**.
- Source edits and commits may continue. Never claim build/test/device verification without evidence.


## User re-enabled eBooks and Night Radio — 2026-12-02 (latest)
The user explicitly reversed the earlier eBook exclusion and said to build the eBook experience now. The eBook catalogue, in-app download/read flow, multilingual narration and Night Radio are back in scope. The Home eBook gateway must open MindSpaceScreen; do not label it excluded.
Narration requirement: avoid robotic word-by-word TTS. Prefer sentence-aware, expressive storytelling with punctuation-sensitive pauses, Bengali (bn-BD), Hindi (hi-IN), and English (en-US), optional gentle ambience, adjustable narration speed, pause/resume, and sleep timer. Offline quality and language availability depend on the Android speech engine/installed voice; never claim a neural voice or premium human-like quality unless a real licensed model/voice is bundled and verified. Keep any online neural narration optional and clearly disclosed; do not silently upload book text.
Current implementation stage: sentence-aware offline TTS wrapper and reader integration have been added, but full catalogue-to-reader text wiring and real-device voice quality checks remain outstanding. No build, test, CI or APK has been run; the six-attempt limit remains 0/6.


## Night Radio delivery clarification — 2026-12-02 (latest)
- Night Radio should sound like a calm human storyteller: warm, unhurried, slow but clear diction, comfortable sentence flow and a restful radio atmosphere. Do not describe a voice as human-quality until the actual selected voice has been auditioned on a live Notevibes account and device.
- Narration and background ambience must have independent volume controls. Offer gentle rain/ocean/wind/music and optional binaural-style ambient presets; keep the narrator clearly in front.
- Offer short sleep sessions including 5, 10 and 30 minutes, and stop both narration and ambience at the selected timer end while leaving MMS open.
- Relaxation and sleep preparation are appropriate goals. Do not claim that audio increases intelligence, develops the brain, strengthens brain power, removes all fatigue or medically restores physical energy. Present binaural-style tones as optional relaxation textures only; do not claim proven brainwave entrainment or therapeutic effects.
- The currently reviewed Notevibes public TTS API accepts one voice per plain-text job and does not expose character casting or SSML/emotion controls. Do not fake character-specific dialogue voices or claim those API capabilities. Use the live catalogue and preview samples, and clearly disclose any provider limitations.


## Free TTS provider decision — 2026-12-02 (latest)
- Prefer Fish Audio `s2.1-pro-free` as the primary Night Radio neural TTS model because the official API docs currently list it at $0 and the quickstart documents use on a new account without API credit.
- Pin every request to the exact `s2.1-pro-free` model header. Never silently fall back to a paid model. Surface provider errors including 402.
- The official free-tier announcement says free access runs through 2026-11-30, while the current quickstart/pricing docs still list the model as free. This conflict means real availability must be confirmed with the user's own API key; do not guarantee permanent free access.
- The user must provide their own Fish Audio API key inside Night Radio. Store it encrypted on device; never hardcode it or upload it to the repository.
- Fish Audio says free-tier requests may be retained for model improvement; ask for explicit consent before sending book text and disclose that retention policy.
- The S2.1 Pro API supports multi-speaker reference ID arrays and speaker markers. MMS currently uses one voice per book; character parsing and multi-speaker routing remain future implementation work.
