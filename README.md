# Snapshot

A lightweight macOS menu bar app for capturing, annotating, pinning and recording parts of your screen.

Press a hotkey, drag over the area you want, mark it up, and copy it, save it, pin it to your screen, or record it as a video.

## Features

- **Region capture** – freeze the screen, drag to select, then move or resize the selection with handles. Works across multiple displays and captures at full Retina resolution.
- **Size and position readout** – the caption above the selection shows its size and where its top-left corner is (for example `800 × 600 at 120, 340`, in points from the display's top-left), so you can describe or reproduce an area exactly.
- **Keyboard nudging** – with a selection in place, the arrow keys move it 1 point at a time (hold ⇧ for 10), taking your annotations with it. Hold ⌥ with the arrows to resize it instead: → and ↓ grow, ← and ↑ shrink, with the top-left corner fixed.
- **Edge snapping** – while you drag, resize or move a selection, its edges snap to nearby window and screen edges, with a pink guide line showing what it locked to. Hold **⌘** to turn snapping off.
- **Loupe** – hold **⌥** while selecting or resizing to magnify the pixels around the cursor, with a crosshair on the exact pixel and its coordinates, so you can place an edge precisely.
- **Annotations** – shapes (rectangle, rounded rectangle, oval, diamond, triangle: hold the shape button to switch), arrows, freehand pen, a translucent highlighter, numbered step markers and text, with a color picker, a line-width button (thin, medium, thick) and undo. Hold **⇧** while dragging to draw a square or circle, or to snap an arrow to 45°. **Pixelate** hides sensitive information (passwords, emails, names) under coarse blocks. The pixelated content is not recoverable in the saved image.
- **Copy or save** – copy to the clipboard in one keystroke, or save a PNG to your chosen folder. Copying doesn't save a file unless you tick **Also save a file when copying a capture** in Settings.
- **Recent captures** – the last 5 images you copied, saved, pinned or grabbed (area, window or full screen) are listed in the menu bar under **Recent Captures**, each with a thumbnail. Copy it again, pin it, save it to your folder, or remove it. History is stored privately in `~/Library/Application Support/Snapshot/History` (only you can read it), works even for captures you only copied, and can be cleared from the menu or turned off in Settings.
- **Pin to screen** – float a capture above your other windows. Drag to move, scroll to resize, change opacity from the right-click menu, and double-click to dismiss.
- **Screen recording** – record the selected area to an H.264 `.mov`, with the recorded region left clear and everything around it dimmed. A floating control bar beside the area gives you a timer, pause/resume, microphone mute, discard and stop.
- **Window capture** – hover to highlight a window and click to capture it on its own, even if other windows cover part of it. It keeps the window's rounded corners and, optionally, its drop shadow (a Settings checkbox), and goes to the clipboard and your save folder.
- **Full-screen capture** – grab the whole display from the menu.
- **Delayed capture** – from the menu bar, **Capture After Delay** waits 3 or 5 seconds (with a countdown in the menu bar) before capturing an area or the full screen, so you can open a menu or hover state first.
- **Record Video from the menu** – **Record Video** and **Record Video After Delay** (3 or 5 seconds) open the area selector in video mode. Adjust the area, then press Return or the record button; the usual toolbar stays available.
- **Copy text from screen** – drag over any text (an image, a video, a PDF you can't select) and the recognised text goes on the clipboard. Runs on-device with Apple's Vision framework.
- **Settings** – choose where screenshots and recordings are saved, rebind the global shortcuts, and open Snapshot at login.

## Requirements

- macOS 15 or later
- Xcode (or a Swift 6 toolchain) with the macOS 15 SDK

## Build and run

```sh
./build.sh
open ~/Applications/Snapshot.app
```

The build script runs `swift build -c release`, assembles `build/Snapshot.app`, installs a copy to `~/Applications/Snapshot.app` (so Spotlight and Raycast can launch it), and signs it with a stable identity so macOS keeps its permissions between rebuilds.

Run the tests with:

```sh
swift test
```

To start Snapshot at login, tick **Open Snapshot at login** in Settings. If macOS asks, approve it under **System Settings → General → Login Items**.

### Permissions

The first time you capture, macOS asks for **Screen Recording** access. The first recording also asks for **Microphone** access; decline it to record without audio. Enable Snapshot under **System Settings → Privacy & Security → Screen Recording**, then quit and reopen the app.

## Sharing Snapshot

```sh
./package.sh 1.0
```

This builds a universal (Apple Silicon and Intel) app and writes `dist/Snapshot-1.0.dmg` and `dist/Snapshot-1.0.zip`.

The app is signed ad-hoc, not with an Apple Developer ID, and isn't notarized. The first time someone opens it, macOS Gatekeeper will block it. They can either:

- Control-click (right-click) **Snapshot** and choose **Open**, then **Open** again, or
- go to **System Settings → Privacy & Security** and click **Open Anyway**, or
- run `xattr -dr com.apple.quarantine /Applications/Snapshot.app`.

They then grant Screen Recording as described under Permissions. To remove the Gatekeeper warning, sign with a Developer ID certificate and notarize (needs a paid Apple Developer Program membership).

## Usage

| Action | Shortcut |
| --- | --- |
| Start a capture | `⌥⇧A` (configurable) |
| Capture a window | `⌥⇧W` (configurable) |
| Capture the full screen (asks which display if you have several) | `⌥⇧F` (configurable) |
| Copy text from screen | `⌥⇧T` (configurable) |
| Copy selection | `Return` or `⌘C` |
| Save selection | `⌘S` |
| Pin selection | `⌘P` |
| Record selection | `⌘R` |
| Copy text in selection | `⌘T` |
| Magnify around the cursor | hold `⌥` |
| Nudge the selection | arrow keys (`⇧` for 10 points) |
| Resize the selection | `⌥` + arrow keys (`⇧` for 10 points) |
| Undo annotation | `⌘Z` |
| Cancel | `Esc` |
| Stop recording | Stop button on the control bar, or press the capture hotkey |

The same actions are available from the toolbar that appears beside your selection, and from the menu bar icon. Open **Settings…** from the menu to change the save folder and the global shortcuts.

While recording, macOS shows its own "Stop Sharing" control in the menu bar. Snapshot saves the video correctly whichever stop control you use.

## Project layout

Snapshot is a Swift package with one executable target and a test target. Code is grouped by feature, one type (or a small family of related types) per file.

```
Package.swift
build.sh                         Builds, bundles, signs and installs Snapshot.app
Sources/Snapshot/
  main.swift                     Entry point
  App/
    AppDelegate.swift            Launch-time wiring only
    MenuBarController.swift      Status item, menu, delay countdown, recording indicator
    MenuBarController+History.swift  Recent Captures submenu
  Capture/
    CaptureController.swift      Owns the overlay windows; carries out copy/save/pin/record requests
    CaptureView.swift            Overlay state, drawing, mouse and keyboard
    CaptureView+Text.swift       Text annotation editing
    CaptureView+Toolbar.swift    Floating toolbar and tool/colour/undo actions
    CaptureView+Loupe.swift      Shows the loupe while ⌥ is held
    CaptureView+Nudge.swift      Arrow-key move and resize of the selection
    Loupe/                       LoupeGeometry (pure, tested) and LoupeView
    CaptureView+Actions.swift    Rendering the selection and the copy/save/pin/record actions
    CaptureViewDelegate.swift    What the overlay asks of the app (keeps the view free of side effects)
    SelectionGeometry.swift      Pure geometry: handles, resize, move, toolbar placement
    SelectionReadout.swift       Size-and-position caption text and placement
    Annotations/
      Annotation.swift           Annotation model and colour palette
      AnnotationTool.swift       ToolSpec and the tool registry (toolbar order)
      Pixelator.swift            Pure pixelation of an image region
      Tools/                     One file per tool (shapes, arrow, pen, highlighter, pixelate, step, text)
    ScreenGrabber.swift          screencapture wrapper
    OverlayWindow.swift
  Pin/                           Floating pinned screenshots
  Recording/
    Recorder.swift               ScreenCaptureKit session and AVAssetWriter output
    RecordingBar.swift           Floating timer/pause/mic/stop bar
    RecordingFrame.swift         Dimmed overlay that outlines the recorded area
  Hotkeys/
    HotKey.swift                 Shortcut model and the list of bindable actions
    HotKeys.swift                Carbon registration and persistence
    HotKeyField.swift            Shortcut recorder button used in Settings
  Settings/SettingsController.swift
  Text/TextRecognizer.swift      Vision OCR and copy-to-clipboard
  History/CaptureHistory.swift   Last-N capture store (pure, tested) behind Recent Captures
  Window/
    WindowInfo.swift             Window-server list, parsing and hit-testing (pure, tested)
    WindowPickerView.swift       Overlay that highlights and picks a window
  Support/                       Output (save folder, file names), Preferences, Pasteboard, LaunchAtLogin, hint banner, TipButton (tooltips that show over the overlay), permission check, HUD container
Tests/SnapshotTests/             swift-testing suites for the pure logic
```

### Conventions

- **Dependencies point inward.** Views (`CaptureView`, `PinView`) don't call the recorder, the save folder or the clipboard directly. They tell a delegate or callback what the user asked for, and the controller decides what happens. `HotKeys` reports a `HotKeyAction`; `AppDelegate` decides what each one does.
- **Put logic in pure types.** Anything that can be computed from values (geometry, shortcut formatting, file naming) lives in a type with no views or global state, with tests in `Tests/SnapshotTests`. Keep views thin.
- **A drawing tool is one file.** Add a `ToolSpec` in `Capture/Annotations/Tools/`, a `Tool` case, and one line in `AnnotationTools.all`. The toolbar and mouse handling are driven by the registry.
- **Tooltips on overlay controls use `TipButton`.** macOS draws native tooltips well below the capture overlay and recording bar, so they never show there. Use `TipButton` and set `tip` instead of `toolTip`.
- **One feature, one folder.** A new capability (OCR, GIF export, a new annotation tool) gets its own file or folder and a single hook where it plugs in, rather than another branch in an existing type.
- **Run `swift test` and `./build.sh` before committing.** UI behaviour (overlay, recording) still needs a manual check.
