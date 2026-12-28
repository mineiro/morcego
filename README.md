<img src="docs/logo.png" width="160" alt="Morcego's icon: a USB dongle that is also a bat, hanging upside down">

# Morcego

A software-defined radio receiver for the Mac, written in [Blood](https://github.com/anomalyco/blood).
*Morcego* is Portuguese for "bat": it hears what people can't.

It is a calmer, more modern take on what
[SDR++](https://github.com/AlexandreRouma/SDRPlusPlus) does: one large spectrum
and waterfall, direct manipulation, and settings that stay hidden until needed.

![Listening to an FM station, with the bat above it](docs/radio.png)

**Status:** plays FM stations live, in stereo and with their names, and listens for aircraft, amateurs, boats and walkie-talkies, with a spectrum and waterfall, and shows the aircraft around on a map, in a
window, the Mac's menu bar or a terminal. Works from the command line and for agents too. Also records from the dongle, finds signals
in recordings and turns them into WAV files.

## Install

Morcego needs macOS 15 or later, on Apple silicon or Intel, and an RTL-SDR dongle. It was made
with an RTL2832U and R820T2, and others that librtlsdr knows should work.

With [Homebrew](https://brew.sh):

```sh
brew install --cask mineiro/tap/morcego
```

With [Nix](https://nixos.org), on Apple silicon:

```sh
nix profile install github:mineiro/morcego
```

Or download the disk image from the [latest release](https://github.com/mineiro/morcego/releases/latest),
and drag Morcego to Applications. The app is signed, and checked by Apple.

Homebrew and Nix also give you the `morcego` command. With the disk image, it is
`/Applications/Morcego.app/Contents/MacOS/morcego`.

## Try it

From a clone, with what [Develop](#develop) lists:

```sh
blood build
./morcego                                          # the window
./morcego bar                                      # in the menu bar
./morcego tui                                      # the same, in this terminal
./morcego scan                                     # find FM stations
./morcego hunt                                     # listen for aircraft
./morcego hunt walkies                             # or ham, marine, ham-uhf
./morcego planes                                   # the aircraft around; see The sky
./morcego knob squelch 9                           # or gain, width; see Knobs
./morcego name 462.5625 "Ana's walkie"             # without a name, lists them
./morcego save                                     # keep the last 8 seconds
./morcego save --seconds 60                        # and the next minute
./morcego devices
./morcego 88.9                                     # just listen; Ctrl-C stops
./morcego tune 100.8                               # from another terminal
./morcego also 89.5                                # hear that one too; see Several at once
./morcego raw --seconds 60                         # keep all the air; see Raw recordings
./morcego open                                     # list those, or play one
./morcego status --json
./morcego stop
./morcego record --freq 88.6 --gain 30 captures/fm.cu8   # 1 second at 2.048 MS/s
./morcego peaks --freq 88.6 captures/fm.cu8
./morcego demod --freq 88.6 --tune 88.9 captures/fm.cu8 captures/fm.wav
```

Write frequencies as you like: `88.9`, `88,9`, `889`, `88.9MHz` and `88900000` are the same.
`play` and `tune` also take a station by its name, like `./morcego tune mania`, or a
band, like `./morcego tune marine`.

`./morcego record --help` lists the options for rate, gain and length.
Sharp peaks that move or vanish when you change the rate come from the dongle
itself, not from the air.

## The Mac app

`./app.sh` builds `Morcego.app` here, which opens the window. It needs Xcode, for the
icon. The libraries for the dongle are inside, so the app needs no Homebrew: `tools/libs.sh`
builds them from their official sources the first time. While you listen, the light in the Dock icon pulses, or stays lit with
Reduce Motion or Low Power Mode.

*Show in Menu Bar*, in the Morcego menu, also puts the bat in the menu bar, and brings
him back whenever the app opens. Closing the window then leaves him there, still
playing. Quitting ends both.

*Open at Login*, in the same menu and in the bat's own, brings the bat to the menu bar when
you log in. He comes up asleep, so the Mac never starts with a station blaring. Taking him
out of the menu bar turns this off too. In the command line, it is `morcego login on`, or `off`.

The media keys work, also on headphones: play and pause mute, for everyone listening, and next and
previous go to the stations you found or knotted. Control Centre shows the station, and
what it says about itself. This needs the window or the menu bar, not just the terminal.

## The window

The bat hangs above the station you hear, and orange always means what you are
hearing, now or at that moment in the waterfall. If you picked an accent colour
in System Settings, Morcego uses that instead of orange. A dotted line marks a
station you asked for until the radio confirms it.

| Do | To |
|---|---|
| Click or drag, anywhere | Tune |
| Left, right | Step to the next channel |
| Scroll, or up and down | Zoom |
| Scroll sideways | Move the view |
| Type `88.9` or `889`, then Return | Go there |
| F | Find stations, or hunt for voices; Escape ends it early |
| B | Go to the next band; with Shift, back |
| Click the band map | Go to the nearest station found there |
| Shift with left or right | Go to the next station found or knotted |
| S | Record, from 8 seconds ago; again to save |
| Shift-S | Record all the air, not just this station; again to save |
| O | Choose a raw recording to play, or go back to the air |
| G | Bring out the knobs, or put them away |
| A | Keep an ear on this station while you go elsewhere, or take it back; with Shift, take all back |
| Shift with a click | Hear that station too, without leaving yours, or stop hearing it |
| P | Watch the sky: a map of the aircraft around |
| K | Tie a knot at this station to keep it, or untie it |
| N | Give this station a name, which also ties a knot; an empty one takes it back |
| Hold R | Hear again what is under the pointer, up to 8 seconds back |
| Space | Mute, or wake the radio |
| T | Change the theme: the system's, dark or light |

It is light or dark as the system is, until you pick a theme with T, which the
window and the terminal remember. It follows macOS's Reduce Motion setting. It starts on the last station you
heard. The first time, it stays silent, finds stations and waits by the strongest.
Without a dongle it says so, and wakes up once you plug one in. If you unplug it while
listening, it goes on when the dongle is back.

The wire at the bottom is the whole band, 76 to 108 MHz, with the part in view
brighter. Each station that answered
the last scan stands on it, as tall as it is strong. A scan takes about 4 seconds,
and the sound pauses meanwhile. It keeps what rises 6 dB above the noise and
holds steady, as FM does and interference doesn't. A better antenna finds more.

Many stations send their name, and often the song, in a hidden signal called RDS.
Morcego shows both next to the number, and remembers the names. The name can take
10 seconds or more. A message that begins with … was joined in the middle. The
sound is in stereo when the station is, and narrows to mono when it gets noisy,
because stereo would hiss.

Your own names go before the station's, and work on any channel, so 462.5625 can be
"Ana's walkie". They show on the wire and wherever the station is heard. Open windows
share them within a second.

Morcego keeps everything the dongle heard in the last 8 seconds, not just the
station you were on. While you hold R, move the pointer to go to another moment
or another station. Away from the waterfall, R repeats the last 4 seconds. The
sound is shared, so everyone hears the replay.

## Knobs

Morcego picks sensible settings, so you may never need these. G puts them at the
bottom of the window, in place of the keys. Then left and right turn the one that
stands out, up and down pick another, and Backspace puts it back where it usually is.

| Knob | What it does | Usually |
|---|---|---|
| Gain | How hard the dongle listens. More hears farther, but too much smears strong stations into each other. After the highest comes *auto* | 30 dB for FM stations, 40 for voices |
| Squelch | How far above the noise a voice must be before you hear it. *Open* lets everything through, hiss too. FM stations have none | 6 dB |
| Width | How much air around the station to let in. Narrower keeps out a strong neighbour, but too narrow muffles or distorts | 200 kHz for FM stations, 13 for walkie-talkies, 16 for other voices |

Each band keeps its own, also after you quit. The line above says how strong the
signal is: the best gain is the one that makes that number highest. The orange part
of the spectrum is as wide as what you hear.

In a hunt, an open squelch counts as the usual one, or the hunt would never move on.
`play --gain` is only for that time, and holds for every band until you turn the knob.
In the command line, `./morcego knob` shows them all, and
`./morcego knob gain auto` or `./morcego knob width usual` turns one.

## Several at once

Press A to leave an ear on a station, and go on to another: you hear both. Or hold Shift
and click a signal to add it to the one you hear. The bat beats his wings and becomes many
small ones, one at each station, awake while there is something to hear. The biggest is at
the station that the arrow keys move. All you hear is orange. Shift-A goes back to one
station, and one bat.

The lowest station comes from the left and the highest from the right, as on the screen,
so you can tell them apart with your eyes closed. This is best for voices: leave ears on
a few walkie-talkie channels, or on a tower and its ground control, and the line above
says who is speaking. Two FM stations at once is mostly noise, but try it.

Up to 8 stations fit, all within the 1.8 MHz that the dongle hears at once. Going too far
from one lets go of it, and so does a hunt. The ears share the band's squelch and width,
a recording has everything you hear in it, and it all works inside a raw recording too.
Everyone listening hears the same. In the command line, `./morcego also 89.5` adds one,
`--off` takes it back, and without a station it lists them.

## The sky

![The map, with aircraft around São Paulo](docs/sky.png)

Aircraft say who and where they are about twice a second, on 1090 MHz. Press P, and Morcego
listens to them and draws a map, with the bat in the middle. His echo goes out over it, and
lights up whoever it meets. Each aircraft has the shape of its kind and points where it
flies, with its height, its path so far, and its flight, if it says. P again goes back to
your station: the dongle can't do both at once, so the sound stops meanwhile, for everyone.

| Do | To |
| --- | --- |
| Click an aircraft, or left and right | Follow it: who it is, how high and fast, and where to look up |
| Drag, scroll, or up and down | Move the map, or zoom |
| F | See them all again |
| H | Say where your antenna is: under the pointer, or in the middle |
| P, Space or Escape | Go back to the radio |

Until you press H, Morcego guesses where you are: first by your time zone, then among the
aircraft it hears. Point at your town and press it once, and it knows how far away
everything is. That stays in a file on your computer, called `home`, and helps with faint
aircraft too, because then one message is enough to place them.

An FM antenna hears only the loudest. For this one, extend each arm to about 7 cm, put it
upright, and by a window: aircraft must be in its sight, and then it can hear them 200 km
away. In a quiet sky the first one can take a minute. Not every aircraft takes part, mostly
small ones don't.

`./morcego planes` prints them, `--json` for programs, and `--home "-23.55, -46.63"` says
where you are.

## Recording

S starts a recording that already has the last 8 seconds in it, and S again saves it.
So to keep something you just heard, press it twice. Recordings are WAV files in
`Music/Morcego`, about 11 MB a minute.

They always have the station as it is now, even while it is muted or you are hearing
the past. Going to another station ends the recording and saves it, and so does
closing the last window that listens. A hunt for voices is one long recording,
without the silence between the voices.

Agents can see that you are recording, but they can't start or end one yet.

### Raw recordings

Shift-S saves everything the dongle hears, about 2 MHz of air at once, again from 8
seconds ago. Open it later and it plays as if it were happening: go from station to
station, see what else was there, turn the squelch and the width. No dongle needed.

It takes about 250 MB a minute. The size grows in the corner while you record, and it
stops by itself before the disk has less than 5 GB left. Stations nearby are in it
already, so going to one doesn't end it, but one farther away does, and so does a scan
or a hunt.

O lists the recordings, the latest first: left and right choose, Return opens. While one
plays, the wire at the bottom is its length. Click it to go there. At the end it starts
over, and Escape goes back to the air. Everyone listening hears the same.

The files are in `Music/Morcego` too, as [SigMF](https://sigmf.org): the samples in
`.sigmf-data`, and what they are in `.sigmf-meta`. Keep the two together. Other radio
programs read them, and `./morcego open` plays any raw `cu8` file made at 2.048 million
samples a second, if you tell it where it was tuned with `--freq`.

## The menu bar

Turned on in the app's menu, or with `./morcego bar`, the bat's head sits in the menu bar: ears up while it plays, asleep
otherwise. Click it for a small panel with the air around the station, its last 8
seconds and the whole band. Closing the panel keeps the sound going. Right-click the
bat for *About Morcego*, to open the window, to remove him from the menu bar, or to quit. If the menu bar is full, macOS hides the bat behind
its arrows; hold Command and drag it to a better place.

| Do | To |
|---|---|
| Drag the air sideways | Tune; let go while moving to throw it |
| Click a signal, or the band map | Go there |
| Click the waterfall, or drag down it | Hear that moment again, until you press *now* |
| The round button, or Space | Sleep, which stops the sound everywhere and frees the dongle; or wake |
| The dot | Record, from 8 seconds ago; again to save |
| The name of the band | Go to the next one |
| Escape, or click elsewhere | Close the panel |

The window's other keys work too, except zooming and R.

## Voices

Besides FM stations, Morcego hears people speaking on the radio. B goes from band to
band, and Shift-B goes back. You can also type any frequency.

| Band | MHz | Channels |
|---|---|---|
| Aircraft and control towers, in AM | 118 to 136.975 | 25 kHz apart |
| Radio amateurs (ham), 2 metres | 144 to 148 | 5 kHz |
| Boats, and the weather in North America | 156 to 163 | 25 kHz |
| Radio amateurs (ham UHF), 70 centimetres | 430 to 440 | 5 kHz |
| Walkie-talkies of the Americas, FRS and GMRS | 462.55 to 467.725 | 12.5 kHz |

All but the aircraft are in narrow FM. Many radios now speak in digital modes, which
Morcego can't decode: they sound like a buzz. What you may listen to depends on the
country.

Most of the time nobody speaks, so Morcego is silent until a voice rises above the
noise. The first time you go to a band it starts a hunt, and F starts another: it
sweeps the band over and over, stops where someone starts to speak, waits a moment
for the answer, and goes on. Channels where someone spoke stay on the wire at the
bottom.

The hunt skips what was already there when it started, since that is usually
interference. That includes recorded weather; tune to it by hand. In Europe some
aircraft channels are 8.33 kHz apart, and those in between can't be picked yet.

Aircraft are far away and quiet. An antenna by a window, about 60 cm long and
upright, hears much more than one indoors. For walkie-talkies, 16 cm is best.

### The dongle's crystal

Cheap dongles tune a little beside the mark: 50 millionths is common. An FM station
doesn't mind, but among walkie-talkies that is a whole channel. FM stations are
exact, so Morcego measures the mistake by itself whenever one comes in clearly in
stereo for 8 seconds, corrects it the next time the dongle moves, and remembers it.
So with a new dongle, listen to a good FM station first. `./morcego status --json`
shows it as `ppm`.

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

It has ten tools: `status`, `scan`, `hunt`, `play`, `also`, `replay`, `adjust`, `planes`, `mute` and `stop`. An agent
gives orders but never keeps the sound going. If the radio is off, `play` opens
the window, so there is always something you can close. Everyone listening sees
which agent chose the station.

## The helper

Only one program can use the dongle, so a background process owns it, along with
the signal processing and the sound. Everything else is a client on a local
socket that only you can open. The first `play` starts the helper. The sound
stops when the last listener leaves, and the helper ends 5 seconds after its
last client. A window or terminal opened later joins what is already playing. The helper keeps its socket and log in
`~/Library/Application Support/Morcego`; `MORCEGO_DIR` moves them.

`tune`, `status` and `stop` never keep the sound going. `record` still opens the
dongle itself, so it can't run while something is playing.

## Code

- `iq.blood`, `spectrum.blood`, `fm.blood`: signal processing, with no device or file access.
- `voice.blood`: voices in AM and narrow FM, with the squelch. `tuner.blood` picks between it and FM stations.
- `dial.blood`: the bands, their limits and channels.
- `hunt.blood`: sweeping the airband for voices.
- `knobs.blood`: gain, squelch and width, and where they can stand.
- `rds.blood`: station names and messages.
- `radio.blood`: the `Radio` service, and recording through it.
- `rtlsdr.blood`, `native/stream.c`: `Radio` on librtlsdr.
- `speaker.blood`, `native/speaker_macos.c`: the `Speaker` service, on Core Audio.
- `play.blood`: live FM, from `Radio` to `Speaker`, retuned while it plays.
- `adsb.blood`, `sky.blood`: the messages of aircraft, and where each one is.
- `chart.blood`: the map of the sky, and how it looks. `fleet.blood`: airlines and countries.
- `earth.blood`, `native/earth.c`, `tools/earth.py`: coasts, borders, towns and airports, and where the radio is.
- `wire.blood`: the messages between the helper and its clients.
- `desk.blood`: who is connected and what the radio should be doing, with no sockets or devices.
- `helper.blood`, `client.blood`: the two ends of the socket.
- `band.blood`: what was heard lately and which part is in view, for any front end.
- `past.blood`: the last seconds of raw samples, for replays.
- `tape.blood`: recordings.
- `raw.blood`, `native/disk.c`: raw recordings, and playing them in place of a dongle.
- `agent.blood`: the MCP server.
- `find.blood`, `book.blood`: finding stations, and remembering them.
- `app.blood`: what a front end shows and what each action does, for the window and the terminal.
- `seat.blood`: a front end's connection to the helper, and what it remembers.
- `paint.blood`, `screen.blood`: the window's pictures, contents and input, testable without a window.
- `panel.blood`: the menu bar panel's contents and input, testable without a menu bar.
- `bar.blood`, `native/bar_macos.m`: the bat in the menu bar, and its panel.
- `dock.blood`, `native/dock_macos.m`, `app.sh`: the Mac app, its Dock icon and the menu bar switch.
- `term.blood`: the terminal interface.
- `window.blood`: the window itself.
- `keys.blood`, `native/keys_macos.m`: the media keys, and what the Mac says is playing.
- `login.blood`, `native/login_macos.m`: opening at login.
- `comfort.blood`, `native/comfort_macos.c`: light or dark, the accent colour and Reduce Motion.
- `main.blood`: the command line.

## Roadmap

1. Open the dongle, record a short IQ sample, test the signal processing against it.
2. Play an FM station from the command line.
3. A helper that owns the dongle, so every front end can share it.
4. The window: spectrum and waterfall, click to tune, scroll to zoom, type a
   frequency to jump. Finding stations, and playing back the waterfall.
5. An MCP server for agents, and the terminal interface.
6. Aircraft voices.
7. Stereo, station names and messages.
8. The menu bar, and a Mac app.
9. Recording.
10. Narrow FM: amateurs, boats and walkie-talkies.
11. Knobs: gain, squelch and width.
12. Names for stations and channels.
13. Raw recordings.
14. Several signals at once.
15. The sky: aircraft on a map.
16. Media keys, opening at login, and a first launch without a dongle.
17. Later: 8.33 kHz channels.

macOS comes first, then Linux.

## Develop

You need [Blood](https://github.com/anomalyco/blood) 0.0.24, `brew install librtlsdr`, and Xcode for
the app. The tests need no dongle.

Checks run on your Mac before anything reaches GitHub. Turn the hooks on once per clone; they
need [mise](https://mise.jdx.dev):

```sh
mise install
git config core.hooksPath .githooks
```

| Script | Does |
|---|---|
| `tools/check.sh` | checks, tests and lints the code; runs before each push |
| `tools/audit.sh` | looks for secrets and workflow mistakes; runs before each push |
| `app.sh` | builds the app; with `--universal`, for Intel too |
| `tools/sign.sh` | signs the app, has Apple check it, and packs it |
| `tools/try.sh` | tries the packed app as someone new to it would |
| `tools/release.sh VERSION [NAME]` | releases a version with an optional name |
| `tools/publish.sh` | points Homebrew and Nix at the release; `release.sh` runs it |

`tools/release.sh 0.2.0` titles the GitHub release `v0.2.0`. Give it a nonempty, single-line
name with `tools/release.sh 0.2.0 "Night Flight"` for `v0.2.0 — Night Flight`.
Both use the tag `v0.2.0`. The title goes in the tag’s annotation.

`release.sh` pushes a tag. GitHub then builds the app, signs it, has Apple check it, tries it on
three kinds of Mac, and publishes it with proof of where it was built. To check a download
yourself: `gh attestation verify Morcego-*.dmg -R mineiro/morcego`.

## Contribute

Issues are welcome: bugs, dongles that don't work, and ideas. Pull requests aren't accepted, so
describe the change in an issue instead. Report security problems privately, as
[SECURITY.md](SECURITY.md) explains.

## Licence

Copyright © 2026 José Tiburcio Ribeiro Netto.

Morcego is free software: you can redistribute it and change it under the terms of the
[GNU General Public License](LICENSE), version 3 or, if you prefer, any later version. It
comes with no warranty.

The app has [librtlsdr](https://github.com/steve-m/librtlsdr) (GPL-2.0-or-later) and
[libusb](https://libusb.info) (LGPL-2.1-or-later) in it, and parts of Blood (MIT and others).
Their licences are in `Morcego.app/Contents/Resources/Licences`.

The map is made with [Natural Earth](https://www.naturalearthdata.com), which is in the public domain.
