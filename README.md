# Project Eden

A little world, always alive.

Project Eden is a native macOS app that lives behind your desktop icons. It runs a small bioluminescent ecosystem: gliders, hunters, and bloomers drift, feed, reproduce, and occasionally mutate while you use the Mac normally. Nothing is prerecorded. The simulation owns the world, and the screen only shows its current state.

There is no Dock icon and no account. Open the ring in the menu bar when you want to look closer.

## What you see

This is the live wallpaper window, captured from a running copy of Eden. It sits behind the desktop icons. The picture is the simulation at that moment, not a drawing made for the page: a dark sea, and a crowd of glowing organisms gathered in the lower half.

![Eden's living wallpaper: glowing organisms on a dark sea](docs/images/ecosystem.jpg)

The ring at the left of the status icons is Eden. Click it for pause, food, mutation, speed, cursor avoidance, and music.

![The menu bar, with Eden's ring at the left of the status icons](docs/images/menubar.png)

## Run it

You need macOS 14.2 or later and Xcode (this project was built with Xcode 27 on macOS 27). There are no third-party packages. The app only listens to system audio when **Follow the music** is on, and it does not send that audio anywhere.

```bash
swift test
./scripts/build-app.sh
open build/ProjectEden.app
```

`swift test` checks the simulation and save format. `scripts/build-app.sh` builds a release binary, wraps it in `build/ProjectEden.app`, and ad-hoc signs it. The deployment target is macOS 14.2.

The app is a menu-bar agent. After launch, use the ring icon at the top of the screen. Quit from **Quit Eden** in that menu, or:

```bash
osascript -e 'quit app id "com.projecteden.Eden"'
```

## The world

Three species share one dark seascape. They are different in shape and behavior, not only in color.

- **Gliders** are small and quick. They hunt nutrients and slip away from hunters.
- **Hunters** move more deliberately. They eat nutrients and sometimes catch a glider. They leave bloomers alone, so the world does not get wiped out.
- **Bloomers** are larger and slower. They shed a little food and help keep the water from going empty.

Organisms spend energy to live, gain it by feeding, and divide when they have enough. Children inherit most of a parent's traits. A mutation changes one trait, not the whole genome. The population is capped near 220, nutrients near 280. If the world gets too thin, a short recovery bloom brings a few creatures back and writes a note in the panel.

The view is calm on purpose: a navy field, soft glow, short trails, and brief flashes for birth, feeding, death, and mutation. Low-power mode drops rendering to about 12 frames per second and turns trails off.

## Controls

The menu and the **Eden Controls** panel do the same work.

| Action | What it does |
| --- | --- |
| Pause / Resume | Freezes simulation time. The picture stays. |
| Drop Food | Adds a small cluster of nutrients, not a flood. |
| Trigger Mutation | Mutates a few living organisms and raises the mutation chance for a short while. |
| Speed | 0.5×, 1×, or 2×. |
| Avoid the cursor | While the pointer is moving over the desktop, nearby creatures steer away. Clicks still pass through. |
| Follow the music | Listens for a beat in system audio and pulses the current and the creatures with it. Off means Eden does not listen. Audio is not saved. |
| Low power | Less rendering and simulation work. |
| Specimen | Pick a living organism and read its age, energy, traits, generation, and lineage. |
| Reset World | Asks first, keeps a backup, then starts a new world. |
| Save Now | Writes the world immediately. |
| Launch at login | Registers the app with macOS. The system may ask you to approve it. |

The desktop window does not take clicks. Finder icons, menus, and normal windows stay usable. Eden is drawn on the primary display only.

## The same world after quit

Eden saves to:

```text
~/Library/Application Support/ProjectEden/ecosystem.json
```

The file is pretty-printed JSON with `schemaVersion` 1. It stores organisms, genomes, nutrients, world age, and the random-number state. Saves run about every 20 seconds, after the actions above, when the display sleeps, and on quit. Sleep does not fast-forward the hours the Mac was asleep. The world resumes from the last snapshot.

Related files in that folder:

- `ecosystem.backup.json`, written before a reset
- `ecosystem.corrupt.json`, the previous file if it could not be read
- `placement.txt`, which desktop layer Eden actually got

A broken or future save does not crash the app. Eden starts a new world and tells you in the panel.

## How it sits on the desktop

The wallpaper is a borderless window one level below Finder's desktop icons (`kCGDesktopIconWindowLevel - 1`). It ignores the mouse, does not become key, and joins every Space without showing up in the normal window cycle.

On macOS 27 that level is above the system wallpaper and below the icon window. If a machine reports a different order, Eden switches to a click-through window behind normal apps and labels that mode in the panel instead of pretending it is behind the icons.

## Code map

```text
Sources/EdenCore/       World model, steering, energy, genetics, saves
Sources/ProjectEden/    Menu bar, AppKit window, SpriteKit scene
Tests/                  Simulation, genetics, and persistence tests
Resources/              Info.plist and app icon
scripts/build-app.sh    Release .app
scripts/make_icon.swift Regenerates Resources/AppIcon.icns
Package.swift           What swift test and swift build use
PROJECT_EDEN.md         Product spec
```

`EdenCore` does not import SpriteKit. `EdenScene` reads a snapshot and updates nodes. User actions go into the engine as commands.

## Tests

```bash
swift test
```

The suite covers bounds, energy loss, feeding, inheritance, mutation, population and nutrient caps, pause and resume, recovery, a two-minute default run, reset, resize, round-trip saves, corrupt files, and an incompatible schema.

## Limits

- One display: the screen with the menu bar.
- Not notarized. The build script ad-hoc signs the app so it can launch locally.
- No sound.
- Sleep, wake, and switching Spaces are handled in code. They were not all exercised on hardware. What was checked is the window order against Finder and the wallpaper, quit removing that window, and a relaunch restoring the save.
