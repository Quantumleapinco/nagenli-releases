# FFmpeg 9.1, LGPL builds

These are the FFmpeg and FFprobe programs that Nagenli downloads and runs as separate programs.

They are the programs built by the FFmpeg-Builds project (BtbN), "lgpl" variant, taken unchanged out of its archives and
packed one to a zip: configured without `--enable-gpl` and without `--enable-nonfree`, and licensed under the GNU Lesser
General Public License, version 3 or later. The licence is in `LICENSE-LGPLv3.txt` and inside every zip.

FFmpeg is a trademark of Fabrice Bellard, originator of the FFmpeg project. Nagenli is not affiliated with FFmpeg.

## Programs

| Folder | System | From the archive of FFmpeg-Builds (tag `autobuild-2026-11-29-12-41`) | SHA-256 of that archive |
|---|---|---|---|
| `win64` | Windows x64 | `ffmpeg-n9.1-7-gb19b76de55-win64-lgpl-9.1.zip` | `91bfd1ef9040ec7b7b867e546168f17014f5afc58b8633150dbea3df314a8a90` |
| `linux64` | Linux x64 | `ffmpeg-n9.1-7-gb19b76de55-linux64-lgpl-9.1.tar.xz` | `5a8fe2717d6e16d73a47ec50209a277c00c1582cc361db4354a8ec930822adfb` |
| `linuxarm64` | Linux arm64 | `ffmpeg-n9.1-7-gb19b76de55-linuxarm64-lgpl-9.1.tar.xz` | `a095c77fc3404858d7b496818ae2be5063bedfa45f5c40e3a9955d497f5f1d5b` |

## Source code

- `FFmpeg-n9.1-7-gb19b76de55-source.tar.gz`: the exact FFmpeg source these programs were built from (commit
  `b19b76de5528db185d0887a931957afbb16d3194` of https://github.com/FFmpeg/FFmpeg, branch release/9.1).
- `FFmpeg-Builds-autobuild-2026-11-29-12-41-build-scripts.tar.gz`: the build scripts and patches of
  https://github.com/BtbN/FFmpeg-Builds at that tag, which name the exact version of every library built in.

With the two, the programs can be built again, and changed.

## macOS

The macOS programs are not BtbN's: there is no LGPL build for macOS there, so we build them ourselves, from the same
FFmpeg source (`FFmpeg-n9.1-7-gb19b76de55-source.tar.gz` above), with the script and workflow in `macos-build/` (they
run on GitHub's macOS runners, branch `ffmpeg-build` of this repository, run
https://github.com/Quantumleapinco/nagenli-releases/actions/runs/46636388814). FFmpeg is configured with
`--enable-version3` and without `--enable-gpl` and `--enable-nonfree`, so the programs are licensed under the GNU
Lesser General Public License, version 3 or later (`LICENSE-LGPLv3.txt`, and `LICENSE.txt` in every zip). They use
Apple's VideoToolbox and AudioToolbox, run on macOS 11 or later, link to nothing but macOS's own libraries (every
other library is built in statically), and are signed ad hoc.

| File | System | Size (bytes) | SHA-256 |
|---|---|---|---|
| `macos-arm64/ffmpeg.zip` | macOS, Apple silicon (arm64) | 13601003 | `1edff0cb2ffa04ca95b46ede9e44a88f2c993d3c6ea2e08b484fc5e83b731b8d` |
| `macos-arm64/ffprobe.zip` | macOS, Apple silicon (arm64) | 13499635 | `fb0590394c2ac728fb6503acb977dd989a9a6ee7bdf4d09604049ecbfce6136a` |
| `macos-x64/ffmpeg.zip` | macOS, Intel (x86_64) | 15487501 | `da4e528e8acafc83b8a2737fae3b5cbf5379c66feb6b5fe50dc615327e439527` |
| `macos-x64/ffprobe.zip` | macOS, Intel (x86_64) | 15378420 | `32271e142cca6c045603c22974a6f4b89aa6a92939e7188860a53e72ee9c0c87` |

### Libraries built in, and their source

Each library is built from the source tarball in `macos-sources/`, exactly as downloaded from the address in
`macos-sources/SOURCES.txt` (which gives the SHA-256 of each). Their licence texts are in `macos-licences/`.

| Library | Version | Licence |
|---|---|---|
| zimg | 3.0.5 | WTFPL |
| libvpx | 1.15.0 | BSD-3-Clause (with Google's patent grant, `PATENTS`) |
| Opus | 1.5.2 | BSD-3-Clause |
| dav1d | 1.5.1 | BSD-2-Clause |
| LAME | 3.100 | LGPL-2.0-or-later |
| Chromaprint | 1.5.1 | LGPL-2.1-or-later (built with Apple's vDSP, no FFTW) |
| OpenH264 | 2.5.0 | BSD-2-Clause |
| FreeType | 2.13.3 | FreeType License (FTL) |
| FriBidi | 1.0.16 | LGPL-2.1-or-later |
| HarfBuzz | 10.1.0 | MIT |
| libass | 0.17.3 | ISC |

Portions of this software are copyright © 2024 The FreeType Project (www.freetype.org). All rights reserved.

OpenH264 is built here from Cisco's source code. Cisco's licence for the H.264 patents (paid by Cisco through MPEG LA)
covers only the binaries that Cisco itself distributes, not a build from source like this one: these programs carry no
H.264 patent licence of any kind.
