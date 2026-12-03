# MMS — Music, Movie & Story

A premium Android entertainment app combining music, movies and stories.

## Project status
The initial Flutter/Dart and Kotlin source scaffold has now been copied into this repository from the separate `The-Cube-Android` reference repository. MMS package/application naming and the six-period wallpaper selector have begun to be adapted. The original reference repository remains unchanged. This is a source migration step, **not** a claim that MMS is complete, buildable, tested or device-verified.

## Product principles
- Premium cinematic glass UI and animated global wallpaper.
- Four home gateways: Online Song, Offline Song, eBook/Story and Movie.
- Real playback and authorized content sources only.
- Zero fake buttons or fake functionality.
- No API keys, signing keys, tokens or credentials in source control.

## Scope
The active delivery scope excludes eBook catalogue/acquisition, reader, narration, book-dependent Late Night Radio and eBook voice-download features, as recorded in `HANDOVER/USER_SCOPE_OVERRIDE_2026-12-02.md`.

## Current engineering status
- Flutter source and existing tests: migrated from the reference scaffold; not yet audited or validated as an integrated MMS app.
- Initial Android Gradle files, manifest, theme and notification layout have been added; Gradle wrapper files, launcher resources and integration validation remain outstanding.
- Six-period wallpaper selector and notification waveform/control scaffold: source-edited; waveform capture now lives in the MediaSession playback service rather than depending only on the Activity, but remains unbuilt and untested. Assistive Touch now has an opt-in Android overlay service: a narrow edge trigger reveals a white bubble, which opens MMS feature shortcuts (Now Playing, Equalizer, Visualizer, Sound Environment, Music Library, Online Music, Explore and Home). Shortcuts route back into MMS; playback remains owned by the MediaSession service. The user must grant “Display over other apps” permission. The Flutter menu exposes enable/disable controls. This is source-only and not device-verified. Hey Joy offline wake word, licensed GIF library, native internal video player, true 10-band DSP and remaining integrations: incomplete.
- No tests, builds, CI or device verification have been run.

## Canonical specification
- [Start here](HANDOVER/START_HERE.md)
- [Complete implementation handover](HANDOVER/MMS_COMPLETE_IMPLEMENTATION_HANDOVER.md)
- [Latest source audit](HANDOVER/SOURCE_AUDIT_2026-12-03.md)
