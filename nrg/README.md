# NRG Engine (iOS)

NRG Engine is an iOS game-engine app built from the Godot Engine source
(MIT, see `LICENSE.txt` in the repository root), version 4.8
(upstream `4.8` branch), on the `nrg-engine-4.8-stable` branch.
Developer by NGI Studio. NRG Engine is independently built from
Godot and is not an official Godot Foundation product.

## What is changed vs upstream Godot

Nothing in the engine code. This branch is original Godot 4.8 plus
build/packaging scripts only (`codemagic.yaml` and this `nrg/`
folder): Codemagic compiles the iOS editor static library with scons
and packages it into an unsigned IPA with a wrapper `Info.plist`
(which passes `--project-manager` via the original `godot_cmdline`
key), app icon and launch storyboard. No engine, editor or platform
source file is modified.

## Build

Codemagic workflow `nrg-engine-4.8-stable` (see `codemagic.yaml`)
runs `nrg/scripts/build.sh` on a macOS instance and publishes
`dist/NRG-Engine-unsigned.ipa` (install with ESign/GBox or similar).

## v1 limits

- GDScript only (no C#/.NET on iOS).
- No dynamically loaded third-party native GDExtensions.
- Mobile (Metal) / Compatibility (GLES3) renderers; no Forward+.
- No in-app standalone export yet.
