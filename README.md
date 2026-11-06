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

Download `oxide-target.zip` from the [latest release](../../releases/latest) and drop the
folder into your resources. Requires [ox_lib](https://github.com/overextended/ox_lib) 3.37.1 or
newer, started before oxide-target.

```cfg
ensure ox_lib
ensure oxide-target
```

The manifest `provide`s both `ox_target` and `qb-target`: remove/stop the originals and all
existing `exports.ox_target:...` / `exports['qb-target']:...` calls resolve here.

> Use the release zip, not the repository's "Download ZIP" button. The compiled UI is not
> committed, so a raw copy of the repo will refuse to start until you build it — see
> [Building the UI](#building-the-ui).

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

The full option and zone API is ox_target's — anything written against `exports.ox_target`
or `exports['qb-target']` works unchanged.

### Suppressing targeting

Hide the prompt and stop it reacting to the interact key, for a minigame, a cutscene or any
other UI that owns the screen:

```lua
exports['oxide-target']:disableTargeting(true)   -- while your UI is open
exports['oxide-target']:disableTargeting(false)  -- when you are done
```

`exports['qb-target']:AllowTargeting(bool)` is the same switch inverted.

It takes effect on the frame you call it, not on the next detection pass, so it is safe to
call as your UI opens. Holds are tracked per resource: two resources can suppress targeting
at once and whichever finishes first will not switch it back on under the other. A resource
that stops while holding releases automatically, so a crash cannot leave targeting off.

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
setr oxide-target:targetOwnVehicle 0    # allow targeting the vehicle you are sitting in
setr oxide-target:duiScale 0.05         # on-screen size of the E prompt
setr oxide-target:ringSize 0.015        # on-screen size of the ambient ring
setr oxide-target:themeColor "#36ff9f"  # accent colour
setr oxide-target:debug 1               # enable debug zones/ped
```

> `targetMode` only sets the **default**. Once a player picks a mode in `/target`, their
> localStorage choice takes over until they change it again.

## Building the UI

Only needed if you cloned the repo or changed anything under `web/src`.

```bash
cd web && npm install && npm run build
```

Output lands in `web/build/` (referenced by the manifest). It is deliberately kept out of
git; pushing a `vX.Y.Z` tag builds it in CI and attaches the packaged zip to the release.
The tag must match `version` in `fxmanifest.lua` or the workflow fails.

Fonts and icons are bundled, so nothing is fetched from a CDN at runtime.
