# oxide-target

A performant, modern **third-eye targeting** resource for FiveM by Oxide Studios.

Derived from [tgiann-target](https://github.com/TGIANN/tgiann-target) v1.3.0 (MIT), which is
itself built on top of [ox_target](https://github.com/overextended/ox_target). The public API
is **identical to ox_target**, and a **qb-target compatibility layer** is built in — it can
replace either (or both) with no changes to your other scripts.

## Features

- **Two targeting modes**, switchable live from the in-game **`/target`** settings menu:
  - **`modern`** (default) — always-on, look-based: ambient rings on nearby targets, look at
    one to focus its **"E" prompt**, hold E to interact. ALT opens the global option menu.
  - **`old`** — ox-classic eye: hold ALT to aim a centre reticle, point at a target to list
    its options inline, left-click to grab the cursor and pick one.
- Ambient rings drawn in-game; the focused prompt is a **DUI texture drawn in-game**, so its
  position updates with no per-frame NUI cost.
- Clean menu for multi-option targets and global options; hold-to-interact with a border
  progress fill; single-option targets fire directly.
- The chosen mode is saved per-player (UI localStorage) and persists across restarts.

## Installation

Requires [ox_lib](https://github.com/overextended/ox_lib), started before oxide-target.

```cfg
ensure ox_lib
ensure oxide-target
```

The manifest `provide`s both `ox_target` and `qb-target`: remove/stop the originals and all
existing `exports.ox_target:...` / `exports['qb-target']:...` calls resolve here.

## Usage

```lua
exports['oxide-target']:addBoxZone({
    coords = vec3(0, 0, 0),
    size = vec3(2, 2, 2),
    options = {
        { name = 'example', icon = 'fa-solid fa-box', label = 'Interact', onSelect = function() end }
    }
})
```

## Convars

Set them under `oxide-target:` **or** `ox_target:` (both are read):

```cfg
setr oxide-target:targetMode "modern"   # default mode: "modern" or "old" (eye)
setr oxide-target:settingsCommand "target" # command that opens the settings menu
setr oxide-target:holdDuration 600      # ms to hold E
setr oxide-target:interactKey 38        # interact control (38 = E)
setr oxide-target:maxDistance 10.0      # max marker distance (m)
setr oxide-target:focusRadius 0.1       # reticle focus radius for zones
setr oxide-target:objectProbeTolerance 1.0 # extra range when re-probing missed objects (0 disables)
setr oxide-target:duiScale 0.05         # on-screen size of the E prompt
setr oxide-target:ringSize 0.015        # on-screen size of the ambient ring
setr oxide-target:themeColor "#36ff9f"  # accent colour
setr oxide-target:debug 1               # enable debug zones/ped
```

> `targetMode` only sets the **default**. Once a player picks a mode in `/target`, their
> localStorage choice takes over until they change it again.

## Building the UI

```bash
cd web && npm install && npm run build
```

Output lands in `web/build/` (referenced by the manifest).
