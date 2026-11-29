# PROJECT EDEN

## Product Definition, Technical Specification, and Autonomous Implementation Brief

**Document purpose:** This is the single source of truth for building
Project Eden. Treat it as the product brief, engineering specification,
design direction, and acceptance checklist.

**Target:** A working native macOS application that displays a
beautiful, continuously evolving artificial-life ecosystem as a desktop
background.

**Product principle:** Project Eden should feel like a tiny alien world
quietly living inside the Mac. It is not a website, a SaaS product, an
AI chatbot, or a conventional game. It is an ambient desktop experience
that is interesting to observe, lightweight enough to leave running, and
interactive when the user chooses to intervene.

------------------------------------------------------------------------

# 1. Mission and expected outcome

Build **Project Eden**, a native macOS desktop application that renders
a self-sustaining, visually compelling artificial ecosystem behind the
user's desktop icons and normal application windows.

The user should be able to:

-   Install and launch the app on their Mac.
-   See a living, animated ecosystem on the desktop.
-   Continue using Finder, desktop icons, menus, and normal applications
    normally.
-   Open a small menu-bar control panel to inspect and influence the
    ecosystem.
-   Pause, resume, reset, and save the world.
-   Drop resources into the environment and trigger occasional events.
-   Quit the app cleanly without losing the saved world.

The first release is successful when the user can launch the app, see
the ecosystem behind desktop icons, use the Mac normally, open the
menu-bar controls, interact with the simulation, quit, relaunch, and
find the ecosystem restored.

**Do not stop after creating a plan, mockup, prototype screenshot, or
code skeleton. Implement, build, run, test, and fix the application.**
If the environment supports running macOS applications, verify the
actual desktop behavior. If it does not, still complete the project, run
every available build/test, document what could not be verified, and
provide exact run instructions.

## 1.1 Product identity

-   **Name:** Project Eden
-   **Short name:** Eden
-   **Tagline:** A little world, always alive.
-   **Category:** Native macOS ambient simulation / live desktop
    environment
-   **Primary experience:** Observe a strange, beautiful ecosystem that
    continues to evolve without demanding attention.
-   **Secondary experience:** Occasionally act as a caretaker or creator
    by changing the environment.

## 1.2 Design defaults

Unless the user explicitly changes the direction, use these defaults:

-   **Visual style:** Bioluminescent alien world, inspired by deep-sea
    life and microscopic organisms.
-   **Palette:** Near-black navy, deep indigo, restrained cyan, teal,
    violet, and occasional warm amber.
-   **Simulation style:** Natural-looking autonomous behavior, with a
    few rare, memorable events.
-   **Interaction style:** Primarily an observer experience, with
    optional lightweight "god mode" controls in the menu bar.
-   **Camera:** Wide, calm, landscape composition designed to sit behind
    desktop icons.
-   **Complexity:** A polished, complete first version rather than an
    enormous unfinished simulation.
-   **AI:** No generative AI, LLM calls, accounts, cloud services, or
    network dependency. Organism behavior must be deterministic rules
    plus controlled randomness.

------------------------------------------------------------------------

# 2. Non-goals and scope boundaries

Do not turn this project into a large game or a general-purpose desktop
customization suite.

The first version does **not** need:

-   Online accounts, cloud sync, servers, analytics, telemetry, or user
    tracking.
-   Generative AI or remote model APIs.
-   Multiplayer or shared ecosystems.
-   A complex genome editor.
-   A large technology tree, quests, achievements, inventory, or
    economy.
-   Realistic biological chemistry or scientifically accurate cell
    simulation.
-   A full-screen game interface that takes over the desktop.
-   A web dashboard or browser-based companion.
-   A custom graphics engine.
-   A large collection of environments or species.
-   Automatic login launch unless implemented as a simple, optional
    setting.
-   Mac App Store distribution, notarization, or code signing with
    credentials that are not available.

Keep the architecture extensible, but implement only what is required
for a delightful and reliable first release.

**Important:** Do not add features merely because they are easy to
generate. Every feature must support the core desktop ecosystem
experience.

------------------------------------------------------------------------

# 3. Platform and technology decisions

## 3.1 Native macOS only

Build a native macOS application. Do not use Electron, a browser window,
a webview-based simulation, or a web application pretending to be a
wallpaper.

Preferred stack:

-   **Swift** for application and simulation code.
-   **SwiftUI** for the menu-bar interface and lightweight settings.
-   **AppKit** where needed for native window management and
    desktop-level placement.
-   **SpriteKit** for 2D rendering, sprites, particle effects,
    animation, and scene management.
-   **Core Graphics / native drawing** only for small supporting UI
    elements where appropriate.
-   **UserDefaults** for simple preferences.
-   **Codable JSON snapshot** for saving and restoring the ecosystem
    state.

Use Apple's native frameworks and APIs available in the installed macOS
SDK. Do not introduce third-party dependencies unless there is a clear,
documented reason.

## 3.2 Deployment target

First inspect the machine, installed Xcode, Swift version, and available
macOS SDK. Choose the lowest reasonable deployment target supported by
the implementation and installed tooling. Prefer a modern macOS target,
but do not choose an unnecessarily new target just to use a convenience
API.

Document the selected deployment target in the README.

## 3.3 Suggested architecture

Keep the code organized around clear responsibilities. Names can be
adjusted to fit the actual project, but preserve the separation.

``` text
ProjectEden/
├── README.md
├── PROJECT_EDEN.md
├── ProjectEden.xcodeproj/             # or an equivalent native build setup
├── Sources/
│   ├── App/
│   │   ├── ProjectEdenApp.swift
│   │   ├── AppDelegate.swift
│   │   └── AppCoordinator.swift
│   ├── Desktop/
│   │   ├── DesktopWallpaperController.swift
│   │   ├── DesktopWindowConfigurator.swift
│   │   └── DesktopScreenCoordinator.swift
│   ├── Simulation/
│   │   ├── Ecosystem.swift
│   │   ├── SimulationEngine.swift
│   │   ├── SimulationConfiguration.swift
│   │   ├── Organism.swift
│   │   ├── Species.swift
│   │   ├── FoodParticle.swift
│   │   ├── Environment.swift
│   │   ├── Genetics.swift
│   │   ├── SpatialIndex.swift
│   │   └── SimulationEvents.swift
│   ├── Rendering/
│   │   ├── EdenScene.swift
│   │   ├── OrganismNode.swift
│   │   ├── EffectsLayer.swift
│   │   └── VisualTheme.swift
│   ├── Persistence/
│   │   ├── EcosystemStore.swift
│   │   └── SaveModels.swift
│   ├── MenuBar/
│   │   ├── MenuBarController.swift
│   │   ├── EdenControlView.swift
│   │   └── OrganismInspectorView.swift
│   └── Utilities/
│       ├── MathUtilities.swift
│       └── Logger.swift
├── Resources/
│   ├── Assets.xcassets/
│   └── Sounds/                         # optional; keep sound off by default
└── Tests/
    ├── SimulationTests.swift
    ├── GeneticsTests.swift
    └── PersistenceTests.swift
```

This is a suggested structure, not a requirement to create empty files
for every item. Prefer fewer, meaningful files over excessive
fragmentation. Keep simulation logic independent from SpriteKit so it
can be tested without rendering.

------------------------------------------------------------------------

# 4. Desktop integration: the most important platform requirement

The simulation must appear as a desktop background, not as an ordinary
app window.

## 4.1 Required behavior

-   Display a borderless, non-activating or otherwise non-intrusive
    native window at the appropriate desktop background level.
-   The desktop layer must sit behind desktop icons and normal
    application windows.
-   The user must still be able to click desktop icons, select files,
    right-click the desktop, and use Finder normally.
-   The wallpaper window must not steal keyboard focus.
-   The wallpaper window must not appear as a normal app window in the
    Dock or standard window switcher.
-   It must not show a title bar, border, shadow, or visible window
    chrome.
-   It should cover the intended screen bounds without gaps.
-   It should behave correctly when the user changes Spaces, uses
    Mission Control, connects or disconnects a display, changes
    resolution, or moves between displays.
-   The app must provide a normal menu-bar presence and a reliable Quit
    command.

## 4.2 Implementation guidance

Use AppKit window management to create and configure the
desktop-rendering surface. Investigate the available `NSWindow.Level`
values, `NSWindow.CollectionBehavior`, `NSPanel` behavior, and the
actual desktop window arrangement on the target macOS version.

A likely starting point is a borderless window at the desktop level,
configured to join relevant Spaces and remain stationary, with mouse
events ignored during normal wallpaper mode. However, **do not assume a
window level automatically places the window correctly on every macOS
version**. Verify the actual ordering against Finder's desktop and
icons.

Use the least invasive supported approach. Do not modify protected
system files, inject code into Finder, disable System Integrity
Protection, or require privileged access.

If the exact desktop layering technique is unsupported or behaves
inconsistently on the target OS:

1.  Do not fake success.
2.  Try a second native AppKit approach.
3.  Keep the rendering engine and desktop-window controller separate so
    the integration can be changed.
4.  Provide a clearly labeled fallback mode that displays the ecosystem
    in a borderless, always-behind normal window or a normal app window.
5.  Document the limitation and the exact behavior verified.

## 4.3 Click-through and interaction

The default wallpaper must be click-through. The user should not
accidentally lose access to desktop icons.

For version 0.1, use the menu-bar panel as the primary interaction
surface. A future or optional **Interact with Eden** mode may
temporarily allow pointer interaction with the desktop scene.

If implementing interaction mode:

-   Make the mode explicit and visibly enabled.
-   Provide a reliable way to exit it.
-   Never trap the pointer or keyboard.
-   Do not intercept global keyboard shortcuts.
-   Return to click-through mode when the user disables it or quits.

Do not make the entire desktop window interactive by default.

## 4.4 Multi-display behavior

At minimum:

-   Detect connected displays.
-   Render on the primary display.
-   Handle display changes without crashing.
-   Resize and reposition the wallpaper surface when display geometry
    changes.

If time permits, support one ecosystem per display or a shared world
rendered across displays. Do not let multi-display complexity block the
single-display MVP. Make the primary-display behavior reliable first.

------------------------------------------------------------------------

# 5. The world: visual and atmospheric direction

## 5.1 Overall look

Eden should resemble a mysterious bioluminescent environment viewed
through a window into another world.

The background should be very dark, but not a flat black fill. Create
depth using subtle gradients, faint atmospheric haze, dim drifting
particles, and restrained light.

The organisms should be the visual stars. Avoid filling the screen with
excessive UI, labels, numbers, or HUD elements.

Visual characteristics:

-   Deep navy / midnight-blue background.
-   Soft indigo and teal environmental gradients.
-   Organisms with glowing cores and translucent outer membranes.
-   Small, subtle trails that fade naturally.
-   Occasional floating nutrient particles.
-   A few slow ambient particles in the background.
-   Soft pulses or breathing effects.
-   Rare environmental flashes or blooms, used sparingly.
-   Smooth, organic movement rather than mechanical bouncing.

The wallpaper must remain calm enough to sit behind desktop icons and
work windows. Avoid aggressive flashing, rapid camera movement,
high-contrast text, or constant explosions.

## 5.2 Composition

Design for a typical MacBook landscape display.

-   Use the entire available screen area.
-   Keep the most visually interesting activity distributed across the
    scene.
-   Avoid concentrating all bright activity in the upper-left corner,
    where desktop icons may commonly be located.
-   Do not draw a large title or logo permanently on the wallpaper.
-   Keep the scene legible at normal desktop viewing distance.
-   Use different organism sizes to create depth.
-   Make the overall motion ambient, not distracting.

The app should look good on both light and dark desktop icon
arrangements, but the ecosystem itself should use a dark environment.

## 5.3 Visual polish

The quality bar is not "a few circles moving around."

Implement a coherent visual language:

-   Organisms should have recognizable silhouettes, not just colored
    dots.
-   Their movement should feel smooth and alive.
-   Glow should be restrained and layered.
-   Trails should fade rather than disappear abruptly.
-   Birth and death should have small visual transitions.
-   Feeding should have a subtle feedback effect.
-   Rare mutations may produce a brief visual accent.
-   Resource particles should be visually distinct from organisms.

Use procedural drawing or lightweight generated textures where
appropriate. Do not spend the entire implementation period creating
complex art assets. A small number of well-designed procedural shapes is
preferable to a large collection of inconsistent sprites.

------------------------------------------------------------------------

# 6. The artificial-life simulation

The simulation is the heart of Eden. It must be real and stateful, not a
pre-rendered animation.

## 6.1 Core world model

The world contains:

-   Organisms.
-   Food / nutrient particles.
-   Environmental conditions.
-   Species definitions.
-   Simulation time.
-   Population and event statistics.

The simulation engine must not depend on SpriteKit node positions as its
source of truth. The simulation owns the state; the renderer visualizes
it.

Use a fixed simulation timestep or a bounded delta-time approach. Clamp
unusually large frame deltas after app suspension so the simulation does
not explode numerically when the Mac wakes from sleep.

## 6.2 Initial population

Start with a small, visually varied but stable population.

Recommended initial values:

-   Approximately 45--70 organisms in total.
-   Three species.
-   Approximately 100--180 nutrient particles, distributed around the
    environment.
-   A bounded maximum population, initially around 220 organisms.
-   A minimum population safety threshold to reduce the chance that the
    world becomes permanently empty.

These are starting values, not sacred constants. Tune them after running
the simulation.

## 6.3 Organism model

Every organism should have an identity and individual traits.

Minimum properties:

``` swift
struct OrganismState {
    let id: UUID
    var species: SpeciesKind
    var position: Vector2
    var velocity: Vector2
    var energy: Double
    var age: Double
    var size: Double
    var speed: Double
    var perceptionRadius: Double
    var reproductionThreshold: Double
    var colorTraits: ColorTraits
    var genome: Genome
    var state: OrganismBehaviorState
}
```

Use appropriate types for the actual implementation. Avoid storing
derived visual values when they can be calculated from simulation state.

Each organism should have:

-   Unique ID.
-   Species identity.
-   Position and velocity.
-   Energy.
-   Age.
-   Size.
-   Movement speed.
-   Perception radius.
-   Reproduction threshold.
-   Genome or heritable trait set.
-   Current behavior state.

Organism behavior states may include:

-   Wandering.
-   Seeking food.
-   Feeding.
-   Fleeing.
-   Seeking a mate.
-   Reproducing.
-   Dying.

Do not build a complicated finite-state-machine framework. A small,
clear state model is enough.

## 6.4 Species

Implement three visually and behaviorally distinct species.

### A. Gliders

-   Primary visual identity: cyan / turquoise.
-   Small to medium body size.
-   Relatively quick movement.
-   Prefer wandering and seeking nutrient particles.
-   Efficient movement with modest energy consumption.
-   Avoid nearby threats where relevant.

### B. Hunters

-   Primary visual identity: violet / purple.
-   Medium body size.
-   More deliberate movement.
-   Seek weaker or suitable nearby organisms as prey, if implementing
    predation.
-   Higher energy cost and a greater energy reward when successful.
-   Should not instantly wipe out the other species.

Predation can be simplified. If a stable predator/prey model proves too
costly to tune, make Hunters compete for nutrient-rich resources and use
avoidance/approach behavior instead. A stable, visually interesting
ecosystem is more important than complex biology.

### C. Bloomers

-   Primary visual identity: green / teal.
-   Larger, slower movement.
-   Can produce a small amount of nutrient material or create a local
    resource effect over time.
-   Prefer calmer movement and wider spacing.
-   Help keep the ecosystem from collapsing.

Species should be distinct in silhouette, movement, and behavior---not
only color. Ensure that color is not the only way to identify them.

## 6.5 Energy and survival

Energy is the primary survival mechanic.

-   Organisms consume energy while moving and living.
-   Feeding restores energy.
-   Reproduction costs energy.
-   High activity should cost more than resting.
-   Energy should be clamped to a sensible range.
-   Organisms with depleted energy eventually die.
-   Old organisms should have a gradually increasing chance of death or
    reduced reproduction.

Avoid instant death from a single missed food particle. Tune the system
so organisms can survive long enough to be observed.

## 6.6 Movement

Movement should be organic and smooth.

Use simple steering forces rather than teleporting organisms between
positions.

Potential steering behaviors:

-   Wander: slow, smoothly changing direction.
-   Seek: steer toward a nearby nutrient particle.
-   Avoid: steer away from nearby threats or overcrowded regions.
-   Separate: maintain comfortable spacing from nearby organisms.
-   Boundary: gently steer away from the edge of the world.
-   Drift: a subtle environmental current shared by nearby organisms.

Combine these behaviors with weighted forces. Clamp maximum speed and
acceleration.

Avoid jitter. Use interpolation or smoothed direction changes. A small
amount of deterministic noise or smoothly varying random influence is
preferable to changing direction randomly every frame.

## 6.7 Food and nutrients

Nutrients should:

-   Spawn gradually.
-   Drift gently.
-   Have a limited lifetime or be consumed.
-   Be visually distinguishable from organisms.
-   Restore energy when consumed.
-   Be distributed so organisms have opportunities to find them.

The user must be able to trigger **Drop food** from the menu bar. This
should add a small cluster of nutrients to the world, not flood the
entire scene.

Add a reasonable maximum nutrient count to prevent unbounded growth.

## 6.8 Reproduction

Reproduction should create a new organism with inherited traits.

Suggested rules:

-   An organism must exceed its reproduction threshold.
-   Reproduction consumes a meaningful portion of its energy.
-   A short cooldown prevents repeated reproduction every simulation
    tick.
-   The child appears near the parent with a small position offset.
-   The child inherits most traits from the parent.
-   A small mutation chance changes one or more traits.
-   The child receives a unique ID and a reasonable starting energy.

Do not let reproduction cause runaway population growth. Enforce the
world population cap and tune reproduction costs.

## 6.9 Mutation and evolution

Mutation is a central part of the experience, but it should be subtle
and understandable.

Heritable traits may include:

-   Speed.
-   Size.
-   Perception radius.
-   Energy efficiency.
-   Reproduction threshold.
-   Color hue.
-   Glow intensity.
-   Preferred movement tendency.

When an organism reproduces, copy its genome and apply small random
changes with a low probability.

A mutation should not randomly rewrite every trait. Most offspring
should resemble their parent.

The user should occasionally notice gradual changes in a population over
time. Add a small **Mutation** control that triggers a limited, clearly
visible mutation event or increases mutation probability temporarily.

Do not claim scientifically accurate evolution. This is an artistic
artificial-life simulation.

## 6.10 Environment

The environment should influence the simulation without requiring a
complicated fluid or chemistry engine.

Implement a few parameters:

-   Nutrient abundance.
-   Ambient current strength.
-   Environmental energy cost / livability.
-   Optional temperature-like parameter affecting activity.

For version 0.1, expose only one or two meaningful controls if needed.
The default world should work without user tuning.

## 6.11 Population stability and graceful failure

A common failure in artificial-life simulations is extinction or runaway
population growth.

Build guardrails:

-   Maximum organism count.
-   Maximum nutrient count.
-   Minimum population recovery mechanism, if necessary.
-   Bounded energy and speed values.
-   Reproduction cooldown.
-   Safe handling of invalid or out-of-bounds values.

If the population falls below a critical threshold, introduce a subtle
recovery mechanism such as a small nutrient bloom or a few starter
organisms. Prefer an organic recovery event over silently replacing the
entire ecosystem.

The user should not see a world that is empty forever because of a minor
random sequence.

Any recovery mechanism should be rare, bounded, and visible in the event
log.

------------------------------------------------------------------------

# 7. Simulation architecture and performance

## 7.1 Separate simulation and rendering

The simulation must be testable without rendering.

Recommended flow:

1.  `SimulationEngine` owns the current ecosystem state.
2.  The engine advances state using a fixed or bounded timestep.
3.  `EdenScene` reads a snapshot of the state.
4.  SpriteKit nodes are updated to reflect the snapshot.
5.  User actions are sent to the engine as commands.

Do not create or destroy large numbers of SpriteKit nodes from arbitrary
background threads. Keep SpriteKit scene mutations on the appropriate
scene/rendering thread.

## 7.2 Avoid expensive all-pairs calculations

With a population around 50--220, a naive neighbor search may be
acceptable initially, but do not let it scale without bounds.

Use a simple spatial partition / uniform grid if neighbor calculations
become expensive. The spatial index should make it possible to find
nearby organisms and food without comparing every entity to every other
entity on every update.

Keep the implementation understandable. Do not introduce a sophisticated
spatial database.

## 7.3 Frame rate and power

Target a calm, efficient desktop animation.

-   Default target: approximately 30 FPS.
-   Allow lower rendering rates when the wallpaper is not visible or the
    app is inactive.
-   Avoid unnecessary work when the desktop is covered by full-screen
    applications.
-   Pause or substantially reduce rendering when the display sleeps or
    the machine is inactive.
-   Handle app deactivation and sleep/wake notifications.
-   Use a bounded simulation timestep.
-   Avoid excessive allocations in the hot update loop.
-   Reuse rendering nodes where practical.
-   Cap particle counts.
-   Do not log every simulation frame.

If a reliable visibility check is not available, use a conservative
approach: keep the simulation lightweight and expose a pause option.

## 7.4 Simulation time versus render time

Do not tie organism aging and movement to the assumption that every
frame arrives exactly on time.

Use elapsed time or a fixed-step accumulator. Clamp long elapsed
intervals after sleep. The simulation should never try to process
thousands of catch-up frames after the Mac wakes.

Persist the last saved state and restore it. It is acceptable for the
world to resume from its last snapshot rather than simulate every second
while the Mac is asleep.

------------------------------------------------------------------------

# 8. Rendering requirements

## 8.1 SpriteKit scene

Create a full-screen `SKScene` or equivalent SpriteKit rendering
surface.

The scene should contain separate logical layers:

1.  Background / atmospheric gradient.
2.  Distant ambient particles.
3.  Nutrient particles.
4.  Organisms.
5.  Trails and movement effects.
6.  Temporary event effects.

Use sensible z-ordering and keep the scene tree manageable.

## 8.2 Organism appearance

Each organism should have a distinct, polished procedural appearance.

A practical initial design:

-   A soft outer glow.
-   A translucent membrane or halo.
-   A brighter central body.
-   One or two small internal details or orbiting elements.
-   A subtle pulse or breathing animation.
-   A short fading trail when moving.

Different species should have different silhouettes or details.

Avoid excessive blur or huge glow radii that make the whole desktop
hazy. Keep effects restrained.

## 8.3 Trails

Trails should communicate movement and make the ecosystem feel alive.

-   Use short fading trails.
-   Limit trail length and node count.
-   Reduce trail intensity for slow-moving organisms.
-   Avoid persistent lines that clutter the scene.
-   Do not create a new unbounded node every frame.

## 8.4 Events

Implement a small number of visual events:

-   Feeding sparkle.
-   Birth pulse.
-   Death fade.
-   Mutation shimmer.
-   Nutrient bloom.

Events should be brief and subtle. Do not show a constant stream of
notifications over the wallpaper.

## 8.5 Responsive layout

The simulation's coordinate system should adapt to the screen
dimensions.

-   Resize the scene without distorting organism shapes.
-   Preserve reasonable organism density.
-   Keep entities inside the visible world bounds.
-   Handle resolution changes.
-   Use appropriate scale factors for Retina displays.
-   Avoid hard-coded assumptions about one MacBook resolution.

------------------------------------------------------------------------

# 9. Menu-bar companion

The menu-bar control panel is the primary UI. It should be compact,
attractive, and native.

## 9.1 Menu-bar presence

Add a menu-bar item with a simple Eden icon or custom symbol.

It should offer:

-   Open Eden Controls.
-   Pause / Resume.
-   Drop Food.
-   Trigger Mutation.
-   Reset World.
-   Settings.
-   Quit Eden.

Use native macOS conventions. Do not create a large dashboard unless the
user explicitly opens a detailed inspector.

## 9.2 Control panel design

The panel should feel like a small scientific observation instrument,
not a generic admin dashboard.

Visual direction:

-   Dark, understated surface.
-   Soft cyan/teal accents.
-   Clear typography.
-   Small, purposeful icons.
-   A compact population summary.
-   No unnecessary charts in the first version.

Display:

-   Current ecosystem status: Alive / Paused.
-   Total organism count.
-   Counts by species.
-   Total world age or elapsed simulation time.
-   Current simulation speed, if supported.

Controls:

-   Pause / Resume.
-   Drop Food.
-   Trigger Mutation.
-   Reset World, with confirmation.
-   Simulation speed: 0.5×, 1×, 2×.
-   Optional reduced-motion / low-power mode.

All controls must actually work. Do not create decorative buttons that
do nothing.

## 9.3 Organism inspector

If practical without compromising click-through desktop behavior, add a
way to inspect a selected organism from the menu-bar panel.

At minimum, allow the user to select an organism from a compact list of
currently living organisms and display:

-   Species.
-   Age.
-   Energy.
-   Speed.
-   Size.
-   Generation or lineage ID, if implemented.
-   A few notable inherited traits.

Do not require direct desktop clicking for the first release.

## 9.4 Settings

Keep settings minimal:

-   Launch at login: optional, only if implemented safely and correctly.
-   Show on primary display / all displays, depending on actual support.
-   Low-power mode.
-   Simulation speed.
-   Reset ecosystem.
-   Save now.

Do not build a complex preferences system.

------------------------------------------------------------------------

# 10. Persistence and lifecycle

The world should feel persistent.

## 10.1 Save data

Persist enough state to restore the ecosystem:

-   World configuration.
-   Organism states and genomes.
-   Nutrient states.
-   Simulation age.
-   Species/population information.
-   Random generator state if practical.
-   Save schema version.

Use Codable JSON or another simple local format. Store the file in the
application's appropriate Application Support directory.

Do not store the save file in the project directory or rely on the
current working directory.

## 10.2 Save strategy

-   Save periodically, not every frame.
-   Save when the user quits.
-   Save after important user actions.
-   Save before resetting the world if a backup is useful.
-   Avoid blocking the rendering thread during file writes.
-   Handle corrupted or incompatible saves gracefully.

Use a versioned save model so future versions can migrate or reset old
data safely.

## 10.3 First launch and reset

On first launch:

-   Create a new world.
-   Seed it with the initial population and nutrients.
-   Start the simulation.
-   Save an initial snapshot.

When the user chooses Reset World:

-   Ask for confirmation.
-   Create a new world.
-   Replace the current state only after the new state is valid.
-   Save the new world.

Never reset the user's ecosystem silently during a normal app update.

------------------------------------------------------------------------

# 11. Audio

Audio is optional and should not block the core release.

If implemented:

-   Sound must be off by default.
-   Provide a clear mute control.
-   Use only a few subtle effects.
-   Never play continuous loud ambience.
-   Never play sound automatically after the Mac wakes.
-   Respect the user's system volume and normal audio expectations.

A silent experience is entirely acceptable for version 0.1.

------------------------------------------------------------------------

# 12. Reliability, privacy, and macOS conventions

-   No network access is required.
-   No analytics or telemetry.
-   No user account.
-   No collection of personal data.
-   No unnecessary permissions.
-   No privileged helper process.
-   No modification of protected macOS files.
-   No disabling of system security features.
-   No global keyboard hooks.
-   No accessibility permission requirement for the basic wallpaper.
-   Handle app termination and relaunch safely.
-   Handle display changes and sleep/wake.
-   Keep logs useful and low-volume.
-   Show a clear error if persistence fails.
-   Provide a reliable Quit action.

If the app needs a permission for an optional feature, explain why and
keep the core wallpaper experience working without it.

------------------------------------------------------------------------

# 13. Testing and acceptance criteria

Do not consider the project complete just because it compiles.

## 13.1 Build acceptance

-   The project builds successfully using the available macOS toolchain.
-   The app launches.
-   The menu-bar item appears.
-   The desktop renderer initializes.
-   The simulation starts with a non-empty population.
-   No repeated crash or runaway resource usage occurs during normal
    operation.

## 13.2 Desktop acceptance

On a real macOS desktop, verify:

-   Eden appears behind desktop icons.
-   Desktop icons remain clickable.
-   Finder remains usable.
-   Normal app windows appear above Eden.
-   Eden does not steal focus.
-   No title bar or window border is visible.
-   Switching Spaces does not leave duplicate or stranded wallpaper
    windows.
-   Resolution or display changes do not crash the app.
-   Quit removes the wallpaper surface.

If any of these cannot be tested in the available environment, state
that explicitly in the final report.

## 13.3 Simulation acceptance

-   Organisms move smoothly.
-   Organisms remain within world bounds.
-   Organisms seek and consume nutrients.
-   Energy changes over time.
-   Organisms reproduce under the defined conditions.
-   Offspring inherit traits.
-   Mutations are possible but not constant.
-   Organisms can die.
-   Population is capped.
-   Nutrient count is capped.
-   The world does not immediately collapse or grow without bound under
    default settings.
-   Reset creates a new functioning world.
-   Pause actually freezes simulation progression.
-   Resume continues from the current state.

## 13.4 Persistence acceptance

-   The world is saved.
-   Relaunch restores the world.
-   Corrupted save data does not crash the app.
-   Reset is intentional and confirmed.
-   The save schema is versioned.

## 13.5 Performance acceptance

Use Instruments or available Activity Monitor observations where
practical.

Targets are guidelines, not claims to make without measurement:

-   Typical population: 45--150.
-   Hard population cap: around 220.
-   Default rendering target: around 30 FPS.
-   No unbounded memory growth.
-   No continuous high CPU usage when the desktop is covered or the app
    is inactive.
-   No noticeable impact on normal typing, browsing, or Finder use.
-   Low-power mode should materially reduce rendering/simulation work.

If performance is poor, reduce visual effects and update frequency
before introducing complex optimization architecture.

------------------------------------------------------------------------

# 14. Implementation sequence

Work in the following order. Keep the app runnable at each major
milestone.

## Milestone 1 --- Inspect and establish the native app

1.  Inspect the repository and machine toolchain.
2.  Read this specification fully.
3.  Check the installed Xcode, Swift compiler, SDK, and macOS version.
4.  Create a native macOS application project.
5.  Add a menu-bar presence and a basic app lifecycle.
6.  Build and launch a minimal working app.
7.  Record the exact build and run commands in the README.

**Exit condition:** A native macOS app launches and has a working
menu-bar item.

## Milestone 2 --- Desktop wallpaper surface

1.  Implement the AppKit desktop window controller.
2.  Create a basic SpriteKit scene with a dark background.
3.  Place the scene at the desktop background level.
4.  Make it click-through.
5.  Verify Finder icons and normal windows remain usable.
6.  Handle screen bounds and lifecycle changes.

**Exit condition:** A simple animated or static Eden scene is visible
behind desktop icons without disrupting desktop interaction.

This milestone is a critical technical risk. Validate it early, before
investing heavily in simulation features.

## Milestone 3 --- Simulation engine

1.  Implement world, organism, species, food, and environment models.
2.  Implement movement and steering.
3.  Implement energy and feeding.
4.  Implement reproduction and inheritance.
5.  Implement mutation.
6.  Implement population and resource caps.
7.  Add unit tests for core mechanics.

**Exit condition:** A simulation can run independently of SpriteKit and
produce a stable, changing ecosystem.

## Milestone 4 --- Visual rendering

1.  Render species-specific organisms.
2.  Add glow, internal details, and subtle pulsing.
3.  Add nutrient particles.
4.  Add movement trails.
5.  Add birth, feeding, death, and mutation effects.
6.  Tune visual density and color.
7.  Ensure rendering remains lightweight.

**Exit condition:** The desktop looks like a coherent, beautiful
artificial-life environment rather than a debug visualization.

## Milestone 5 --- Controls and persistence

1.  Connect the menu-bar panel to the simulation engine.
2.  Implement pause/resume.
3.  Implement Drop Food.
4.  Implement Trigger Mutation.
5.  Implement simulation speed.
6.  Implement Reset World with confirmation.
7.  Implement save/restore.
8.  Add population statistics.

**Exit condition:** The user can control and preserve the ecosystem
without opening a conventional main window.

## Milestone 6 --- Polish and verification

1.  Test desktop interaction.
2.  Test sleep/wake and display changes.
3.  Test save corruption and reset.
4.  Tune population stability.
5.  Tune CPU and memory usage.
6.  Remove debug overlays and temporary UI.
7.  Add app icon if feasible.
8.  Write a useful README.
9.  Run a clean build and tests.
10. Provide the user with exact launch instructions and known
    limitations.

**Exit condition:** A working, usable version of Project Eden
exists---not merely a source-code prototype.

------------------------------------------------------------------------

# 15. Engineering rules for the coding agent

Follow these rules throughout implementation:

1.  **Read this entire document before coding.**
2.  Inspect the existing repository before creating or replacing files.
    Preserve useful existing work.
3.  Prioritize the native desktop wallpaper proof-of-concept early.
4.  Do not ask the user to make routine technical decisions. Use the
    defaults in this document.
5.  If a genuine blocker requires a decision, choose the safest
    reasonable default and document it. Ask only if progress is
    impossible without the answer.
6.  Do not stop after writing an implementation plan.
7.  Do not leave core features as TODOs, placeholders, mock data, or
    decorative controls.
8.  Do not claim a feature works unless it has been implemented and
    tested.
9.  Keep the simulation independent of rendering.
10. Keep the code straightforward and maintainable. Avoid premature
    abstractions and unnecessary frameworks.
11. Avoid adding dependencies unless they solve a real problem.
12. Do not introduce a backend or network service.
13. Keep the UI polished but compact.
14. Keep the app lightweight and respectful of battery life.
15. Run builds and tests after meaningful changes.
16. Fix compiler errors, warnings that indicate real problems, and
    runtime issues before moving on.
17. Do not overwrite user data or an existing ecosystem save without an
    explicit reset action.
18. If an API or desktop-layer technique behaves differently on the
    installed macOS version, investigate and adapt rather than blindly
    repeating an assumed implementation.
19. When a feature cannot be verified in the current environment,
    clearly distinguish "implemented" from "verified."
20. At completion, provide a concise implementation report with files
    created, features completed, build/test results, launch
    instructions, and known limitations.

## 15.1 Definition of done

The work is done only when:

-   There is a real native macOS application project.
-   It builds successfully in the available environment.
-   The app can launch.
-   The desktop scene is implemented, with its actual layering behavior
    verified where possible.
-   The simulation is real, stateful, and not just an animation.
-   The organisms have distinct behaviors and traits.
-   The user can pause, resume, drop food, trigger mutation, and reset.
-   The world can be saved and restored.
-   The app does not block ordinary desktop use.
-   The README explains how to build and run it.
-   Any unverified behavior or platform limitation is disclosed.

------------------------------------------------------------------------

# 16. Final product quality bar

The desired reaction is:

> "Wait. Is that actually living on your desktop?"

The first glance should be visually impressive. The second glance should
reveal that the creatures are behaving differently. After watching for a
while, the user should notice feeding, reproduction, population changes,
and occasional mutations.

The experience should be:

-   **Ambient:** It never demands attention.
-   **Alive:** The world changes even when the user does nothing.
-   **Beautiful:** The visual treatment feels intentional and polished.
-   **Lightweight:** It respects the MacBook's battery and resources.
-   **Persistent:** The world feels like the same world after relaunch.
-   **Interactive:** The user can occasionally influence it.
-   **Honest:** It is a simulation, not a fake prerecorded animation.

Do not overbuild. Do not turn it into a generic game. Do not add AI for
the sake of adding AI.

Build a small, beautiful, persistent artificial world---and make it
genuinely work as a Mac desktop experience.

------------------------------------------------------------------------

# 17. Completion report format

When implementation is complete, report:

1.  **What was built:** A short summary of the actual application.
2.  **Desktop integration:** What window/layering approach was used and
    what was verified.
3.  **Simulation:** Which organism behaviors and ecosystem mechanics
    work.
4.  **Controls:** Which menu-bar actions work.
5.  **Persistence:** Where the save data lives and whether relaunch
    restoration was tested.
6.  **Build and tests:** Exact commands and their results.
7.  **How to run:** Exact steps to launch the app.
8.  **Known limitations:** Especially any desktop layering,
    multi-display, sleep/wake, or performance behavior that could not be
    verified.
9.  **Next improvements:** Only a short list of genuinely valuable
    follow-ups.

**Final instruction:** Deliver the working application, not just this
plan translated into code. Make sensible decisions, keep the scope
controlled, and spend the available time on a polished, reliable first
release.
