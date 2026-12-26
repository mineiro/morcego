# Morcego

A software-defined radio receiver for macOS and Linux, written in Blood.
*Morcego* is Portuguese for "bat": it hears what people can't.

It is a calmer, more modern take on what
[SDR++](https://github.com/AlexandreRouma/SDRPlusPlus) does: one large spectrum
and waterfall, direct manipulation, and settings that stay hidden until needed.

**Status:** plays FM stations live from the command line, in mono. Also records
from the dongle, finds signals in recordings and turns them into WAV files. No
window yet.

## Try it

```sh
blood build
./morcego devices
./morcego play 88900000                            # Ctrl-C stops
./morcego record --freq 88600000 --gain 30 captures/fm.cu8   # 1 second at 2.048 MS/s
./morcego peaks --freq 88600000 captures/fm.cu8
./morcego demod --freq 88600000 --tune 88900000 captures/fm.cu8 captures/fm.wav
```

`./morcego record --help` lists the options for rate, gain and length.
Sharp peaks that move or vanish when you change the rate come from the dongle
itself, not from the air.

## Code

- `iq.blood`, `spectrum.blood`, `fm.blood`: signal processing, with no device or file access.
- `radio.blood`: the `Radio` service, and recording through it.
- `rtlsdr.blood`, `native/stream.c`: `Radio` on librtlsdr.
- `speaker.blood`, `native/speaker_macos.c`: the `Speaker` service, on Core Audio.
- `play.blood`: live FM, from `Radio` to `Speaker`.
- `main.blood`: the command line.

## Roadmap

1. Open the dongle, record a short IQ sample, test the signal processing against it.
2. Play an FM station from the command line.
3. The window: spectrum and waterfall, drag to tune, scroll to zoom, type a
   frequency to jump.
4. Later: AM and airband, bookmarks, recording, ADS-B.

macOS comes first, then Linux.

## Needs

- Blood 0.0.23
- `brew install librtlsdr`
- An RTL-SDR dongle (developed with an RTL2832U + R820T2)
