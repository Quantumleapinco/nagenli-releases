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
