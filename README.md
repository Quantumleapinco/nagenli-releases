# dovi_tool 2.3.4, Nagenli's build

dovi_tool (https://github.com/quietvoid/dovi_tool, by quietvoid, MIT licence) works with Dolby Vision metadata. Nagenli
downloads one of these programs when a television or phone that plays Dolby Vision profile 8 asks for a profile 7 film,
and runs it as a separate program to send that film as profile 8.1 (`dovi_tool -m 2 convert --discard`).

They were built from source by the workflow of the `dovi-build` branch of this repository (copied in `build/`), run
https://github.com/Quantumleapinco/nagenli-releases/actions/runs/46760565261, with Rust 1.100.1, release profile,
`--no-default-features --features internal-font`. Each zip holds the program and dovi_tool's licence (`LICENSE.txt`).

| File | System | Target | Size (bytes) | SHA-256 |
|---|---|---|---|---|
| `win64/dovi_tool.zip` | Windows x64 (also Windows on ARM, emulated) | x86_64-pc-windows-msvc, static C runtime | 1700862 | `4a0016cf44b64b002f958ca99f6a32460944f50c6613352a22400411379a638f` |
| `linux64/dovi_tool.zip` | Linux x64 | x86_64-unknown-linux-musl, static | 1999502 | `3d419d872f88082da1c9d052409e3558d832e9bef1f5ea4110e730a1f90f1c58` |
| `linuxarm64/dovi_tool.zip` | Linux arm64 | aarch64-unknown-linux-musl, static | 1943121 | `81696aecf447441e2f847e7018623623ec7026917349e7f67bbfc6170f761545` |
| `macos-arm64/dovi_tool.zip` | macOS, Apple silicon | aarch64-apple-darwin, macOS 11 and later | 1780329 | `479b431c1670df2604ec6b5c5df442567d077f49ab03d75e36e49cb1cf5ed0ba` |
| `macos-x64/dovi_tool.zip` | macOS, Intel | x86_64-apple-darwin, macOS 11 and later | 1832493 | `8c78dc79292e3a847d7cce602c71304b14dce26b2ebd015aa02093f15f5acc8c` |

## Source

- `source/dovi_tool-2.3.4.tar.gz`: the exact source, the release tarball of dovi_tool's tag 2.3.4
  (https://github.com/quietvoid/dovi_tool/archive/refs/tags/2.3.4.tar.gz), 496077 bytes, SHA-256
  `15b5cb68b3598e51ca968316443c9fb9597b6230e9d692cb4e641d54505a97ec`.
- `source/nagenli-pipe-output.patch`: the one change made to it before building (SHA-256 `e8f9339da1ccfe1a310318dc3e78eae30f5b806d6bc2b716e44f8e4daa2e29f0`): an output
  path that is a Windows named pipe (`\\.\pipe\...`) is opened as it is instead of being created and truncated, which a
  pipe does not allow. Nothing else is changed.
- The crates it is built with are those of the tarball's `Cargo.lock` (`cargo build --locked`), from crates.io.

## Licences

dovi_tool is under the MIT licence (`licences/dovi_tool-LICENSE.txt`). The 113 crates built into it are listed in
`licences/CRATES.md` with their licences, and their licence files are in `licences/crates/`. Every one is permissive
(the build stops otherwise); the licence taken where a crate offers a choice: MIT 108, Apache-2.0 4, MIT AND Unicode-3.0 1.

Not crates, and also in the programs (`licences/texts/`):

- the Rust standard library (MIT or Apache-2.0), in every program;
- musl, the C library of the static Linux programs (MIT);
- Noto Sans Regular, the font dovi_tool draws its plots with (SIL Open Font License 1.1, Copyright Google LLC). It is
  built in because the default `system-font` feature is left out: that one pulls in crates under the MPL-2.0 (dwrote,
  option-ext) and the system's font libraries.

This branch is never moved: a new build gets a new branch, `dovi_tool-<version>-<n>`.
