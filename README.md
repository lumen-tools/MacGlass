# MacGlass

RetroArch slang shaders over any Mac window or the whole desktop, in real time: CRT, scanlines, NTSC, handheld LCDs and more. It works for every game and emulator, not just inside RetroArch. MacGlass is an independent macOS app modelled on [ShaderGlass](https://github.com/mausimus/ShaderGlass) for Windows, built with Swift, Metal, ScreenCaptureKit and [librashader](https://github.com/SnowflakePowered/librashader).

**Comes with [Lola Retro](https://github.com/zoran123456/lola-retro)** – a CRT shader that simulates the whole analog chain (console video encoder → cable → TV decoder → electron beam → phosphor mask → glass), with ready-made presets for every classic system and TV. Built in and ready to use, next to Retro Crisis and the full RetroArch library.

**Also comes with CRT Vibe** – a CRT look for modern, high-resolution games (phosphor mask, glow and a gently curved screen that keep the game sharp), from the ReShade presets by Vilithos, ported to slang. Use it at Pixel Size x1.

> **Unofficial:** MacGlass is not ShaderGlass and is not affiliated with or endorsed by ShaderGlass or its author mausimus. Please report MacGlass problems only here, never to ShaderGlass.

## Download

Get `MacGlass-<version>.zip` from [Releases](https://github.com/lumen-tools/MacGlass/releases), unzip it and move `MacGlass.app` to Applications. The app runs on Apple Silicon and Intel Macs with macOS 13 Ventura or newer.

The app is not notarized. If macOS says it "is damaged" or "cannot be opened", remove the download quarantine once:

```bash
xattr -dr com.apple.quarantine /Applications/MacGlass.app
```

On first start, macOS asks for **Screen Recording** permission. Take your time: MacGlass shows a hint with a button to System Settings > Privacy & Security > Screen & System Audio Recording. Allow MacGlass there, then reopen it (or choose "Quit & Reopen" if macOS offers it); "Try Again" in the hint checks once more. MacGlass never asks repeatedly on its own. If MacGlass keeps showing the hint although it is switched on in that list (the entry belongs to an older, differently signed version), click **Reset Permission** in the hint, allow MacGlass when macOS asks and choose "Quit & Reopen". The same in Terminal:

```bash
tccutil reset ScreenCapture io.github.lumen-tools.MacGlass
```

## How it works

```
ScreenCaptureKit ─► preprocess (crop, Pixel Size, Bilinear Filter) ─► librashader (.slangp) ─► window / overlay
```

- **Glass** (Output > Mode): the MacGlass window shows the desktop *underneath it* with the shader applied. Move it over a game or emulator, or go fullscreen (⌃⇧G) and the whole display gets the shader. MacGlass' own windows are excluded from the capture, so there is no mirror feedback.
- **Glass on a window** (Input > Window): MacGlass covers the chosen window with the shaded image and follows it. The overlay is click-through, so you keep playing in the window below.
- **Clone**: the captured display, window, capture device or image is shown in MacGlass' own window.
- **Click-through** (Output > Window, or ⌃⇧T): clicks on the picture go to the app below and the window stays on top. The title bar and the window edges stay clickable, so you can still move, resize and close it (the red button quits MacGlass). The default is Solid. Fullscreen in Glass mode is always click-through.

## Shaders

Shader > Choose from Library... (⌘L) opens a browser with six top folders (as in ShaderGlass, imported shaders appear under **Imported**):

- **RetroArch:** the current [libretro slang-shaders](https://github.com/libretro/slang-shaders), including Mega Bezel. HDR shaders, test patterns and source-only folders are hidden.
- **Retro_Crisis:** the newest release of [Retro Crisis GDV-NTSC](https://github.com/RetroCrisis/Retro-Crisis-GDV-NTSC) (GPL-3).
- **Lola_Retro:** the [Lola Retro](https://github.com/zoran123456/lola-retro) presets by Zoki (MIT). Composite rainbow, dither blending, beam and phosphor mask – the whole CRT chain, not just scanlines.
  - **systems/curved** and **systems/flat:** one preset per system (NES, SNES, Mega Drive, PlayStation, N64, Saturn, Dreamcast, PS2, GameCube, Amiga, DOS PC, Arcade …) with the TV most people had for it. Start here.
  - **curved** and **flat:** the same by device (consumer TV on composite or SCART RGB, Trinitron, studio monitor, PC monitor, Amiga 1084S …).
  - **lite** and **super-lite:** the same presets, about two and three times as fast, for older Macs.
  - The HDR presets of Lola Retro are not included: they write HDR10 themselves, and MacGlass outputs SDR, so they would look grey and flat.
- **CRT_Vibe:** the **CRT Vibe** presets by [Vilithos](https://www.youtube.com/watch?v=ImigqkNQC98), made for ReShade and ported to slang for MacGlass, WinGlass and DeckGlass (repo folder `crt-vibe/`). A CRT look for **modern games**: crt-royale's phosphor mask, halation and bloom, a gently curved screen, sharpening and soft glow – the game stays sharp and keeps its colors.
  - Set **Pixel Size** to **x1** (without Adjust for Retina Scale): the presets work on the full picture, the mask is drawn on the screen's own pixels.
  - **grille**, **slots** and **shadow** are the three mask types (aperture grille, slot mask, shadow mask); **3d-modern**, **3d-retro**, **2d-modern** and **pixelart** say which kind of game a preset is tuned for; **notexture-any-game** fits any game.
  - Three effects of the originals could not be shipped because of their licenses (AmbientLight, dh_undither, KNN Denoise); CRT Vibe uses own replacements that were matched to them. Compared pixel by pixel with the original ReShade presets, the port differs on average by less than half a step of 255. Details in `crt-vibe/README.md`.
- **Extras:** presets that come with MacGlass:
  - **FakeHDR:** a slang port of FakeHDR from [SweetFX](https://github.com/CeeJayDK/SweetFX) by CeeJay.dk (MIT). It mimics an HDR look – more depth and local contrast – without a depth buffer, for any game or app. It works at full resolution: set **Pixel Size** to **x1**. Sliders: Power, Radius 1, Radius 2 (stronger and brighter).
  - **MotionBlur:** a slang port of Motion Blur from [CShade](https://github.com/papadanku/cshade) by papadanku (BSD-3-Clause). It makes 30 or 60 fps look smoother without adding frames: it estimates the motion between two frames (optical flow) and blurs moving parts along their motion, like the exposure of a film camera. Best for camera pans in 3D games; set **Pixel Size** to **x1**. Sliders: intensity (0.5 = film camera), direction, optical flow level (higher = smoother), temporal smoothing, keep static areas sharp, and debug views of the motion.
    - Added for MacGlass, WinGlass and DeckGlass: HUD and text that do not move stay sharp, and a frame that arrives twice (game at 30 fps, screen at 60 Hz) keeps the blur instead of flickering. Small HUD boxes can still show slight ghosting at their edges.
- **Imported:** shaders imported in this session, as in ShaderGlass. Shader > Import custom... loads a `.slangp` or `.slang` from where it is; nothing is copied. Shader > Recent imports remembers the last 20 imports (entries that can no longer be loaded are removed), and profiles store the path. To get rid of an imported shader, just stop using it or delete the file yourself.

Presets that point to RetroArch's shader folder (`shaders_slang/...`), such as presets saved in RetroArch or by Retro Crisis, find those files in the bundled libretro shaders automatically. Windows paths and letter case are handled too.

Shader > Parameters... (⌘K) shows all sliders of the preset. Changes apply immediately and are kept until you choose another preset. Profiles store them.

## Menus

The menus follow ShaderGlass:

| Menu | Items |
| --- | --- |
| Processing | Start, Stop, Pause/Unpause, Global Hotkeys, Toggle Menu, Remember Position, Keep Mac Awake, **Bilinear Filter**, GPU, Renderer, FPS, Advanced (Max Capture Rate), Load / Save / Recent profiles, Set as / Remove default profile |
| Input | Desktop (displays, Lock Current Area), Window, Device, File..., Pixel Size (incl. Adjust for Retina Scale), Crop..., Capture Cursor |
| Output | Mode (Glass / Clone), Window (Solid / Click-through), Flip, Scale (Free, 25%–1000%, Retain), Aspect Ratio Correction, Orientation, Fullscreen, Take Snapshot... |
| Shader | Choose from Library..., Next (n), Random (r), Active, Import custom..., Recent imports, Parameters... |

Single-key shortcuts while the MacGlass window has focus: **n** next shader, **r** random shader, **p** / **o** next / previous pixel size, **space** pause.
Global hotkeys (Processing > Global Hotkeys, changeable): ⌃⇧G Fullscreen, ⌃⇧S Screenshot (saved to Pictures), ⌃⇧T Click-through.

### Pixel Size and Bilinear Filter

**Pixel Size** sets how many captured pixels make up one pixel of the shader input. For example, a game shown at 3× needs x3. Besides the preset sizes, **Custom...** takes any value from 1 to 30 with up to two decimals (e.g. 4.65). With **Adjust for Retina Scale**, the size counts in points instead of pixels.

**Bilinear Filter** (Processing): at Pixel Size x1 the picture is passed through unchanged. When the captured image is scaled down to the shader input, MacGlass averages the whole area ("footprint") of each source pixel instead of reading a single point. It does this with n × n bilinear taps, where n = 2…8 depending on the scale. On a picture the emulator scaled up without filtering, this gives the same result as "bilinear filtering in the emulator" and removes the mosaic pattern at non-integer pixel sizes. The shader chain itself is unchanged.

## Limitations

- Capture devices and image files work in Clone mode; Glass applies to the desktop or windows.
- Window capture records the whole window including its title bar; use Input > Crop... to cut it off.
- Heavy presets (e.g. crt-royale, Mega Bezel) cost a lot of GPU time, and loading a big preset pauses the output for a moment while it compiles.
- A few presets do not work in librashader (see its [list of broken shaders](https://github.com/SnowflakePowered/librashader/blob/master/BROKEN_SHADERS.md)). The error is shown when you choose them.

## Building

On a Mac with Xcode (Swift 5.9+), Rust (`rustup`) and the GitHub CLI:

```bash
scripts/build-librashader.sh   # librashader from the tag in LIBRASHADER_VERSION (universal dylib)
scripts/fetch-shaders.sh       # libretro slang-shaders + newest Retro Crisis release
scripts/make-app.sh            # build/MacGlass.app
build/MacGlass.app/Contents/MacOS/MacGlass --selftest build/selftest
```

The C headers in `Sources/LibraBridge/vendor` are those of the same librashader release, and the build checks this. librashader is loaded at runtime through `librashader_ld.h`.

GitHub Actions (`.github/workflows/build.yml`) builds and tests every push on a macOS runner. Raising `VERSION` on `main` (together with `release-notes/<version>.md`) publishes "Version <version>" with `MacGlass-<version>.zip`.

## Credits

- [ShaderGlass](https://github.com/mausimus/ShaderGlass) by mausimus (GPL-3.0): the original for Windows. MacGlass follows its menus and options; the option tables and parts of the processing logic are derived from ShaderGlass, Copyright (C) 2021-2025 mausimus.
- [librashader](https://github.com/SnowflakePowered/librashader) by Ronny Chan (MPL-2.0 / GPL-3.0): shader runtime.
- [librashader C headers](https://github.com/SnowflakePowered/librashader) (MIT), in `Sources/LibraBridge/vendor`.
- [libretro slang-shaders](https://github.com/libretro/slang-shaders): the bundled RetroArch shaders, licensed by their respective authors (see each file).
- [Retro Crisis GDV-NTSC](https://github.com/RetroCrisis/Retro-Crisis-GDV-NTSC) (GPL-3.0): the bundled Retro Crisis presets.
- [Lola Retro](https://github.com/zoran123456/lola-retro) by Zoki (MIT): the bundled Lola Retro presets (without the HDR presets); license in the app's Licenses folder.
- **CRT Vibe** presets by **Vilithos** (<https://www.youtube.com/watch?v=ImigqkNQC98>), ported to slang (unofficial, not affiliated with him). The port contains crt-royale-reshade by Alex Gunter / crt-royale by TroggleMonkey (GPL-2.0-or-later), LumaSharpen from SweetFX by CeeJay.dk (MIT), Dither and NeoBloom from FXShaders by Lucas Melo (MIT), Deband by Niklas Haas / JPulowski (MIT), Bessel_Bloom from Insane-Shaders by Lord of Lunacy (CC0) with parts of Kino/Bloom by Keijiro Takahashi (MIT), and own code (MIT); licenses in the app's Licenses folder (`CRT-Vibe-*`).
- **MotionBlur** (Extras): from [CShade](https://github.com/papadanku/cshade) by papadanku, BSD-3-Clause, with a box downsample by Imagination Technologies (MIT) (`extras/LICENSE-CShade.txt`, also in the app's Licenses folder). Ported to slang for MacGlass, WinGlass and DeckGlass.
- **FakeHDR** (Extras): from [SweetFX](https://github.com/CeeJayDK/SweetFX) by Christian Cann Schuldt Jensen ~ CeeJay.dk, MIT license (`extras/LICENSE-SweetFX.txt`, also in the app's Licenses folder). Ported to slang for MacGlass.
- [DeckGlass](https://github.com/lumen-tools/DeckGlass) and [RetroVisor](https://github.com/dirkwhoffmann/RetroVisor) for ideas on the shader browser, path resolution and capture.

Not affiliated with ShaderGlass, libretro, RetroArch, Retro Crisis, Lola Retro, Vilithos (CRT Vibe), SweetFX or CShade. MacGlass was developed with the help of Claude (AI).

## License

GPL-3.0 (see `LICENSE`). The bundled librashader is used under GPL-3.0. Licenses of the bundled components are in `MacGlass.app/Contents/Resources/Licenses`.
