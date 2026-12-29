# Recording indicators on macOS

## Recommendation for Morcego

Keep `REC` in the system badge. [AppKit] accepts a short string on an app's
Dock tile, including one with a custom view. [macOS controls the badge's
appearance][badgeLabel]. Morcego sets the string in
[`morcego_dock_show`](../native/dock_macos.m) independently of the pose.
That distinction matters on Blood, whose red LED already means power.

Show the label at the upper right in previews, as seen on [Mail's Dock icon].
That placement is an approximation. AppKit provides no corner setting.
Keep the recording controls and elapsed time visible in Morcego itself:
Apple's [notification guidance] reserves count badges for unread items and
discourages relying on a badge alone.

## Dock icons

- **Anarlog 1.4.35** draws a **bottom-right** red circle with a white rim
  and white centre. Its diameter is 33% of the icon width, inset 2% from
  the right and bottom edges. [Capture events] toggle the [overlay].
  The [later Mac implementation] explicitly names the corner. The author
  describes the [preview] as a simulation and reports no live Dock test.
- **Eavesy 0.27.1** uses a single `●` (U+25CF) as the [Dock badge label]
  while recording the microphone or screen, then clears it. The code
  specifies no corner.
- **Rogue Amoeba** documented a recording badge in [Audio Hijack Pro 2.6.2]
  (2005) and an illuminated Dock icon in [Piezo 1.0.2] (2011). Neither
  release note specifies a corner or lettering. These are historical examples.

## Menu bar, tray and in-app indicators

[QuickTime Player] puts its Stop Recording button in the menu bar during
screen recording. OBS Studio shows a [red dot] and [recording time] in its
window’s status bar and changes the [Mac tray icon] on resume. None of
these controls establishes Dock placement.

[AppKit]: https://developer.apple.com/documentation/appkit/nsdocktile
[badgeLabel]: https://developer.apple.com/documentation/appkit/nsdocktile/badgelabel
[Mail's Dock icon]: https://macmost.com/how-to-customize-your-mac-mail-dock-badge-number.html
[notification guidance]: https://developer.apple.com/design/human-interface-guidelines/notifications#Badging
[Capture events]: https://github.com/fastrepl/anarlog/blob/desktop_v1.4.35/apps/desktop/src/store/zustand/listener/general-live.ts#L314-L400
[overlay]: https://github.com/fastrepl/anarlog/blob/desktop_v1.4.35/plugins/icon/src/overlay.rs#L56-L115
[later Mac implementation]: https://github.com/fastrepl/anarlog/blob/e760f9aabc25e183689424854ac5f54b41b20fba/apps/desktop-gpui/src/platform/dock.rs#L126-L156
[preview]: https://github.com/fastrepl/anarlog/pull/8513
[Dock badge label]: https://github.com/williamrogersdev/eavesy/blob/desktop-v0.27.1/desktop/src-tauri/src/tray.rs#L275-L312
[Audio Hijack Pro 2.6.2]: https://rogueamoeba.com/audiohijack/releasenotes.php#2.6.2
[Piezo 1.0.2]: https://rogueamoeba.com/piezo/releasenotes.php#1.0.2
[QuickTime Player]: https://support.apple.com/guide/quicktime-player/record-your-screen-qtp97b08e666/mac
[red dot]: https://github.com/obsproject/obs-studio/blob/1aa92f2402ef4ef79c867e412a57ddc2f344e276/frontend/forms/images/recording-active.svg?plain=1
[recording time]: https://github.com/obsproject/obs-studio/blob/1aa92f2402ef4ef79c867e412a57ddc2f344e276/frontend/widgets/OBSBasicStatusBar.cpp#L21-L85
[Mac tray icon]: https://github.com/obsproject/obs-studio/blob/1aa92f2402ef4ef79c867e412a57ddc2f344e276/frontend/widgets/OBSBasic_Recording.cpp#L340-L356
