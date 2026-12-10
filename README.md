<h1 align="center">icns Creator</h1>
<p align="center">A native macOS app that converts images to <code>.iconset</code> or <code>.icns</code> icon files.</p>
<!--p align="center">﹏﹏ ‿︵ ﹏﹏</p-->

<p align="center">・・・・・・・・・・ ༄ ・・・・・・・・・・</p> 

<p align="center">
Download the app from <a href="https://github.com/alptugan/icns-creator/releases/latest">Releases</a><br>
(Requires macOS 12.0+ · Native Liquid Glass on macOS 26 Tahoe / macOS 27).<br>
<strong style="color:#ff9900">⚠️ PLEASE FOLLOW "Installation" instructions ⚠️</strong>
</p>

<img src="assets/icns_creator_v4_cover.jpg" alt="icns Creator redesigned 2026 macOS Liquid Glass UI showing .iconset mode with the modern Colors popover and .icns mode with Apple Icon Grid and resolution selector, alongside the exported app icon." width="100%" height="auto" style="border-radius:15px;">

<p style="margin-top:20px" align="center">
<img src="./assets/logo.png" width="10%">
</p>



## DEMO & Instructions & QuickStart

icns Creator is a macOS application that allows you to easily create `.icns` files from any PNG, JPG, GIF, TIFF, or PSD image file. With this tool, you can quickly generate high-quality `.icns` files for macOS applications or export a complete `.iconset` bundle + combined `.icns` icon. Codesigning is a headache for me, and I do not want to pay for an app that I release as open-source. You can review the code if you have concerns about the app — or simply choose not to use the app 🖖🏻.

<p style="margin-top:30px" align="center">
<img src="assets/icns-creator-v4.gif" alt="Demo of icns Creator workflow: drag-and-drop PNG, Apple Icon Grid, modern Colors popover, .icns resolution selector, and exporting .iconset & .icns files." width="100%" style="border-radius:12px;">
</p>

<br/>
<p align="center"> ⁂ </p>

## Features

- Native 2026 macOS **Liquid Glass** interface with unified toolbar, Light & Dark Mode, and a collapsible trailing Inspector (`⌥⌘I`).
- Support for PNG, JPG, JPEG, GIF, TIFF, and PSD image formats via drag & drop or file browser (`⌘O`).
- Dual export workflows: `.iconset` bundle (10 PNGs + combined `.icns`) and individual `.icns` files across selectable sizes (`16×16` to `1024×1024`).
- Real-time preview options for Apple design standards: rounded squircle corners, subtle dual-layer shadow, and `824/1024` icon margin padding.
- Custom **Background Fill** with preset swatches (including Transparent), modern **Colors** popover (`Grid` / `Spectrum` / `Sliders`, Hex, Opacity, and saved swatches), and an in-app **Image Eyedropper**.
- Canvas **Backdrop** switcher (`Auto`, `Light`, `Dark`, `Checkerboard`) and toggleable **Apple Icon Grid** overlay (`⌘G`).
- Non-blocking background export with inline progress, status toast, and one-click **Reveal in Finder** (`⌘E` to export).

<br/>
<p align="center"> ⁂ </p>

## Installation
### Option 1. Allow via Privacy & Security (RECOMMENDED)
1. Download the latest release from the [Releases](https://github.com/alptugan/icns-creator/releases) page.
2. Unzip the archive and move `icns creator.app` to your `Applications` folder.
3. Double-click `icns creator.app` to launch it. macOS will block it the first time because it is not signed with an Apple Developer certificate.
4. Open `System Settings` → `Privacy & Security` → `Security`, scroll down to the blocked app notice, and click **Open Anyway**.
5. Confirm **Open** if prompted — you are ready to create icons!

*(Alternatively, you can clear the Gatekeeper quarantine flag on the app bundle via Terminal: `xattr -cr "/Applications/icns creator.app"`.)*

<br/>
<p align="center"> ⁂ </p>

### Option 2. Disable Gatekeeper Globally (Legacy macOS 14 and earlier)
> Note: Apple removed the `Anywhere` option from System Settings starting in macOS 15 Sequoia. Use Option 1 or Option 3 on macOS 15+.

1. Download the latest release from the [Releases](https://github.com/alptugan/icns-creator/releases) page.  
2. Move the unzipped `icns creator.app` file to your `Applications` folder. **DO NOT DOUBLE CLICK.**
3. **Disable Gatekeeper:** Open Terminal and run:
```shell
sudo spctl --master-disable
```
<p style="margin-bottom:20px" align="center">
    <img src="./assets/icns-install-tut-01.jpeg" width="80%">
</p>

Choose `Anywhere` under `System Settings` → `Privacy & Security` → `Security`.

4. Double-click `icns creator.app` and click **Open** when prompted.

<br/>
<p align="center"> ⁂ </p>

### Option 3 (For developers)
To build the app yourself or make modifications to the source code (Optional). If you prefer not to run precompiled unsigned apps, you can review the code and compile it directly in Xcode.

1. Install Xcode from the Mac App Store.
2. Download or clone the repository.
<p style="margin-bottom:20px" align="center">
    <img src="./assets/icns_dev_tut1.jpeg" width="80%">
</p>

3. Unzip the folder and double-click `icns creator.xcodeproj` to open it in Xcode.
<p style="margin-bottom:20px" align="center">
    <img src="./assets/icns_dev_tut2.jpeg" width="80%">
</p>

4. Hit `Run` (`⌘R`) to compile and launch the project.
<p style="margin-bottom:20px" align="center">
    <img src="./assets/icns_dev_tut3.jpeg" width="80%">
</p>

5. If everything builds cleanly, you can also locate the compiled app under Xcode's `Product` menu.
<p style="margin-bottom:20px" align="center">
    <img src="./assets/icns_dev_tut4.png" width="80%">
</p>

<br/>
<p align="center"> ⁂ </p>

## Usage for Designers & Developers

1. Prepare your image file in your preferred image editor, ensuring a minimum size of `1024×1024` pixels.
2. Save the image as a PNG (or JPG, GIF, TIFF, PSD) in a `1:1` aspect ratio for best results.
3. Open the `icns creator` application.
4. Drag & drop your image onto the canvas or click **Browse Files…** (`⌘O`).
5. Choose `.iconset` in the toolbar to export both a `<name>.iconset` folder (10 PNGs) and a combined `<name>.icns` icon, or choose `.icns` to export individual `.icns` files for selected sizes (`16×16` through `1024×1024`).
6. By default, **Rounded Corners**, **Subtle Shadow**, and **Apple Icon Padding** are enabled to match Apple design standards. Use **Background Fill** presets or the rainbow **Colors** popover to customize transparent image backgrounds, and toggle the **Apple Icon Grid** (`⌘G`) or canvas backdrop to inspect alignment.
7. Click **Export…** (`⌘E`) to choose any destination folder — once finished, an **Export Complete** toast appears with a **Reveal in Finder** button.

<br/>
<p align="center"> ⁂ </p>

## Contribution

Contributions to icns Creator are welcome! If you would like to contribute to the project, please follow these steps:

1. Fork the repository.
2. Create a new branch for your feature or bug fix.
3. Make your changes and commit them with descriptive commit messages.
4. Do not delete commented codes please 😉
5. Push your changes to your forked repository.
6. Open a pull request in the main repository, explaining your changes and their benefits.

<br/>
<p align="center"> ⁂ </p>

## Star History

[![Star History Chart](https://api.star-history.com/chart?repos=alptugan/icns-creator&type=date&legend=top-left&sealed_token=BnV53jHER-xerlG0mOpPjqxhbVe_a_pKvIFvGcS6swStib5QU8iXk6WmEknr6NvWJkpUISgJ1Bs7Ou1Yu0MBWFH4s5QePAWHB6xNi58QkdS_F5V7gurtzx_dvc99QbtlYaKL0UE5oweV6NdVAfrDYjc8PS-ywB48mSETm6Oe-E81MB41aegNZYLIq3d_)](https://www.star-history.com/?repos=alptugan%2Ficns-creator&type=date&legend=top-left)

<br/>
<p align="center"> ⁂ </p>

## License

icns Creator is released under the [MIT License](https://opensource.org/licenses/MIT). See the [LICENSE](https://github.com/alptugan/icns-creator/blob/main/LICENSE.md) file for more information.

<br/>
<p align="center"> ⁂ </p>

## Acknowledgements

- The icns Creator app was inspired by the need for a simple and efficient tool to create icns files for macOS applications. 

<br/>
<p align="center"> ⁂ </p>

## Contact

If you have any questions, suggestions, or feedback, please feel free to use Issues section.

<br/>
<p align="center"> ⁂ </p>

## To do 
- [x] ~~App release~~
- [x] ~~Make it compatible with min Mac OS 11.0~~
- [x] ~~Drag & drop design files onto the app window.~~
- [x] ~~Release major v2.~~
- [x] ~~Add feature to export icons with rounded-corners.~~ 
- [x] ~~Add feature to export icons with padding depending on Apple design standards.~~
- [x] ~~Add feature to export icons with shadow option.~~ 
- [x] ~~Set original icon~~
- [x] ~~Delete PNG file after creation of the individual .icns files~~
- [x] ~~Ask for destination to save files...~~
- [x] ~~Better UI to show switch toggle options~~
- [x] ~~Release major v3~~
- [x] ~~Improve documentation on compiling the project.~~
- [x] ~~Check the latest release on a Intel-based Mac (Rosetta Architecture may help to fix issues for Intel chip).~~
- [x] ~~Add preview for changed options~~
- [x] ~~Destination path dialog~~
- [x] ~~File name issue. When there is blank space in filename, the process fails. `code solid.svg` - failed. `code-solid.svg` - success.~~
- [x] ~~‼️ Fill the background with a color or a pattern.~~
- [ ] Quit app when clicked close button.
- [ ] ‼️ Lights around the app icon. Angle (Tahoe).
- [ ] ‼️ Set the size of the imported icon (Tahoe).
- [x] ~~‼️ Display the icon grid similar to icon designer (Tahoe).~~
- [ ] v4
    - [ ] Drag & drop folders or apps to edit their icns props on the fly for better UX. 
    - [ ] Set the icons using the app.
    - [ ] Return to original icon option.
    - [ ] Keep the original icon in the original app directory.
    - [ ] Update YouTube video tutorial.
- [ ] Optional: A workaround for testing, and permissions. Test the app on a fresh Mac.
- [x] ~~Optional: Distribute image conversion process into different CPU threads. It is a possible fix to avoid locking main thread during the icns creation process.~~
- [ ] Optional: Distrubute through Homebrew or any other package manager.
- [ ] Optional: Apple Codesign issues! (Will exist forever because of Apple's buggy developer registration process) 
- [ ] Optional: Set options for rounded corners: None, Rounded, Circular, Tahoe OS
