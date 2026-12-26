This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

## Morcego

Read `README.md` for the goal and roadmap. Load the `blood` skill before writing Blood.

- `captures/` is git-ignored. Raw IQ files are interleaved unsigned 8-bit I/Q, centred on about 127.5.
- Tests must pass without a dongle attached. Use synthetic signals or small fixtures; keep hardware checks separate.
- Only one process can open the dongle at a time.
- SDR++ is GPL-3.0 and `librtlsdr` is GPL-2.0-or-later. Don't copy SDR++ code. Linking `librtlsdr` affects the licence of released builds; no licence has been chosen yet.
