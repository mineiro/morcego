# The bat

- `Morcego.icon`: the app icon, in every macOS style. Opens in Icon Composer; compile it with `actool --app-icon Morcego`. The system draws the original bat asleep at rest. The Dock uses `dock/awake.png` while the receiver is on, including while muted.
- `dock/awake.png`: the original with its wings open. `asleep` and `awake-dim` are alternate renders for previews.
- `dock/alternates/`: `twilight.png`, `grape.png`, `echo.png`, `fuzz.png` and `blood.png`, each with a matching `{name}-asleep.png`. `app.sh` copies the pairs to `Resources/alternates/`. The Dock menu and About panel in `native/about_macos.m` share the same choice. AppKit draws the [`REC` badge](../docs/recording-badge.md) independently of the pose.

## Artwork

The five alternates use the original Blender model, camera, studio lights and
two poses. Baku runs the pose and material scripts and renders transparent
layers in Cycles. Icon Composer adds the background, shadow and glass edge.
The 824 × 824 face sits in the centre of a 1024 × 1024, 16-bit Display P3 PNG.
All twelve tiles share the same alpha mask.

- **Twilight** has satin wings and a dark blue sky.
- **Grape** shows the receiver board and copper coil through a violet shell.
- **Echo** folds its signal bars in when it sleeps.
- **Fuzz** has felt wings with stitched edges.
- **Blood** has faceted ruby wings and a red power light, a nod to the language Morcego is written in.

The [Blender master, pose scripts and material settings](../tools/dock-art/)
are part of Morcego under GPL-3.0-or-later. The app builds from the PNGs here.
To edit a bat, change `src/usb.js` for both poses or the bat's own script for
its materials. `make.py` supplies the sky colours and uses `Morcego.icon` as
the template for the glass and shadow.

To rebuild from the repository root, use Baku (`ba` 0.7.5), Python 3,
ImageMagick 7 and Icon Composer with design generation 27. Set `ICTOOL` if
the app is outside `/Applications`.

```sh
python3 tools/dock-art/make.py                         # all five pairs
python3 tools/dock-art/make.py blood --pose awake      # one pose
python3 tools/dock-art/make.py --finish-only twilight  # reuse the rendered layers
```

The script writes editable Blender scenes, transparent layers, Icon Composer
documents, previews and tiles under `build/dock-art/`. Save any hand edits
elsewhere before rebuilding. Each tile's alpha mask must match the original.
Copy approved PNGs from `build/dock-art/tiles/` to `assets/dock/alternates/`,
then run `./app.sh --universal` and `tools/check-icons.sh`.

To refresh the README comparison from the repository root, with awake tiles above asleep ones:

```sh
magick assets/dock/awake.png assets/dock/alternates/{twilight,grape,echo,fuzz,blood}.png \
  assets/dock/asleep.png assets/dock/alternates/{twilight,grape,echo,fuzz,blood}-asleep.png \
  -profile '/System/Library/ColorSync/Profiles/sRGB Profile.icc' -depth 8 -strip miff:- |
  magick montage miff:- -background none -tile 6x2 -geometry 160x160+0+0 -strip docs/icons.png
```
