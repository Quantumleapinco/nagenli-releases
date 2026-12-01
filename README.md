# dovi_tool builds

The workflow in `.github/workflows/dovi-tool.yml` builds dovi_tool (https://github.com/quietvoid/dovi_tool, MIT licence)
from the source tarball of its release tag, for Windows x64, Linux x64 and arm64 (static, musl) and macOS (Apple
silicon and Intel), and gathers the licences of every crate built into it. Nagenli downloads these builds and runs
dovi_tool as a separate program.

- `dovi-build/nagenli-pipe-output.patch`: the one change made to dovi_tool's source. An output path that is a Windows
  named pipe (`\\.\pipe\...`) is opened as it is instead of being created and truncated, which a pipe does not allow.
- Built with `--no-default-features --features internal-font`, as dovi_tool's own Linux releases are: the default
  `system-font` feature pulls in crates under the MPL-2.0 and the system's font libraries.
- `dovi-build/licences.py` stops the build if any crate built in is not under a permissive licence, and copies every
  crate's licence files.
- `dovi-build/texts/`: the licence of the font built into dovi_tool (Noto Sans, SIL Open Font License 1.1) and the
  full texts of MIT and Apache-2.0.

Nothing is published from the workflow: the files of a release are kept on a branch of their own,
`dovi_tool-<version>-<n>`, which is never moved.
