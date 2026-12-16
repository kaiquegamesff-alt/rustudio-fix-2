# Rustudio Personal Fork (`arm64-v8a` & Linux)

Personal fork of **Rustudio (v0.11.2)** focused on mobile usability (`arm64-v8a` Android) and desktop Linux (`x86_64`, tested on Linux Mint XFCE). Built for personal experimentation—feel free to browse the changes below.

## Fork Changes & Additions

| Area | Files | Summary | Status |
| :--- | :--- | :--- | :--- |
| 32/64-bit Compatibility | `crates/rustudio-engine/src/domains/services.rs` | Updated `Value::Integer(id as _)` so integer IDs compile cleanly on both `armeabi-v7a` (`i32`) and `arm64-v8a` (`i64`) | Built & tested |
| Collision Groups Event | `crates/rustudio-engine/src/domains/world_groups.rs` | Wired `PhysicsService.CollisionGroupCollidableChanged` to fire inside `CollisionGroupSetCollidable` | Built & tested |
| Device Simulator Service | `crates/rustudio-engine/src/domains/testing.rs`, `testing_studio.rs` | Implemented the 17 `StudioDeviceSimulatorService` async methods (`CreateDeviceAsync`, `GetDeviceInfoAsync`, `GetDeviceListAsync`, `SetDeviceAsync`, `Get/SetOrientation`, `Resolution`, `PixelDensity`, `ScalingMode`, `StopSimulationAsync`, etc.) and `ConfigurationChanged` | Built & tested |
| Playtest Pause / Resume | `crates/rustudio-player/src/play.rs`, `src/app.rs`, `src/studio_ribbon.rs`, `src/mobile_ui.rs` | Added `paused` state to `PlaySession`, gated `play_tick` / `play_tick_hidden`, enabled ribbon Pause/Resume, and added a `⏸` / `▶` button to the mobile HUD | Built & tested |
| Terrain Palette Editor | `plugins/TerrainPaletteEditor/init.server.luau`, `src/plugin_host/{source.rs, builtin_lazy.rs, glue.rs}` | Built-in plugin for editing `Terrain.MaterialColors` | Built & tested |
| LightGuides | `plugins/LightGuides/init.server.luau`, `src/plugin_host/{source.rs, builtin_lazy.rs, glue.rs}` | Built-in `WireframeHandleAdornment` visualizer showing range and cone guides for `PointLight`, `SpotLight`, and `SurfaceLight` on selection | Built & tested |
| Show Orientation Indicator | `crates/rustudio-render/src/adorn.rs`, `src/app.rs`, `src/explorer.rs`, `src/viewport.rs` | Explorer context-menu toggle that draws local orientation arrows (Front `-Z` in blue, Right `+X` in red, Top `+Y` in green) on `BasePart` and `Model` instances | In progress |

## Verified Upstream v0.11.2 Features

Confirmed present in this codebase:

* **Rendering**: `Soft SpotLight` (`lightgrid.rs`), `Glass` (`GlassTransparentFS` in `shader.wgsl`), `ForceField` bubble (`effects.rs` and *Enhanced ForceField* in `forcefield.rs`), and `Show Welds` (`src/viewport.rs`).
* **Modeling & UI**: `Solid Modeling` (`Union`, `Intersect`, `Negate`, `Separate`) in both Explorer and the mobile toolbar (`src/explorer.rs`, `src/mobile_ui.rs`).
* **Scripting & Terrain APIs**: `GuiObject.TouchTap`, `TextService:GetTextSize` / `GetTextBoundsAsync`, `Terrain:FillBlock`, `WriteVoxels`, `ReadVoxels`, `SetCell`, and water detection in `WorldRoot:Raycast` (`ignore_water`).

## Planned & Remaining Work

### Modest / Next Up

1. **Dedicated Service Context Menu (`src/explorer.rs`)**: separate service-specific actions (`Show Services…`, `Hide Service`, etc.) from the `Part` context menu.
2. **Close-Range Local Light Attenuation (`lightcap-real`)**: tune local `PointLight` / `SpotLight` brightness falloff near the source to better match Roblox Studio.
3. **Model `Scale` Reset Button**: add the `↶` reset button next to `Scale` in Properties.
4. **Mobile UI Polish**: improve touch ergonomics for `Command Bar` and `Output` on phone screens.

### Larger Features & `arm64-v8a` Impact

Moving the Android target from 32-bit (`armeabi-v7a`) to **64-bit (`arm64-v8a`)** removes the \~2–3 GB virtual address space ceiling and improves CPU throughput (64-bit NEON):

* **Unlocked / More Stable on `arm64-v8a`**:
  * Larger places using `StreamingEnabled`, `EditableMesh`, and `EditableImage` without 32-bit address-space OOM crashes.
  * Heavier simulations (`Server Authority` rollback/resimulation and local `Server & Clients` playtests).
  * Higher-resolution `VideoFrame` decoding (Opus audio + video) and screen-space post-processing (`UIBlur`, `Bloom`, `Glass`).
  * Heavy 3D mesh plugins (`LayeredClothingEditor`, `AvatarCompatibilityPreviewer`).
* **Architectural / Cloud Limits (Unchanged by 64-bit)**:
  * Multi-window OS dialogs on Android (must remain in-app panels/tabs).
  * Roblox cloud-only services (live `DataStore`, AI `MaterialGenerator` / `TextureGenerator`, cloud `Convert to Package`, and full Roblox-hosted `Team Create` / `DraftsWidget`).
  * Unimplemented engine subsystems (full Animation Graph state machines and separate limb IK retargeting).

## Building & Installing

### Android (`arm64-v8a`)

Built automatically via the repository's GitHub Actions `android-build` workflow.

### Linux (`x86_64`, Ubuntu / Debian / Linux Mint XFCE)

```bash
sudo apt update && sudo apt install -y pkg-config libasound2-dev libudev-dev build-essential git curl
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source "$HOME/.cargo/env"

./install.sh
```

`install.sh` builds in release mode (or uses a prebuilt `rustudio` binary from the `rustudio-linux-x86_64.tar.gz` GitHub Actions artifact if extracted in the repo folder), installs to `~/.local`, and registers the desktop launcher and icons. Run `./install.sh --uninstall` to remove the installation without deleting user data in `~/.config/rustudio` or `~/.local/share/rustudio`.