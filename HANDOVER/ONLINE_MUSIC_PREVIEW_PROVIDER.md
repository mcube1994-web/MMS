# Online Music preview provider note

- Initial catalog adapter: Apple iTunes Search API, queried for Nepal storefront metadata.
- The adapter only marks a track playable when the API returns an HTTPS preview URL.
- Playback is a preview clip, not a full-length streaming subscription/catalogue.
- Search/discovery metadata and preview URL are kept separate. Metadata-only rows cannot be played.
- No API key or paid account is required for this public search endpoint.
- Artwork and preview URLs remain provider-hosted; cache/download behavior is not implemented.
- Provider terms and attribution requirements must be reviewed before public distribution. This is a personal-use prototype and does not remove third-party rights or notices.
- Discovery is generated from real API search queries, not fabricated catalogue entries.
- Current implementation does not yet implement 4-second crossfade, ten-band DSP, Hey Joy, background media session, lyrics or offline caching.
