//! rustudio's engine: the Luau runtime, its API domains, replication, GUI
//! objects, audio and rigs. It sits on rustudio-core, -physics, -render and
//! -account. Studio and the player binary use the engine. Studio's plugin API
//! domain is registered into it at start-up (`runtime::domains::register`).
//!
//! What is not added here: anything that only the editor or the player needs,
//! and any reference to `crate::app`, `crate::plugin_host` or a player module
//! — those do not compile. Studio's own pieces arrive through hooks: the
//! plugin domain through `domains::register`, the settings store through
//! `domains::settings_host`, editable content through `editable_source`.
//! `cargo test -p rustudio-engine` builds without egui-wgpu's surface or the
//! editor.

pub mod anim_replicate;
#[cfg(not(target_arch = "wasm32"))]
pub mod audio;
#[cfg(not(target_arch = "wasm32"))]
pub mod audio_capture;
#[cfg(not(target_arch = "wasm32"))]
pub mod audio_dsp;
#[cfg(not(target_arch = "wasm32"))]
pub mod audio_scene;
pub mod avatar;
pub mod bytecode_cache;
pub mod bytecode_dump;
pub mod cmeta;
pub mod dtmeta;
pub mod env_probe;
pub mod fallback;
pub mod float_mode;
pub mod font_enum;
pub mod game_avatar;
pub mod globals_parity;
pub mod gui;
pub mod gui_modal;
pub mod input_stream;
pub mod ltypes;
pub mod lua_bridge;
#[cfg(all(test, not(target_arch = "wasm32")))]
mod luau_bench;
pub mod mouse_lock;
pub mod play_teleport;
pub mod prediction;
pub mod replicate;
mod replicate_streaming;
pub mod rig;
pub mod runtime;
pub mod script_profiler;
pub mod sharedtable;
pub mod spatial_grid;
pub mod stitch;
pub mod theme;
pub mod ti;
pub mod tool_grip;

#[cfg(target_arch = "wasm32")]
mod wasm_stubs;
#[cfg(target_arch = "wasm32")]
pub use wasm_stubs::{audio, audio_dsp, audio_scene, luau_smoke_test};

#[cfg(all(test, not(target_arch = "wasm32")))]
#[path = "selftest/attachment_runtime.rs"]
mod attachment_runtime;
#[cfg(all(test, not(target_arch = "wasm32")))]
#[path = "selftest/bridge.rs"]
mod bridge;

/// Convert an `i64` into a Luau `Value`, using `Value::Integer` when it fits
/// in `mlua::Integer` (`i64` on 64-bit / wasm32, `i32` on 32-bit native) and
/// falling back to `Value::Number` (IEEE-754 `f64`, exact up to 2^53) so large
/// 64-bit IDs never truncate on 32-bit targets.
#[inline]
pub fn lua_int(n: i64) -> mlua::Value {
    mlua::Integer::try_from(n)
        .map(mlua::Value::Integer)
        .unwrap_or(mlua::Value::Number(n as f64))
}
