# Morcego

A software-defined radio receiver for macOS and Linux, written in Blood.
*Morcego* is Portuguese for "bat": it hears what people can't.

It is a calmer, more modern take on what
[SDR++](https://github.com/AlexandreRouma/SDRPlusPlus) does: one large spectrum
and waterfall, direct manipulation, and settings that stay hidden until needed.

**Status:** plays FM stations live, in mono, with a spectrum and waterfall, in a
window or a terminal. Works from the command line and for agents too. Also records from the dongle, finds signals
in recordings and turns them into WAV files.

## Try it

```sh
blood build
./morcego                                          # the window
./morcego tui                                      # the same, in this terminal
./morcego scan                                     # find stations
./morcego devices
./morcego play 88900000                            # Ctrl-C stops
./morcego tune 100800000                           # from another terminal
./morcego status --json
./morcego stop
./morcego record --freq 88600000 --gain 30 captures/fm.cu8   # 1 second at 2.048 MS/s
./morcego peaks --freq 88600000 captures/fm.cu8
./morcego demod --freq 88600000 --tune 88900000 captures/fm.cu8 captures/fm.wav
```

`./morcego record --help` lists the options for rate, gain and length.
Sharp peaks that move or vanish when you change the rate come from the dongle
itself, not from the air.

## The window

The bat hangs above the station you hear, and orange always means what you are
hearing, now or at that moment in the waterfall. If you picked an accent colour
in System Settings, Morcego uses that instead of orange. A dotted line marks a
station you asked for until the radio confirms it.

| Do | To |
|---|---|
| Click or drag, anywhere | Tune |
| Left, right | Step 0.1 MHz |
| Scroll, or up and down | Zoom |
| Scroll sideways | Move the view |
| Type `88.9` or `889`, then Return | Go there |
| F | Find stations; Escape ends it early |
| Click the band map | Go to the nearest station found there |
| Shift with left or right | Go to the next station found or knotted |
| K | Tie a knot at this station to keep it, or untie it |
| Hold R | Hear again what is under the pointer, up to 8 seconds back |
| Space | Mute, or wake the radio |
| T | Change the theme: the system's, dark or light |

It is light or dark as the system is, until you pick a theme with T, which the
window and the terminal remember. It follows macOS's Reduce Motion setting. It starts on the last station you
heard. The first time, it stays silent, finds stations and waits by the strongest.

The wire at the top is the whole band, 76 to 108 MHz. Each station that answered
the last scan stands on it, as tall as it is strong. A scan takes about 4 seconds,
and the sound pauses meanwhile. It keeps what rises 6 dB above the noise and
holds steady, as FM does and interference doesn't. A better antenna finds more.

Morcego keeps everything the dongle heard in the last 8 seconds, not just the
station you were on. While you hold R, move the pointer to go to another moment
or another station. Away from the waterfall, R repeats the last 4 seconds. The
sound is shared, so everyone hears the replay.

## The terminal

`./morcego tui` has the same bat, waterfall, mouse and keys, and Q quits. It needs
at least 60 by 20 characters, and looks best at 100 by 36 or more, in a terminal
with 24-bit colour. Both can be open at once, and they share the sound.

Its theme follows the terminal's background rather than the system. A terminal
that doesn't say what its background is gets the dark one.

Few terminals report when a key is released. In the others, a replay ends a moment
after R stops repeating.

## Agents

`./morcego mcp` is an MCP server on standard input and output. To add it to
Claude Code:

    claude mcp add morcego -- /path/to/morcego mcp

It has six tools: `status`, `scan`, `play`, `replay`, `mute` and `stop`. An agent
gives orders but never keeps the sound going. If the radio is off, `play` opens
the window, so there is always something you can close. Everyone listening sees
which agent chose the station.

## The helper

Only one program can use the dongle, so a background process owns it, along with
the signal processing and the sound. Everything else is a client on a local
socket that only you can open. The first `play` starts the helper. The sound
stops when the last listener leaves, and the helper ends 5 seconds after its
last client. It keeps its socket and log in
`~/Library/Application Support/Morcego`; `MORCEGO_DIR` moves them.

`tune`, `status` and `stop` never keep the sound going. `record` still opens the
dongle itself, so it can't run while something is playing.

## Code

- `iq.blood`, `spectrum.blood`, `fm.blood`: signal processing, with no device or file access.
- `radio.blood`: the `Radio` service, and recording through it.
- `rtlsdr.blood`, `native/stream.c`: `Radio` on librtlsdr.
- `speaker.blood`, `native/speaker_macos.c`: the `Speaker` service, on Core Audio.
- `play.blood`: live FM, from `Radio` to `Speaker`, retuned while it plays.
- `wire.blood`: the messages between the helper and its clients.
- `desk.blood`: who is connected and what the radio should be doing, with no sockets or devices.
- `helper.blood`, `client.blood`: the two ends of the socket.
- `band.blood`: what was heard lately and which part is in view, for any front end.
- `past.blood`: the last seconds of raw samples, for replays.
- `agent.blood`: the MCP server.
- `find.blood`, `book.blood`: finding stations, and remembering them.
- `app.blood`: what a front end shows and what each action does, for the window and the terminal.
- `seat.blood`: a front end's connection to the helper, and what it remembers.
- `paint.blood`, `screen.blood`: the window's pictures, contents and input, testable without a window.
- `term.blood`: the terminal interface.
- `window.blood`: the window itself.
- `comfort.blood`, `native/comfort_macos.c`: light or dark, the accent colour and Reduce Motion.
- `main.blood`: the command line.

## Roadmap

1. Open the dongle, record a short IQ sample, test the signal processing against it.
2. Play an FM station from the command line.
3. A helper that owns the dongle, so every front end can share it.
4. The window: spectrum and waterfall, click to tune, scroll to zoom, type a
   frequency to jump. Finding stations, and playing back the waterfall.
5. An MCP server for agents, and the terminal interface.
6. Later: AM and airband, bookmarks, ADS-B.

macOS comes first, then Linux.

## Needs

- Blood 0.0.23
- `brew install librtlsdr`
- An RTL-SDR dongle (developed with an RTL2832U + R820T2)
