# Agent Instructions: Maolan

This file describes the Maolan project for AI coding agents. Read it before
making changes anywhere in this repository tree.

## Project overview

Maolan is an open-source Digital Audio Workstation (DAW) written in Rust,
focused on recording, editing, routing, automation, export, and plugin hosting.
The repository root is a multi-crate project directory, not a single Cargo
workspace. Each major component lives in its own subdirectory with its own
`Cargo.toml`, `.git` history, and (where applicable) its own `AGENTS.md`.

The main application is in `maolan/`. The audio engine is in `engine/`. Custom
CLAP plugins are in `plugins/`, with LV2 support in `lv2/`. Reusable iced widgets
are in `widgets/`. Out-of-process plugin hosting is implemented in
`plugin-host/` and `plugin-protocol/`. AI audio generation tooling lives
in `generate/`, backed by `llama/` for local LLM inference. The standalone
waveform editor is in `editor/`, VESPA vocal-ensemble separation is in `vespa/`,
and the project website is in `site/`.

## Repository layout

```
.
├── baseview/           # Low-level windowing system for plugin UIs
│                         (fork, licensed MIT OR Apache-2.0)
├── bin/                # Helper scripts (e.g., clone-all repositories)
├── doc/                # User documentation (mdBook source, separate repository)
├── editor/             # Standalone Maolan audio editor (waveform editor)
├── engine/             # maolan-engine audio engine crate
│   └── src/            # Engine, track processing, plugin wrappers, hardware backends
├── generate/           # maolan-generate / HeartMuLa generation crate
├── github/             # GitHub profile assets
├── llama/              # Llama 3 inference with Burn, vendored for maolan-generate
├── lv2/                # Pure-Rust LV2 plugin discovery, loading, and UI support
├── maolan/             # Main Maolan DAW application (Cargo workspace)
│   ├── Cargo.toml      # Workspace: members [".", "plugin-host"]
│   ├── src/bin/        # DAW binaries, including maolan-plugin-host
│   ├── src/            # Main GUI application, CLI binaries, state, workspace UI
│   ├── assets/         # Desktop files, fonts, icons, and images
│   ├── scripts/        # Linux build scripts and Windows PowerShell build script
├── mixosc/             # OSC control surface for Behringer X32/X-Air mixers
├── pitch/              # maolan-pitch: neural pitch detection (FCPE) and
│                         pitch-correction resynthesis (PC-NSF-HiFiGAN) on Burn
├── player/             # Audio player
├── plugin-protocol/    # Shared IPC protocol for out-of-process plugins
├── plugins/            # maolan-plugins CLAP plugin collection
├── site/               # Static HTML/CSS website
├── trainer/            # NAM-compatible model trainer
├── vocal/              # Rust-native RVC voice conversion library and worker support
├── vespa/              # Pure-Rust Burn VESPA/M0TET separation and manifest model
└── widgets/            # Reusable iced UI widgets for the DAW
```

## Technology stack

- **Language:** Rust, edition 2024, stable toolchain.
- **GUI framework:** iced 0.14 with the `advanced`, `image`, `lazy`, and `tokio`
  features; `iced_aw`, `iced_fonts`, and `iced_drop`.
- **Async runtime:** Tokio (full feature set in most crates).
- **Audio backends:**
  - Linux: ALSA and JACK.
  - FreeBSD: JACK and OSS.
  - macOS: CoreAudio (audio) and CoreMIDI (MIDI).
  - Windows: WASAPI and ASIO (device ids prefixed `asio:<driver name>`,
    hosted by the pure-Rust `maolan-asio` crate in `asio/`).
- **Plugin formats:** CLAP, VST3, LV2 (Unix only), AudioUnit AUv2 + AUv3 (macOS only).
  Plugins are hosted out-of-process for crash isolation. AU plugin identifiers are
  fourcc triples (`au:<type>:<subtype>:<manufacturer>`, e.g. `au:aufx:dely:appl`),
  discovered via the system `AudioComponent` registry, and hosted behind an `AuUnit`
  trait in `plugin-host/src/au/` with two backends: `au/v2.rs` (pure C
  AudioUnit) and `au/v3.rs` (`AUAudioUnit`, hand-rolled ObjC FFI). The v2/v3
  dispatch keys off `kAudioComponentFlag_IsV3AudioUnit` in the component flags.
- **Plugin UI embedding:** X11 on Unix, HWND `SetParent` on Windows.
- **AI / ML:** Burn 0.22.0 with `flex` and `wgpu` backends; `hf-hub` for
  model download; `safetensors` / `burnpack` for model artifacts.
- **Audio processing helpers:** `rubato` (resampling), `timestretch` (time/pitch),
  `fearless_simd` + `fearless_simd_macros` (portable SIMD in `engine`, runtime
  x86 dispatch, NEON on aarch64), `rustfft`, `rayon`. Import/export codecs are pure Rust
  (`oxideav-*`); no FFmpeg dependency.
- **Website:** Static HTML/CSS (`site/`).

## Build commands

There is **no root Cargo workspace**. Build commands must be run from the
relevant crate directory.

### Main DAW (`maolan/`)

```bash
cd maolan
cargo build --workspace
cargo run               # runs the default maolan GUI binary
cargo test --workspace --all-targets
```

Release build:

```bash
cd maolan
cargo build --workspace --release
```

The workspace produces the following binaries:

- `maolan` (default GUI application)
- `maolan-cli` (command-line interface)
- `maolan-calibrate` (loopback latency calibration)
- `maolan-osc` (small OSC transport helper)
- `maolan-plugin-host` (out-of-process plugin host)

### Engine (`engine/`)

```bash
cd engine
cargo build
cargo test --all-targets
```

### Plugins (`plugins/`)

```bash
cd plugins
cargo build --release
```

The crate builds a single `cdylib` (`maolan_plugins.so` / `.dll` / ``)
containing all Maolan CLAP plugins.

### Other crates

```bash
cd widgets && cargo build && cargo test --all-targets
cd plugin-protocol && cargo build && cargo test --all-targets
cd generate && cargo build && cargo test --all-targets
cd vocal && cargo build && cargo test --all-targets
cd vespa && cargo build && cargo test --all-targets
cd mixosc && cargo run
cd baseview && cargo build && cargo test --all-targets
```

### Platform prerequisites

- **Linux:** `pkg-config`, ALSA dev packages, JACK dev packages (for the JACK
  backend).
- **FreeBSD:** `pkg-config`, JACK dev package (for the JACK backend); the OSS
  backend uses the in-kernel OSS API.
- **macOS:** Xcode Command Line Tools.
- **Windows:** Visual Studio Build Tools and NSIS for release packaging.

## Code style guidelines

- All Rust code uses **edition 2024**.
- Run `cargo fmt` before finishing any change.
- Run `cargo clippy --all-targets --fix --allow-dirty` and fix remaining
  warnings manually. **Do not use `#![allow(...)]` or `#[allow(...)]` to
  silence clippy warnings.** Address the underlying issue.
- Prefer debug builds for development and testing unless release is explicitly
  requested.
- `baseview/` has its own `.rustfmt.toml` and `clippy.toml`; respect those
  when editing that crate.
- `plugins/src/lib.rs` starts with `#![deny(dead_code)]`. Keep unused code out
  of the plugins crate.

## Testing instructions

- Unit tests are embedded in source files via `#[cfg(test)]` modules. There are
  very few separate integration-test directories.
- Run tests with `cargo test --all-targets` from the relevant crate directory.
- CI workflows run:
  ```bash
  cargo fmt --check
  cargo clippy --all-targets -- -D warnings
  cargo test --all-targets
  ```
- Some tests are platform-gated (for example `plugin-host/tests/windows_clap_load.rs`
  is `#![cfg(all(test, windows))]`).
- Some plugin tests in `plugins/tests/synth_dsp.rs` exercise the synthesizer
  DSP and assert on signal properties such as finite output, pitch, and filter
  stability.

## Runtime architecture

- The DAW runs as a **main GUI process** that owns project state and the
  timeline UI.
- The audio engine is driven from the main process via an async message
  channel (`maolan_engine::message::Message`).
- **Plugins are never loaded directly into the DAW process.** Each plugin
  instance runs in a separate `maolan-plugin-host` OS process. The DAW and
  host communicate through shared memory (`mmap` / `CreateFileMappingW`) and
  cross-process events (`pipe` / named events). If a host process crashes, the
  DAW detects it, bypasses the plugin, and continues playback.
- Vocal clip conversion runs in a separate `maolan-vocal` process. The DAW sends
  clip regions and `RvcConfig` over length-prefixed JSON IPC; model downloads,
  inference, and WAV rendering stay outside the main GUI process.
- VESPA vocal-ensemble separation uses the pure-Rust Burn implementation in
  `maolan-vespa`. The DAW runs it on a blocking background thread and receives
  singer audio, F0, timbre embeddings, residual audio, and model/license
  metadata. It reuses loaded models across requests.
- Plugin scan paths can be overridden with `CLAP_PATH` and `VST3_PATH`.

## Session and storage conventions

- User preferences: `~/.config/maolan/daw/config.toml`.
- Session templates: `~/.config/maolan/daw/session_templates/<name>/`.
- Track templates: `~/.config/maolan/daw/track_templates/<name>/`.
- A session directory contains `<branch>.json`, `audio/`, `midi/`, `grooves/`,
  `peaks/`, `pitch/`, `plugins/`, `.maolan_commits/`, and
  `.maolan_autosave/snapshots/`.
- Autosave snapshots are written every 15 seconds.
- Layered audio clips use `layers` with nested clip data, singer metadata,
  layer kind, and mute/solo state. The engine mixes active layers before
  applying parent-clip fades and plugins; ordinary clips have no layers.
  Clips also have a `content_kind` (Vocal or Instrument) inherited from their
  track, and may retain VESPA model versions and donor-point recipes.

## Security considerations

- Plugin hosting is intentionally **out-of-process** to isolate untrusted
  plugin code. Do not change this to in-process loading without explicit
  discussion.
- The codebase contains substantial `unsafe` code for FFI, shared memory, SIMD,
  and platform audio APIs. Verify unsafe blocks for correctness and minimal
  scope; document invariants in comments.
- Shared-memory layouts in `plugin-protocol` use fixed offsets and atomic
  operations. Changes to these layouts affect both the DAW and plugin-host
  binaries and must be versioned or kept in sync.
- File dialogs and plugin scanning can touch user paths and third-party
  binaries. Validate paths, avoid directory traversal, and do not execute
  plugin code in the DAW process.
- The `maolan-osc` helper sends UDP packets to `127.0.0.1:9000`; the engine
  listens on `0.0.0.0:9000` when OSC is enabled in preferences.

## Per-crate agent instructions

Some subdirectories contain their own `AGENTS.md` with more specific routines:

- `maolan/AGENTS.md` — end-of-change clippy + fmt routine, debug-build policy.
- `engine/AGENTS.md` — end-of-change clippy + fmt routine, debug-build policy.
- `plugins/AGENTS.md` — currently duplicates the `maolan` routine (clippy + fmt).
- `editor/AGENTS.md` — end-of-change clippy + fmt routine, debug-build policy; uses
  shared audio decode/encode paths.
- `vocal/AGENTS.md` — end-of-change clippy + fmt routine, debug-build policy.

When working in a subdirectory, follow its local `AGENTS.md` if present, and
update this root file if you change cross-cutting conventions.

## Deployment

- **Linux CI:** `.github/workflows/rust.yml` in each crate runs formatting,
  clippy, and tests. `maolan/.github/workflows/release.yml` triggers a release
  build that packages `maolan`, `maolan-cli`, `maolan-osc`, and desktop files
  into a `.tar.gz` artifact.
- **Windows:** `maolan/scripts/build.ps1` and `plugins/build.ps1` install
  dependencies, build release binaries, and produce NSIS installers.
- **Linux packaging:** `maolan/scripts/build-ubuntu.sh`, `build-debian.sh`, and
  `build-fedora.sh` build distribution packages. The `maolan`, `editor`, and
  `plugins` release workflows also build `.deb`/`.rpm` packages via `cargo-deb`
  and `cargo-generate-rpm` (metadata in each crate's `Cargo.toml`); the plugins
  packages install the CLAP library as `/usr/lib/clap/Maolan.clap`.
- **macOS packaging:** `maolan/scripts/build-mac.sh` builds the release
  binaries, assembles a signed `Maolan.app` bundle, and produces a `.dmg`
  disk image (ad-hoc signed by default; pass `-c` for a Developer ID).
- **Website:** `site/` is a static HTML/CSS site deployed to `https://maolan.rs/`.

## Notes for agents

- The repository root has no `Cargo.toml`; do not run `cargo build` from the
  root expecting it to work.
- Many crates are published to crates.io independently (for example
  `maolan-engine`, `maolan-widgets`, `maolan-generate`). Version bumps and
  publish steps should be coordinated across crates that depend on each other.
- `maolan/Cargo.toml` uses `[patch.crates-io]` to build against the local
  `../engine` (and a path dependency on `../pitch`) for cross-crate
  development. Remove the patch section and publish `maolan-engine` before
  publishing `maolan`.
- `engine/` and `plugin-host/` both build against the local
  `plugin-protocol/` via a path dependency (AU support needs protocol
  VERSION 8, unpublished). Publish `maolan-plugin-protocol` 0.0.18+ before
  publishing either crate, and keep the DAW and `maolan-plugin-host` deployed
  together since the SHM protocol version must match.
- `pitch/` (maolan-pitch) requires a working Vulkan GPU at runtime (Burn
  wgpu backend, no CPU fallback). Neural models are downloaded at first use
  from the `maolandaw` HuggingFace org (`FCPE` MIT weights,
  `PC-NSF-HiFiGAN` AGPLv3 weights); overrides: `FCPE_BPK` and
  `PC_NSF_HIFIGAN_BPK` env vars.
- `vespa/` downloads pinned VESPA and M0TET SafeTensors from `solbon1212` on
  HuggingFace and converts them to Burn Pack locally. Both weight sets are
  CC BY-NC 4.0. Overrides: `M0TET_BPK` and `VESPA_BPK`; set
  `MAOLAN_VESPA_DEVICE=cpu` for the pure-Rust CPU backend.
- When editing one crate, check dependent crates in sibling directories for
  breakages. There is no workspace-level `cargo check --workspace` at the root;
  you must check each crate individually.
- Documentation for users is in `doc/` (a separate repository at the root level). Keep it in sync when changing
  user-visible behavior, shortcuts, or file formats.
