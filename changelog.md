# Changelog

All notable changes to **icns creator** are documented in this file.

---

## [[4.1.3]](https://github.com/alptugan/icns-creator/releases/tag/v4.1.3) — 2026-12-11

- **Open & Save Location Preferences:** Added a **Locations** section in Preferences with separate **Remember Last Open Location** and **Remember Last Save Location** toggles (so opening and exporting never interfere with each other), plus configurable **Default Open Location** and **Default Save Location** folder pickers when remembering is disabled—persisting cleanly across launches under App Sandbox.
- **Calibrated Apple Icon Padding:** Updated Apple Icon Padding across preview, Apple Icon Grid, and export to match measured macOS system icon proportions at every resolution (`16→14`, `32→26`, `48→40`, `64→52`, `128→104`, `256→206`, `512→412`, `1024→824`) and fixed a symlink badge on Safari in Dock Preview so previewed icons match neighboring Apple icons cleanly.
- **Transparent Icon Export Fix:** Fixed an issue where exporting with **Background Fill** set to **Transparent** (or semi-transparent) while **Subtle Shadow** was enabled painted a solid black background behind the icon; shadows now cast cleanly from the icon's actual alpha silhouette while preserving full transparency.
- **Desktop Wallpaper & Dock Preview:** Added a live **Wallpaper** canvas backdrop (async downsampled from your active desktop wallpaper with gradient fallback), an interactive **Dock Preview** mode (`⌥⌘D`) showing your icon inside a Liquid Glass macOS Dock alongside native system apps, and a one-click `1×` button on the preview bar scaling to your Mac's actual Finder Desktop icon size (`com.apple.finder`, or live Dock size in Dock mode) paired with the slider/numeric/stepper popover.
- **Image Scale Control:** Added live image scaling (`0.25×`–`2.00×`, default `1.00×`) in the Inspector Appearance section with a smooth slider, exact numeric input, `0.05×` stepper, and one-click reset, mirrored accurately across canvas preview, Image Eyedropper, and exported icons.
- **Native Save Panel & Overwrite Confirmation:** Replaced the custom export dialog with macOS's native `NSSavePanel` (`Save As:` + `Tags:`), defaulting to `icon-<imported-name>` with built-in overwrite confirmation—saving single-resolution `.icns` files directly and organizing multi-file exports (`.iconset` + `.icns` or multiple sizes) into a named folder under App Sandbox.
- **Preferences Window:** Added **Preferences…** (`⌘,`) under the **icns creator** menu with toggles for **Remember User Settings**, **Reveal in Finder After Export** (selecting all generated icon files in Finder), and **Automatically Check for Updates**, alongside a one-click **Reset** for default workspace settings.
- **Redesigned About Window:** Built a native 2026 Liquid Glass About panel displaying dynamic app version/build, release/build date, CPU architecture (`Apple Silicon` / `Intel`), macOS version, live GitHub update status, offline MIT License sheet, quick links, and one-click diagnostics copy.
- **Persistent Settings:** Automatically saves appearance toggles, background fill & custom swatches, export mode, `.icns` resolution selections, canvas backdrop, icon grid/inspector visibility, and last export destination across app launches, with **Reset Settings to Defaults** in the app menu.
- **Inspector & Toolbar Polish:** Replaced the lazy-mounted inspector transition with a smooth keep-alive sliding column (fixing the opening animation jump), centered the `.iconset | .icns` toolbar switcher cleanly with the right pane without overlapping the app title, and suppressed unintended automatic button focus rings.
- **Clean Empty State & Consistent Titlebar:** Hides and disables the trailing Inspector, Inspector toolbar toggle, and `.iconset | .icns` mode switcher when no image is loaded, while keeping a consistent titlebar appearance and full-width bottom separator line across empty, open, and collapsed states.
- **Halo-Free Icon Rendering:** Eliminated subtle white or background-color edge fringes around opaque imported icons in both live canvas previews and exported PNG/`.icns` assets.

---

## [[4.0.1]](https://github.com/alptugan/icns-creator/releases/tag/v4.0.1) — 2026-12-10

- **Redesigned macOS UI:** Fresh 2026 Liquid Glass design with a unified toolbar, Light & Dark Mode support, and a collapsible trailing Inspector (`⌥⌘I`).
- **Modern Color Picker:** Added the Colors popover (`Grid`, `Spectrum`, `Sliders`, Hex, Opacity, and saved swatches) plus a built-in Image Eyedropper.
- **Icon Grid & Backdrops:** Added toggleable Apple Icon Grid overlay (`⌘G`) and canvas backdrop switcher (`Auto`, `Light`, `Dark`, `Checkerboard`).
- **Update Checker:** Added automatic GitHub Releases update checks on launch and manual **Check for Updates…** in the app menu.
- **Background Exports & Toast:** Runs icon rendering off the main thread without freezing the UI, with a status toast and **Reveal in Finder** (`⌘E`).
- **Quit on Close & Deployment Target:** Closing the app window now terminates the app cleanly; updated minimum deployment target to macOS 12.0+.

---

## [[3.7.1]](https://github.com/alptugan/icns-creator/releases/tag/v3.7.1) — 2025-11-21

- Compatibility patch for macOS Tahoe and macOS Sequoia.
- Updated Gatekeeper installation instructions in documentation.

---

## [[3.7]](https://github.com/alptugan/icns-creator/releases/tag/v3.7) — 2025-11-20

- Added background color fill option for transparent images ([#11](https://github.com/alptugan/icns-creator/issues/11)), defaulting to white or the selected color.
- General code optimization.

---

## [[3.6.4]](https://github.com/alptugan/icns-creator/releases/tag/v3.6.4) — 2025-11-05

- Compatibility patch for macOS Tahoe.

---

## [[3.6.3]](https://github.com/alptugan/icns-creator/releases/tag/v3.6.3) — 2025-09-15

- Rebuilt and deployed on macOS Sequoia to resolve OS version compatibility issues.

---

## [[3.6.2]](https://github.com/alptugan/icns-creator/releases/tag/v3.6.2) — 2025-04-11

- Fixed `.icns` generation for filenames containing spaces ([#10](https://github.com/alptugan/icns-creator/issues/10)).
- Replaced `generateCombinedIcns()` with a safer implementation and updated `runShellCommand2()`.
- Fixed rounded-corner icon preview rendering.

---

## [[3.6]](https://github.com/alptugan/icns-creator/releases/tag/v3.6) — 2025-02-27

- Added destination folder selection dialog.
- Updated icon preview dynamically according to toggle option selections.
- macOS 15 compatibility build with code cleanup and optimization.

---

## [[3.5.3]](https://github.com/alptugan/icns-creator/releases/tag/v3.5.3) — 2024-09-20

- Intel / Rosetta architecture compatibility build and updated installation documentation.

---

## [[3.4]](https://github.com/alptugan/icns-creator/releases/tag/v3.4) — 2024-09-09

- Cleared `scaleFactor` compiler/runtime warnings.
- Applied App Sandbox compatibility fixes.

---

## [[3.3]](https://github.com/alptugan/icns-creator/releases/tag/v3.3) — 2024-09-08

- Added Apple icon design standard options: rounded corners, subtle shadow, and margin padding.
- Improved `sips` command execution and fixed UI layout positioning issues.
- Updated application icon.

---

## [[2.1]](https://github.com/alptugan/icns-creator/releases/tag/v2.1) — 2024-05-11

- Automatically sets `72` or `144` DPI in `sips` according to each `.icns` resolution.
- Added support for exporting standalone `64×64` and `1024×1024` `.icns` files.

---

## [[2.0]](https://github.com/alptugan/icns-creator/releases/tag/v2.0) — 2024-02-10

- Added tabbed UI to switch between generating a `.iconset` bundle and individual `.icns` files.
- Fixed `.iconset` file naming convention required by macOS `iconutil`.
- Improved underlying shell scripts so existing folders and files are not overwritten.

---

## [[1.5]](https://github.com/alptugan/icns-creator/releases/tag/v1.5) — 2024-02-09

- Combined multi-resolution `.icns` export via `iconutil` and added `64×64` and `1024×1024` resolutions (contributed by `@peterwooley`).
- Updated app icon to align with standard macOS squircle proportions.

---

## [[1.4]](https://github.com/alptugan/icns-creator/releases/tag/v1.4) — 2023-10-12

- Fixed an application crash when loading images via drag & drop.

---

## [[1.3]](https://github.com/alptugan/icns-creator/releases/tag/v1.3) — 2023-08-27

- Added drag & drop image loading.
- Improved UI animations, OS compatibility checks, and code structure.

---

## [[1.1]](https://github.com/alptugan/icns-creator/releases/tag/v1.1) — 2023-08-20

- Added backwards compatibility for older macOS versions (`10.13+` / `11+`).

---

## [[1.0]](https://github.com/alptugan/icns-creator/releases/tag/v1.0) — 2023-08-20

- Initial release of **icns creator**.
