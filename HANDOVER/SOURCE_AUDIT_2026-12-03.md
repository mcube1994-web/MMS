# MMS source audit — 2026-12-03

## Scope
This audit follows `HANDOVER/USER_SCOPE_OVERRIDE_2026-12-02.md`: complete all MMS work except eBook catalogue/acquisition, reader, narration, book-dependent Late Night Radio, and the eBook download voice command. Do not claim excluded work is complete.

## Repository evidence
- MMS main currently contains only `README.md` and the three `HANDOVER/*.md` documents. It has no Android/Flutter source, Gradle project, manifest, assets, tests, or CI workflow.
- The referenced source repository `mcube1994-web/The-Cube-Android` is a separate Flutter scaffold, not an MMS source migration. Its README explicitly calls itself an initial scaffold and says no APK has been built or tested.
- The source scaffold has `pubspec.yaml`, Dart files under `lib/`, a few Kotlin files, two WebP assets, a shader, and tests. The initial source was migrated into MMS. Initial `android/settings.gradle`, root/app Gradle files, `gradle.properties`, `AndroidManifest.xml`, theme styles and notification layout have since been added. A Gradle wrapper (including wrapper JAR), launcher resources and end-to-end integration validation are still missing.
- The initial Flutter/Dart and Kotlin source scaffold, existing Dart tests, shader and two WebP assets have now been copied into MMS main in separate source-migration commits. The old Cube repository remains unchanged. This is a scaffold migration only; no feature completion or buildability is implied.

## Verified implementation gaps in the inspected source scaffold

### Hey Joy
- No wake-word engine, wake-word model, microphone foreground service, or Hey Joy command pipeline was found in the inspected source tree.
- A push-to-talk / voice feature must not be represented as always-on offline wake-word support.

### Global animated wallpaper
- `lib/background/scenic_gif_manifest.dart` declares `scenicGifManifest` as an empty list.
- `lib/background/scenic_gif_catalog.dart` contains empty default asset maps.
- `VideoLiveBackground` supports a caller-supplied weather loader and a two-hour refresh timer, but the inspected project has no committed licensed scenic GIF collection. The painter/ambience fallback is not the required real GIF library.
- `ScenicDayPeriod` initially lacked midnight; MMS now includes a distinct `midnight` period and the selector test source covers all six periods. The test has not been run.

### Playback and internal movie player
- `CubePlaybackService.kt` creates an ExoPlayer and MediaSession, but is a minimal service and its registration/foreground-service manifest configuration is absent from the inspected tree.
- `movie_browser_screen.dart` is a WebView gateway. It is not an MMS-native Media3 video player and does not implement the three requested capability-aware viewing modes.
- The source tree does not establish a compliant internal playback pipeline for arbitrary All Site Hub sites; any implementation must continue to respect site/provider terms, DRM and rights.

### Equalizer and sound environment
- The Flutter EQ screen exposes ten UI controls, but native `MainActivity.kt` maps those ten values onto the device's reported Android `Equalizer.numberOfBands`. This does not establish a true ten-band software DSP implementation on every device.
- The current environment bridge calls Android `BassBoost`, `Virtualizer`, and `LoudnessEnhancer` effects where the device grants control. It does not prove every sound profile is supported or has the advertised effect on every output route.
- Auto EQ/Dynamic Bass behavior requires objective limits, audio-session lifecycle handling and device verification.

### Visualizer and notification
- PCM/audio feature analysis and Android `Visualizer` hooks exist in the scaffold, but this is not evidence of 30 complete, distinct visualizer worlds or verified scene mapping.
- MMS now has a shared notification waveform snapshot fed from Android Visualizer PCM callbacks, a single-path wave renderer, a throttled refresh callback, and capability-aware Previous/Play-Pause/Next/Stop action slots. The waveform producer is still Activity/EventChannel-dependent; persistent updates after Activity/process teardown and OEM presentation remain unverified. Android 13+ System UI may ignore custom RemoteViews.
- Android 13+ media controls remain system-owned; custom presentation must be capability-aware.

### Online music
- The aggregator discovers JioSaavn metadata through unofficial mirrors, plus Audius and Internet Archive. It deliberately marks JioSaavn metadata as non-playable and restricts playable URLs to specific provider patterns and license checks.
- This is not a YouTube Music-scale catalogue and does not establish full-length playable access for all requested tracks. Do not add scraping, DRM bypass, login bypass, or unauthorized downloads.
- The Online Music screen is search-led in the inspected source; discovery/catalogue completeness needs a separate implementation.

### Other integration
- Favorites/Recently Played, queue/crossfade, 120-second filtering, offline scanning, permissions, Assistive Touch overlay, lock-screen Hey Joy commands, mono/stereo and headphone routing, and process-recreation reliability all require source-level audit and device tests before being marked complete.
- The current Android source is Cube-branded (`com.thecube`, Cube channels and labels); it is not yet renamed or integrated as MMS.

## Required next engineering sequence
1. Finish the MMS Android project skeleton, including Gradle wrapper, launcher resources, dependency alignment, manifest review and remaining resource registration.
2. Resolve source integration issues introduced or exposed by the migration, including native Media3 dependency wiring and notification-provider registration.
3. Implement the missing non-eBook modules in the user-priority order: genuine offline Hey Joy engine/service; licensed animated GIF assets and six-period selector; native internal video player; playback, DSP/EQ and route integration.
4. Finish music discovery/library/queue/crossfade, notification wave and controls, Assistive Touch, permissions, privacy/security and remaining non-eBook requirements.
5. Add focused automated tests and a traceable acceptance matrix.
6. Only after all implementation is complete and the user authorizes execution, use the agreed maximum of 12 verification runs, then device verification and one final Debug APK.

## Execution and reporting constraints
- The prior user instruction `code run korba na` remains active. This audit did not run app code, scripts, tests, builds, Gradle, or CI.
- Do not start GitHub Actions or other CI, even indirectly.
- Keep SPECIFIED, IMPLEMENTED, TESTED and DEVICE VERIFIED separate. A source file or UI screen is not proof of runtime behavior.
- A first code migration and several source edits are committed, including the six-period wallpaper selector and notification wave/control scaffold. No APK, test pass, or device verification is claimed by this document.


## 2026-12-03 follow-up — Assistive Touch source implementation

- Added an opt-in Android overlay service registered in the manifest.
- The narrow edge touch strip reveals a small white bubble; tapping the bubble opens an MMS-only shortcut panel: Now Playing, Equalizer, Visualizer, Sound Environment, Music Library, Online Music, Explore and Home.
- Shortcuts launch or foreground MMS and route to the corresponding Flutter screen through an EventChannel bridge; they do not list or launch other installed Android apps.
- Playback remains owned by the MediaSession service while the activity is brought forward; continuity is not device-verified.
- Added Flutter menu controls to request “Display over other apps” permission and start/stop the overlay.
- User opt-in is persisted; MainActivity attempts to restore the service when the app returns to foreground.
- No AccessibilityService is used and the overlay does not install a full-screen touch interceptor.
- Not built, tested, or device-verified. Android vendor overlay restrictions, service lifecycle and playback continuity remain to be checked.


## 2026-12-03 follow-up — Notification waveform lifecycle

- Moved the notification's Android Visualizer capture into `CubePlaybackService`, attached to the ExoPlayer audio session.
- The playback service now owns waveform capture and feeds the shared notification renderer while the Activity is backgrounded.
- Flutter Activity capture no longer writes or resets the notification waveform contract, avoiding competing producers and Activity-destroy resets.
- The renderer continues to create a waveform bitmap and refresh the Media3 notification with bass/energy-reactive gradient and previous/play-pause/stop/next actions.
- This is source-only. RECORD_AUDIO permission availability, Android vendor behavior, notification refresh cadence, and Android 13+ System UI's treatment of custom RemoteViews/live large-icon changes have not been tested. The platform may choose its own media-card presentation rather than show the custom waveform.
