This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

## Morcego

Read `README.md` for the goal and roadmap. Load the `blood` skill before writing Blood.

- `captures/` is git-ignored. Raw IQ files are interleaved unsigned 8-bit I/Q, centred on about 127.5.
- Tests must pass without a dongle attached. Use synthetic signals or small fixtures; keep hardware checks separate.
- Only one process can open the dongle at a time.
- SDR++ is GPL-3.0 and `librtlsdr` is GPL-2.0-or-later. Don't copy SDR++ code. Morcego is GPL-3.0-or-later, so anything added must be compatible with that.

### Mac interface

- Keep local interface tests headless. Use the fake shell and a private terminal. Run checks that open windows, including `--screenshot` and `tools/check-icons.sh --dialogs`, on an isolated Mac such as GitHub’s Check runner. Leave the user’s keyboard, pointer and focus alone.
- Follow macOS conventions for dialogs, sheets, inspectors, Settings, menus and panels. Prefer standard AppKit controls and window behaviour. Keep Anomaly's custom drawing for the radio and map.
- Match each control's behaviour to its appearance. A pop-up opens a menu; a segmented control selects the clicked value. Keep inspectors usable alongside the content they inspect.
- Use action names on buttons. Put shortcuts in the menu’s key equivalents and Keyboard Shortcuts, never in button titles, beside actions or in dialog footers. Keep the terminal’s keyboard hints.
- Check focus, keyboard shortcuts, VoiceOver labels and safe dismissal. Verify at 640 × 480 and at normal window size, in light and dark appearances. A sheet must cover and block the controls beneath it.
