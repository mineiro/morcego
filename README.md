<img src="docs/logo.png" width="160" alt="Morcego's icon: a USB dongle that is also a bat, hanging upside down">

# Morcego

A software-defined radio receiver for the Mac, written in [Blood](https://github.com/anomalyco/blood).
*Morcego* is Portuguese for "bat": it hears what people can't.

It is a calmer, more modern take on what
[SDR++](https://github.com/AlexandreRouma/SDRPlusPlus) does: one large spectrum
and waterfall, direct manipulation, and settings that stay hidden until needed.

![Demo Air tuned to 88.9 MHz, with the bat above the selected FM signal and eight seconds of waterfall below](docs/radio.png)

Listen to stereo FM, aircraft, amateurs, boats and walkie-talkies. Tune several
stations at once, replay the last eight seconds or switch to a map of nearby
aircraft. The Mac window, menu bar, terminal and MCP server share one receiver.

**No dongle handy?** Choose *File → Play Demo Air* or run `./morcego window --demo`
from a build of this checkout. Both screenshots here show simulated signals.

## Install

Morcego needs macOS 15 or later, on Apple silicon or Intel. Live reception needs
an RTL-SDR dongle. It was made with an RTL2832U and R820T2, and others that
librtlsdr knows should work. Demo Air and playback of raw recordings work without one.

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
./morcego window --demo                            # simulated stations, voices and aircraft
./morcego window --demo --sky --inspector          # the map and its inspector
./morcego window --compact                         # start at 640 × 480
./morcego bar                                      # in the menu bar
./morcego tui                                      # the same, in this terminal
./morcego scan                                     # find FM stations
./morcego scan --names                             # on an idle radio, wait for their RDS names too
./morcego hunt                                     # listen for aircraft
./morcego hunt walkies                             # or ham, marine, ham-uhf, pmr446
./morcego hunt aircraft --muted --progress -s 60   # check a minute of sweeps silently
./morcego hunt aircraft --pinned                   # listen just on saved aircraft channels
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
builds them from their official sources the first time.

Demo Air sends simulated stereo FM, station names and messages, bursts of AM
and narrow FM, and aircraft to the receiver. Try 88.9 MHz, or press P for Sky.
Its stations, antenna placement and knob changes stay separate from live radio.
You can pin stations in Demo Air. Those pins disappear when you leave the demo.
When a dongle appears, choose **Use RTL-SDR** in the header to listen to it.
Without a dongle, choose **Exit demo** to leave the simulation.

*Show in Menu Bar*, in the Morcego menu, also puts the bat in the menu bar, and brings
him back whenever the app opens. Closing the window then leaves him there, still
playing. Quitting ends both.

*Open at Login*, in the same menu and in the bat's own, brings the bat to the menu bar when
you log in. He comes up asleep, so the Mac never starts with a station blaring. Taking him
out of the menu bar turns this off too. In the command line, it is `morcego login on`, or `off`.

The media keys work, also on headphones: play and pause mute, for everyone listening, and next and
previous go to the stations you found or knotted. Control Centre shows the station, and
what it says about itself. This needs the window or the menu bar, not just the terminal.
After 15 seconds on mute, Morcego releases the media keys to other apps. Unmute
in Morcego to use them again.

### Choose a Dock icon

![The six bats awake above and asleep below. Left to right: Original, Twilight, Grape, Echo, Fuzz and Blood.](docs/icons.png)

Open **Morcego → About Morcego** and click a bat to see it in the Dock, or choose
one from **Morcego → Dock Icon**. Morcego remembers your choice. Finder keeps
the original purple bat.

**Original** is the default. The ruby wings on **Blood** are a nod to the
language Morcego is written in. All six bats wake when you turn the receiver on
and sleep when you turn it off. Muting leaves the bat awake. A separate `REC`
badge appears while you record audio or raw samples.

## The window

The bat hangs above the station you hear. The accent colour marks what you hear
now in the spectrum and what you heard then in the waterfall. It defaults to
garnet and follows a custom accent in System Settings. A dotted line marks a
station you asked for until the radio confirms it.

The sidebar brings together the receiver, Sky, recordings and Night Log.
Choose **Stations** for the current band or **Pinned** for your pins across
all bands. Click the star beside the station name to pin it. In a narrow window
the sidebar folds away; ⌘B opens it over the receiver.
Click the band name in the toolbar to see where each band will tune. It opens
the same choices as the **Band** menu, with each frequency shown below its name.

| Do | To |
|---|---|
| Click or drag across the spectrum | Tune |
| Drag either edge of the passband | Change the channel width; double-click to reset |
| Drag the squelch line on a voice band | Change the threshold; double-click to reset |
| Left, right | Step to the next channel |
| Pinch or scroll vertically over the spectrum or waterfall | Zoom at the pointer; up and down zoom at the centre |
| Scroll sideways or Option-drag | Pan a zoomed view without tuning |
| Smart Zoom | Zoom in at the pointer, or return to the full spectrum |
| ⌘0 | Show the full spectrum, or fit all aircraft in Sky |
| Right-click or Control-click | Tune or monitor a channel, zoom, or freeze the waterfall |
| Type `88.9` or `889`, then Return | Go there |
| F | Find stations, or hunt for voices; Escape ends it early |
| ⇧⌘F | Hunt pinned channels in the current voice band |
| B | Go to the next band; with Shift, back |
| ⌘1 through ⌘7 | Switch directly to a band in the Band menu |
| Click the band map | Go to the nearest station found there |
| Shift with left or right | Go to the next station found or knotted |
| S | Record, from 8 seconds ago; again to save |
| Shift-S | Record all the air, not just this station; again to save |
| O or ⌘O | Open the recordings library |
| G | Bring out the knobs, or put them away |
| A | Keep an ear on this station while you go elsewhere, or take it back; with Shift, take all back |
| Shift with a click | Hear that station too, without leaving yours, or stop hearing it |
| P | Watch the sky: a map of the aircraft around |
| K | Tie a knot at this station to keep it, or untie it |
| N | Give this station a name, which also ties a knot; an empty one takes it back |
| Hold R | Hear again what is under the pointer, up to 8 seconds back |
| Click Replay | Keep replaying; drag in the waterfall to scrub, then click Live or press Escape |
| Click or drag the history below the waterfall | Replay the displayed station; the right edge returns to live |
| Scroll sideways over the history during replay | Scrub back or forward |
| Shift-drag a rectangle in the waterfall | Loop the selection or save it as a WAV |
| W | Freeze or resume the waterfall while reception continues |
| Space | Mute or unmute the sound, keeping the dongle open; wake a sleeping receiver |
| Shift-Space | Put the receiver to sleep and release the dongle, or wake it |
| ⌘K | Search for a command, station, band or frequency |
| ⌘B | Show or hide the sidebar |
| ⌘/ | Open the list of commands and shortcuts |
| ⌥⌘I | Show the inspector and Night Log |
| ⌘Z | Undo a name, knot, knob change, ear removal or antenna placement |
| ⌘, | Open Settings |
| ⌘W | Dismiss the current dialog or close the window |
| I | Announce the receiver status with VoiceOver |
| ⌥E | Hear the visible spectrum as a short stereo sweep |
| T | Change the theme: the system's, dark or light |

With **Smart Zoom** enabled in System Settings, double-tap with two fingers
on the trackpad or with one finger on a Magic Mouse. A sideways flick glides
to a stop. Vertical zoom stops when you lift your fingers.

The inspector docks when there is room for it beside the receiver and floats
over smaller windows. Its **Night Log** keeps the latest 120 events in this
window, including station messages, squelch openings, saved files and aircraft
emergencies. Filter by text, click a recent opening to replay the signal from
the start of the measured window, or click a saved file to show it in Finder.

The receiver remembers its window size and position between launches. Use
`morcego window --compact` to start at 640 × 480 without changing the saved
frame. You can tile the window and change bands in place.

If the receiver window changes size unexpectedly, turn on **Help → Log Window
Changes** before switching bands. Choose **Help → Reveal Window Log in Finder**
to inspect `window.log`. It records elapsed time, window and content sizes,
display changes, focus, zoom, full screen and band changes. It stays on your
Mac and starts over at 1 MiB. Logging is off by default. Choose the same
command again or close the receiver to stop it.

Settings opens in its own window, so you can keep listening and tuning as you
change preferences. You can turn off single-key shortcuts or trackpad haptics, show the
frequency in the menu bar, pick a channel grid for aircraft and change FM
de-emphasis. The window follows the Mac's contrast and motion preferences.

It is light or dark as the system is, until you pick a theme with T, which the
window and the terminal remember. It starts on the last station you
heard. The first time, it stays silent, finds stations and waits by the strongest.
If someone is already listening, it joins their station even when muted.
Without a dongle it says so, and wakes up once you plug one in. If you unplug it while
listening, it goes on when the dongle is back.

The wire below the waterfall shows the whole FM band, 76 to 108 MHz, with the part in view
brighter. Each station that answered
the last scan stands on it, as tall as it is strong. A scan takes about 4 seconds,
and the sound pauses meanwhile. It looks for a steady signal at least 6 dB
above the noise and rejects narrow spikes, even several close together.
A better antenna finds more.

Many FM stations send their name, and often the song, in a signal called RDS.
Morcego checks the name two letters at a time, so a missing pair can come in
on a later pass. It can also recover a song title from separate broadcasts
of the same RadioText message. **RDS 93%** means 93% of the last batch of
32 blocks passed their checks. **Name 3/4** means three of the four pairs
have repeated.
Morcego waits about four seconds for a steady name and can put together
longer names that alternate between two fields. A message beginning with …
was joined in the middle. Even a strong stereo station can have no readable RDS.

After **Find**, Morcego checks unnamed stations within reach while you listen.
When muted and alone it can also visit farther stations, then return to your
frequency. The header shows which frequency it is checking. Morcego moves on
after about 2 seconds without RDS or 10 seconds without repeated letters.
When letters are coming through, it waits up to 18 seconds in all. If it
loses RDS lock before the 10-second mark, it can spend the extra 8 seconds
on one more visit after the other stations. Tuning, recording,
replaying or another listener joining ends the search. To check the whole
list from the command line, use `morcego scan --names` with the radio off.
Morcego saves each confirmed name as it comes in. `morcego scan --names --json`
includes a `name` on each result, empty if unknown. Plain `morcego scan`
still returns after the quick scan.

The sound is in stereo when the station is, and narrows to mono when it gets
noisy, because stereo would hiss.

Your own names go before the station's, and work on any channel, so 462.5625 can be
"Ana's walkie". They show on the wire and wherever the station is heard. Open windows
share them within a second.

Morcego keeps everything the dongle heard in the last 8 seconds, not just the
station you were on. While you hold R, move the pointer to go to another moment
or another station. Away from the waterfall, R repeats the last 4 seconds. The
sound is shared, so everyone hears the replay.

The history beside **Replay** shows eight seconds of audio levels. On AM and
narrow FM the receiver measures 50 ms at a time. The bars hold the last level
until the next measurement fills in the corresponding waterfall rows. When the
dongle covered a frequency you weren't tuned to, the bars show its signal
strength instead. Gaps mean there was no measurement. You can pick another
station in the waterfall and keep scrubbing it here.

Click a time in the left margin to replay that moment on the current station.
To keep just one transmission, Shift-drag around it and choose *Loop Slice* or
*Save WAV*. A loop holds the selected sound for as long as it plays, so you can
save it even after it scrolls away. Pausing the waterfall alone leaves the
eight-second audio buffer running.

## Knobs

Press G or choose **View → Show Receiver Controls**. Drag a slider or click
the minus and plus buttons to adjust it. The left and right arrows change the
selected value, up and down pick another, and Backspace resets it. A single
Undo takes back an entire drag.

| Knob | What it does | Usually |
|---|---|---|
| Gain | How hard the dongle listens. More hears farther, but too much smears strong stations into each other. After the highest comes *auto* | 30 dB for FM stations, 40 for voices |
| Squelch | How far above the noise a voice must be before you hear it. *Open* lets everything through, hiss too. FM stations have none | 6 dB |
| Width | How much air around the station to let in. Narrower keeps out a strong neighbour, but too narrow muffles or distorts | 200 kHz for FM stations, 13 for walkie-talkies, 16 for other voices |

Each band keeps its own, also after you quit. The line above says how strong the
signal is: the best gain is the one that makes that number highest. The highlighted part
of the spectrum is as wide as what you hear.

In a hunt, an open squelch counts as the usual one, or the hunt would never move on.
`play --gain` is only for that time, and holds for every band until you turn the knob.
In the command line, `./morcego knob` shows them all, and
`./morcego knob gain auto` or `./morcego knob width usual` turns one.

## Several at once

Press A to leave an ear on a station, and go on to another: you hear both. Or hold Shift
and click a signal to add it to the one you hear. The bat beats his wings and becomes many
small ones, one at each station, awake while there is something to hear. The biggest is at
the station that the arrow keys move. Each audible channel is highlighted. Shift-A goes back to one
station, and one bat.

The main station is in the centre. Each other station gets a stereo position
that stays put as you add and remove ears. Try a tower and its ground control:
while the main voice speaks, the others drop by 6 dB. The strip above the spectrum
shows who is speaking. Use *Focus* to make a channel the main one, *Solo* to hear
it in isolation, or *Mute* to silence one channel. Space still mutes the whole mix.

Up to 8 stations fit, all within the 1.8 MHz that the dongle hears at once. Going too far
from one lets go of it, and so does a hunt. The ears share the band's squelch and width,
a recording has everything you hear in it, and it all works inside a raw recording too.
Everyone listening hears the same. In the command line, `./morcego also 89.5` adds one,
`--off` takes it back, and without a station it lists them.

## The sky

![Demo Air showing simulated aircraft around São Paulo, with the Sky inspector open](docs/sky.png)

Aircraft say who and where they are about twice a second, on 1090 MHz. Press P, and Morcego
listens to them and draws a map, with the bat in the middle. His echo goes out over it, and
lights up whoever it meets. Each aircraft has the shape of its kind and points where it
flies, with its height, its path so far, and its flight, if it says. P again goes back to
your station: the dongle can't do both at once, so the sound stops meanwhile, for everyone.

Use **Set home** and **Fit all** above the map. The arrows below it step through
aircraft. Click an emergency code to follow that flight, or **Back to radio**
to resume listening.

| Do | To |
| --- | --- |
| Click an aircraft, or left and right | Follow it: who it is, how high and fast, and where to look up |
| Drag or scroll with two fingers | Pan the map |
| Pinch, turn the mouse wheel, or press up or down | Zoom |
| Smart Zoom | Zoom in at the pointer or fit all aircraft again |
| Right-click or Control-click | Zoom, fit all aircraft, or start placing the antenna |
| F | See them all again |
| H, then click the map | Place the antenna; Escape cancels placement |
| P or Space | Go back to the radio |
| Escape | Clear a selection, then go back to the radio |

Until you place the antenna, Morcego guesses where you are: first by your time zone, then among the
aircraft it hears. Press H and click your town, and it knows how far away
everything is. That stays in a file on your computer, called `home`, and helps with faint
aircraft too, because then one message is enough to place them.

An FM antenna hears only the loudest. For this one, extend each arm to about 7 cm, put it
upright, and by a window: aircraft must be in its sight, and then it can hear them 200 km
away. In a quiet sky the first one can take a minute. Not every aircraft takes part, mostly
small ones don't.

Sky counts every decoded message, including the first from an unfamiliar
aircraft. A second message from the same address within 60 seconds confirms
the aircraft. It can appear in the list before it sends enough information
to place it on the map. After two minutes of silence it leaves the list.
Message totals continue until you leave Sky.

`./morcego planes` prints aircraft and ends with a reception summary. `--json`
keeps the aircraft array for programs. While watching Sky, `./morcego status
--json` includes `reception` with `received`, `confirmed_messages`, `aircraft`
and `positioned`. Use `--home "-23.55, -46.63"` with `planes` to say where you are.

## Recording

S starts a recording that already has the last 8 seconds in it, and S again saves it.
So to keep something you just heard, press it twice. Recordings are WAV files in
`Music/Morcego`, about 11 MB a minute.

They always have the station as it is now, even while it is muted or you are hearing
the past. Going to another station ends the recording and saves it, and so does
closing the last window that listens. A hunt for voices is one long recording,
without the silence between the voices.

Switching to Sky while recording asks whether to save first. Return saves and
opens Sky. Escape or ⌘W keeps recording. Agents can see
that you are recording. The helper refuses requests that would interrupt it.

Press O or ⌘O for **Recordings**. WAV and SigMF recordings appear together,
newest first, with their duration, size and the space left on disk. Use the
arrows and Return to open one, or choose *Reveal* or *Trash*. WAV files open
in your Mac's audio player. SigMF recordings play in Morcego. Done, Escape and
⌘W close the library and keep playback going. Choose **Return to Live Air**
to stop playing a raw recording.

### Raw recordings

Shift-S saves everything the dongle hears, about 2 MHz of air at once, again from 8
seconds ago. Open it later and it plays as if it were happening: go from station to
station, see what else was there, turn the squelch and the width. No dongle needed.

It takes about 250 MB a minute. The size grows in the corner while you record, and it
stops by itself before the disk has less than 5 GB left. Stations nearby are in it
already, so going to one doesn't end it, but one farther away does, and so does a scan
or a hunt.

While a raw recording plays, the wire at the bottom is its length. Click it
to go there. At the end it starts over. With the library closed, Escape goes
back to live air.
Everyone listening hears the same.

The files are in `Music/Morcego` too, as [SigMF](https://sigmf.org): the samples in
`.sigmf-data`, and what they are in `.sigmf-meta`. Keep the two together. In
Finder, use *Open With → Morcego* on either file. Other radio programs read
them, and `./morcego open` plays any raw `cu8` file made at 2.048 million
samples a second, if you tell it where it was tuned with `--freq`.

## The menu bar

Click **Mini player** in the window to put the bat in the menu bar and open
a compact player. Drag its history to replay, use the pin to keep it open, or
expand it to see the spectrum and waterfall. Click the station to open the window.

You can also turn on the bat in the app's menu or with `./morcego bar`. Its ears
stay up while the receiver is on, even when muted. Click it for the full
panel with the air around the station, its last 8
seconds and the whole band. Closing the panel keeps the sound going. Click *Pin*
to keep it open while you work in another app. Right-click the bat to open the
window or Settings, pin the player, put the receiver to sleep or quit. If the menu bar is full, macOS hides the bat behind
its arrows; hold Command and drag it to a better place.

| Do | To |
|---|---|
| Drag the air sideways | Tune; let go while moving to throw it |
| Click a signal, or the band map | Go there |
| Click the waterfall, or drag down it | Hear that moment again, until you press *Live* |
| Space | Mute or unmute, as in the window |
| The moon or sun, or Shift-Space | Sleep and free the dongle, or wake |
| The dot | Record, from 8 seconds ago; again to save |
| The name of the band | Go to the next one |
| Escape, or click elsewhere when unpinned | Close the panel |

Hold R for replay and press W to pause the waterfall, just as in the window.

## Voices

Besides FM stations, Morcego hears people speaking on the radio. B goes from band to
band, and Shift-B goes back. You can also type any frequency.

| Band | MHz | Channels |
|---|---|---|
| Aircraft and control towers, in AM | 118 to 136.975 | 25 or 8.33 kHz |
| Radio amateurs (ham), 2 metres | 144 to 148 | 5 kHz |
| Boats, and the weather in North America | 156 to 163 | 25 kHz |
| Radio amateurs (ham UHF), 70 centimetres | 430 to 440 | 5 kHz |
| European walkie-talkies, PMR446 | 446.00625 to 446.19375 | 12.5 kHz |
| Walkie-talkies of the Americas, FRS and GMRS | 462.55 to 467.725 | 12.5 kHz |

All but the aircraft are in narrow FM. Many radios now speak in digital modes, which
Morcego can't decode: they sound like a buzz. What you may listen to depends on the
country.

The squelch keeps the radio quiet until a signal rises above the noise.
The first time you go to a band it starts a hunt, and F starts another: it
sweeps the band over and over, stops on a new signal, waits a moment for an
answer, and goes on. Channels it heard stay on the wire at the bottom.

The hunt skips what was already there when it started, since that is usually
interference. That includes recorded weather; tune to it by hand. Press X when a
hunt stops on a channel to skip it for the rest of the session. Shift-X clears
the list. For aircraft channels 8.33 kHz apart, change *Airband spacing* in
Settings. Both tuning and hunting use the selected spacing.

Aircraft are far away and quiet. An antenna by a window, about 60 cm long and
upright, hears much more than one indoors. For walkie-talkies, 16 cm is best.

### Hunting pinned channels

Short calls can end before a sweep gets back to the tower. Tune to the channels
you want and pin each with the star or K. Choose **Radio → Hunt Pinned Channels**
(⇧⌘F), or press Shift-F in the terminal. You can do this while a full-band hunt
is running. F stops either hunt. Press F again to sweep the whole band.

Hunt takes the pins on the current band and channel spacing when it starts.
Stop and start it again to pick up changes. X still skips a channel and Shift-X
clears the skips. Skipped pins stay in the count. If you skip them all, the
hunt waits for you to clear the list.

Nearby pins share a measurement. When one group fits without moving the
tuner, Hunt checks it every 64 ms while sweeping. The range shows the first
and last pin in the group. Only pins count towards the sweep totals.

While waiting for a reply, Hunt checks each silent 50 ms of audio for
another pinned channel it can hear without moving the tuner. The current
conversation has priority. If two people talk at once, you may miss the
start of the other call. When calls on two pins start in the same measurement,
the weaker one stays eligible. Once the first channel falls silent, Hunt tries
the strongest eligible pin and switches if its squelch opens. These checks
leave the sweep count alone. Pins that need a retune wait for the sweep.

```sh
morcego name 118.7 "Tower"
morcego name 119.1 "Approach"
morcego hunt aircraft --pinned --muted --progress -s 60
```

The MCP `hunt` tool takes `{"on":true,"band":"aircraft","pinned":true}`.
The command line and MCP use saved pins. In Demo Air, start a pinned hunt
in the window or terminal where you made the temporary pins. With no matching
pins, or with an older helper, the pinned hunt won't start.

### Following a hunt

**Sweep 3 · 5/12** means the fifth part of the third pass across the band.
The range below it shows which channels Hunt is checking. The big number
stays on the station you'll hear if you stop the hunt. Open the receiver
inspector with ⌥⌘I or run `morcego status` to see the last complete pass.

Hunt measures 64 ms at each step. It looks for channels at least 8 dB above
the noise across that part of the band, or 6 dB when hunting pins.
**After quiet** counts those that were quiet long enough for a new signal
to stand out. If many reach the threshold but none follow quiet, Hunt keeps
moving. **Selected** counts the times it stopped to listen after checking
neighbouring channels and rejecting bursts of interference. One signal
can cover several channels. Once tuned, the
squelch measures noise near that channel and decides whether to let sound
through.

When the tuner can stay put, Hunt listens from the start of the 64 ms
measurement that found the signal. This can save the first syllable of a
short call. Replay and recordings include the same opening. If the tuner
has to move, listening starts after it settles. Both full-band and pinned
hunts use the usual squelch checks.

`morcego hunt --progress` writes sweep counts to standard error. Standard
output lists frequencies as squelch opens. `--muted` silences the shared
receiver and leaves it muted. Ctrl-C or `--seconds` ends the command's own
hunt. Other listeners stay on the last station. If someone starts another
hunt, the command exits and leaves the new hunt running.

During a sweep, `status --json` and MCP `status` include `hunt_progress`:
`sweep`, `step` and `steps`, the first and last channel (`from_hz` and
`to_hz`), and `threshold_db`. From the second sweep, `previous` reports
`checked`, `avoided`, `hidden`, `above_threshold`, `after_quiet` and
`selected`. The first three add up to the channel count. `hidden` counts
channels obscured by the dongle's own centre signal. On closely spaced
grids the tuner shifts on alternate sweeps to check those channels too.
`hunt_pins` gives the number of pins in a pinned hunt, even while listening
to a call. It is zero for a full-band hunt.

### Reading the squelch

Open the receiver inspector with ⌥⌘I or run `morcego status`. **Signal** is
how far the main channel rises above nearby noise. **Squelch** shows whether
the gate is open, closed or bypassed. **Audio** is the level after the gate,
before mixing or muting. A strong carrier can open the gate and carry very
little sound. Hiss can be loud too. Listen to tell whether someone is speaking.

The gate opens above the selected threshold and stays open a little below
it to avoid cutting in and out. At 6 dB or more, if a signal falls just short,
the receiver checks both halves of the 50 ms window. A short call can open
the gate even if the other half was quiet. `status --json` and MCP `status`
report the latest AM or narrow FM measurement in `voice` once available:

| Field | Meaning |
|---|---|
| `start` | First input sample in this window, on the waterfall clock at 2,048,000 samples per second |
| `above_noise_db` | Signal above local noise, in dB |
| `squelch_db` | Opening threshold in use. Zero bypasses the gate. A hunt uses 6 dB in place of zero |
| `open` | Gate decision for this window, including a bypass |
| `audio_dbfs` | RMS audio level in decibels relative to full scale. The meter reads silent at its floor of −96 dBFS |

After the gate closes, the receiver waits half a second before setting
`quiet` so a short pause won't end a transmission. During that pause,
`voice.open` and `quiet` can both be false.

### The dongle's crystal

Cheap dongles can tune a little off frequency. An error of 50 parts per million
(ppm) can put a walkie-talkie a whole channel away. Listen to a clear stereo FM
station for at least eight seconds. Morcego estimates the error, remembers it
and applies it on the next hardware retune. A nearby station may be within the
same span, so switching bands is a good way to check.

The inspector, Lens and Roost (when space allows), and `./morcego status` show
when Morcego is learning, when a correction is pending and when it is in use.
In `status --json`, `calibrated` distinguishes a measured zero from no measurement,
`ppm` is the learned correction and `applied_ppm` is the current driver setting.
Estimates can vary between stations. Demo Air and raw playback skip calibration.

## The terminal

Run `morcego tui` or start on a station with `morcego tui --tune 93.5`.
The terminal and the Mac window can share the receiver. Browsing is local.
Tuning, muting and replay change what everyone hears.

**Lens** opens with the spectrum above eight seconds of history. Click a signal
or move with the arrows. **Look** follows your selection while **Tune** shows
the station on the radio. In a wide terminal, click a channel's **max** value
to jump to its strongest moment.

Press `v` for **Roost** to compare up to six channels side by side in time. The
marker sweeps across the display every eight seconds. `/` in a trace means
there was no measurement. A dot means the channel was quiet. Press `v` again
to see the same frequency and instant in Lens.

| Key | Action |
|---|---|
| ← → in Lens, ↑ ↓ in Roost | Browse frequencies or channels. Hold Shift to tune the next known station |
| ↑ ↓ in Lens, ← → in Roost | Move about half a second in time, or 16 ms with Shift |
| `[` and `]` | Find the previous or next complete burst at least 20 dB above the noise |
| Enter | Tune the selection, or type a frequency and press Enter |
| `r` | Replay from the selection (four seconds back when following live). Press again to stop |
| `l` | Loop up to a second from that point on live air |
| `w` | Freeze or resume the display. The eight-second replay buffer keeps moving |
| Esc | Leave replay, release the hold and follow the tuner |
| `+` and `-` | Zoom Lens around the selected frequency |
| `s`, Shift-S, `o` | Record audio, record raw samples, open recordings |
| `g`, `b`, `f`, Space | Adjust knobs, change band, find stations or hunt voices, mute or listen |
| Shift-F | Hunt pinned channels in this voice band |
| `p` | Open Sky or return to radio. Use the arrows to select an aircraft and `!` to find an emergency |
| `d` | Switch to the original dial or the full Sky map. Press again to return |
| `/` or `?` | Search commands, shortcuts and stations |
| `q` | Quit |

On the original dial, arrows and clicks tune directly. Hold `r` to replay under
the pointer. In terminals that don't report releases, replay ends a moment
after the key stops repeating.

When a tune, scan, hunt or switch to Sky could end a recording, Enter confirms
and Esc cancels. If the terminal is too small to show both choices, enlarge
it or press Esc.

The plots need 60 × 20 characters. Try 100 × 36 or larger for the inspector
and Sky radar. The theme follows the terminal background when available;
`t` changes it. Lens uses text cells everywhere and can draw a finer waterfall
when a local terminal answers the Kitty graphics probe. Press `c` to switch
between pixels and cells there. `NO_COLOR=1 morcego tui` uses plain text.

## Agents

`./morcego mcp` is an MCP server on standard input and output. To add it to
Claude Code:

    claude mcp add morcego -- /path/to/morcego mcp

It has ten tools: `status`, `scan`, `hunt`, `play`, `also`, `replay`, `adjust`, `planes`, `mute` and `stop`. An agent
gives orders but never keeps the sound going. If the radio is off, `play` opens
the window, so there is always something you can close. Everyone listening sees
which agent chose the station.

In Settings, choose **Observe** for read-only status, **Ask** to approve each
change, or **Co-Pilot** (the default) to let an agent steer. An unanswered
request expires after 25 seconds. While an agent controls the radio, **Take Over**
keeps its station and **Revert** returns to yours. Tuning by hand takes control
immediately. The helper also ends an idle grant after ten minutes.

The helper appends agent actions to `night.log` in its data folder. Clearing
the window's Night Log clears the on-screen history only.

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
- `hunt.blood`: sweeping the voice bands for new signals and reporting coverage.
- `knobs.blood`: gain, squelch and width, and where they can stand.
- `rds.blood`, `identify.blood`: station names, messages and the checks after an FM scan.
- `radio.blood`: the `Radio` service, and recording through it.
- `rtlsdr.blood`, `native/stream.c`: `Radio` on librtlsdr.
- `speaker.blood`, `native/speaker_macos.c`: the `Speaker` service, on Core Audio.
- `play.blood`: live FM, from `Radio` to `Speaker`, retuned while it plays.
- `demo.blood`, `demo_sky.blood`: simulated radio samples and aircraft.
- `adsb.blood`, `sky.blood`: the messages of aircraft, and where each one is.
- `chart.blood`: the map of the sky, and how it looks. `fleet.blood`: airlines and countries.
- `earth.blood`, `native/earth.c`, `tools/earth.py`: coasts, borders, towns and airports, and where the radio is.
- `wire.blood`: the messages between the helper and its clients.
- `desk.blood`: who is connected and what the radio should be doing, with no sockets or devices.
- `helper.blood`, `client.blood`: the two ends of the socket.
- `band.blood`: what was heard lately and which part is in view, for any front end.
- `past.blood`: the last seconds of raw samples, for replays.
- `tape.blood`: recordings.
- `library.blood`, `native/library_macos.m`: the recordings library and Finder actions.
- `raw.blood`, `native/disk.c`: raw recordings, and playing them in place of a dongle.
- `agent.blood`: the MCP server.
- `find.blood`, `book.blood`: finding stations, and remembering them.
- `app.blood`: what a front end shows and what each action does, for the window and the terminal.
- `omni.blood`, `undo.blood`: command and station search, and undo history.
- `journal.blood`, `nightlog.blood`: the session's events and the helper's agent log.
- `a11y.blood`, `sweep.blood`: accessibility descriptions and Echo Sweep.
- `seat.blood`: a front end's connection to the helper, and what it remembers.
- `paint.blood`, `screen.blood`: the window's pictures, contents and input, testable without a window.
- `sidebar.blood`, `stations.blood`, `transport.blood`: navigation, station lists and playback controls.
- `trace.blood`, `seek.blood`: measured history and replay shared by the window and the mini player.
- `panel.blood`: the menu bar panel's contents and input, testable without a menu bar.
- `bar.blood`, `native/bar_macos.m`: the bat in the menu bar, and its panel.
- `dock.blood`, `native/dock_macos.m`, `native/about_macos.m`, `app.sh`: the Mac app, its Dock icons and the menu bar switch.
- `term.blood`, `term_controls.blood`: the terminal, original dial and command search.
- `term_scope.blood`, `term_lens.blood`, `term_roost.blood`: browsing and replay on the sample clock.
- `term_pixels.blood`, `term_sky.blood`: pixel waterfall and terminal aircraft display.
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
17. Demo Air, the recordings library, spatial listening, 8.33 kHz channels and PMR446.
18. The Anomaly receiver, station sidebar, scrubbable history, compact player and six Dock bats.
19. Lens, Roost and Sky in the terminal, with burst search and replay.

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
| `tools/check-icons.sh` | checks all six Dock icons in an isolated app after building |
| `tools/check-icons.sh --dialogs` | brings the test app to the front to check Settings, menus, recording confirmation and keyboard focus. GitHub’s Check workflow runs this on its own Mac |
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
The Dock icon picker is adapted from [Leech](https://github.com/mineiro/leech) (MIT).
Their licences are in `Morcego.app/Contents/Resources/Licences`.

The map is made with [Natural Earth](https://www.naturalearthdata.com), which is in the public domain.
