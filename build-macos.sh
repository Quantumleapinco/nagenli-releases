#!/bin/bash
# Builds FFmpeg 9.1 and FFprobe for macOS, licensed LGPL version 3 or later: configured without --enable-gpl and
# without --enable-nonfree, and only with libraries whose licences allow that (see SOURCES.txt). Every library is
# built from its source tarball and linked in statically; the programs need nothing but macOS itself (11 or later).
#
# Usage: ARCH=arm64|x86_64 ./build-macos.sh   (on a Mac of that architecture, with Homebrew's autoconf, automake,
# libtool, pkg-config, cmake, meson, ninja and nasm installed: they are build tools only, nothing of them is linked in)
#
# Output in out/: ffmpeg, ffprobe, ffmpeg.zip, ffprobe.zip (each program with LICENSE.txt), SOURCES.txt, sources/.
set -euo pipefail

ARCH="${ARCH:?set ARCH to arm64 or x86_64}"
ROOT="$PWD"
SRC="$ROOT/sources"   # the source tarballs, as downloaded
WORK="$ROOT/work"     # where they are unpacked and built
PREFIX="$ROOT/prefix" # where the libraries are installed
OUT="$ROOT/out"
mkdir -p "$SRC" "$WORK" "$PREFIX/lib/pkgconfig" "$OUT"

# The FFmpeg source: the very tarball the Windows and Linux builds were made from (FFmpeg commit
# b19b76de5528db185d0887a931957afbb16d3194, branch release/9.1), as hosted next to them.
FFMPEG_VERSION="n9.1-7-gb19b76de55"
FFMPEG_URL="https://raw.githubusercontent.com/Quantumleapinco/nagenli-releases/ffmpeg-9.1-lgpl-1/FFmpeg-${FFMPEG_VERSION}-source.tar.gz"

# name | version | licence | URL
LIBS=(
  "zimg|3.0.5|WTFPL|https://github.com/sekrit-twc/zimg/archive/refs/tags/release-3.0.5.tar.gz"
  "libvpx|1.15.0|BSD-3-Clause|https://github.com/webmproject/libvpx/archive/refs/tags/v1.15.0.tar.gz"
  "opus|1.5.2|BSD-3-Clause|https://downloads.xiph.org/releases/opus/opus-1.5.2.tar.gz"
  "dav1d|1.5.1|BSD-2-Clause|https://github.com/videolan/dav1d/archive/refs/tags/1.5.1.tar.gz"
  "lame|3.100|LGPL-2.0-or-later|https://downloads.sourceforge.net/project/lame/lame/3.100/lame-3.100.tar.gz"
  "chromaprint|1.5.1|LGPL-2.1-or-later (built with Apple's vDSP, no FFTW)|https://github.com/acoustid/chromaprint/releases/download/v1.5.1/chromaprint-1.5.1.tar.gz"
  "openh264|2.5.0|BSD-2-Clause|https://github.com/cisco/openh264/archive/refs/tags/v2.5.0.tar.gz"
  "freetype|2.13.3|FreeType License (FTL)|https://downloads.sourceforge.net/project/freetype/freetype2/2.13.3/freetype-2.13.3.tar.xz"
  "fribidi|1.0.16|LGPL-2.1-or-later|https://github.com/fribidi/fribidi/releases/download/v1.0.16/fribidi-1.0.16.tar.xz"
  "harfbuzz|10.1.0|MIT|https://github.com/harfbuzz/harfbuzz/releases/download/10.1.0/harfbuzz-10.1.0.tar.xz"
  "libass|0.17.3|ISC|https://github.com/libass/libass/releases/download/0.17.3/libass-0.17.3.tar.xz"
)

export MACOSX_DEPLOYMENT_TARGET=11.0
export CC=clang CXX=clang++
export CFLAGS="-arch $ARCH -mmacosx-version-min=11.0 -O2 -I$PREFIX/include"
export CXXFLAGS="$CFLAGS"
export LDFLAGS="-arch $ARCH -mmacosx-version-min=11.0 -L$PREFIX/lib"
export PKG_CONFIG_LIBDIR="$PREFIX/lib/pkgconfig" # our own libraries only, never Homebrew's
export PKG_CONFIG_PATH=""
export CMAKE_PREFIX_PATH="$PREFIX"
JOBS="$(sysctl -n hw.ncpu)"
AUTOMAKE_DIR="$(ls -d "$(brew --prefix automake)"/share/automake-* | head -1)"

fetch() { # fetch <file> <url>
  [ -s "$SRC/$1" ] || curl -fL --retry 5 --retry-delay 5 -o "$SRC/$1" "$2"
}

unpack() { # unpack <file> -> cd into a fresh folder with its contents
  rm -rf "$WORK/$1.d" && mkdir -p "$WORK/$1.d"
  tar -xf "$SRC/$1" -C "$WORK/$1.d" --strip-components=1
  cd "$WORK/$1.d"
}

newer_config_scripts() { # old config.guess files do not know arm64 Macs
  for f in config.guess config.sub; do [ -f "$f" ] && cp "$AUTOMAKE_DIR/$f" "$f"; done; true
}

file_of() { local n="$1" v="$2" u="$3"; echo "$n-$v.${u##*.tar.}" | sed 's/\.gz$/.tar.gz/; s/\.xz$/.tar.xz/'; }

echo "== sources"
: > "$OUT/SOURCES.txt"
fetch "FFmpeg-${FFMPEG_VERSION}-source.tar.gz" "$FFMPEG_URL"
printf '%s  %s  %s  %s\n' "$(shasum -a 256 "$SRC/FFmpeg-${FFMPEG_VERSION}-source.tar.gz" | cut -d' ' -f1)" \
  "FFmpeg-${FFMPEG_VERSION}-source.tar.gz" "LGPL-3.0-or-later (as configured)" "$FFMPEG_URL" >> "$OUT/SOURCES.txt"
for l in "${LIBS[@]}"; do
  IFS='|' read -r n v lic u <<< "$l"
  f="$(file_of "$n" "$v" "$u")"
  fetch "$f" "$u"
  printf '%s  %s  %s  %s\n' "$(shasum -a 256 "$SRC/$f" | cut -d' ' -f1)" "$f" "$lic" "$u" >> "$OUT/SOURCES.txt"
done
cat "$OUT/SOURCES.txt"
src() { for l in "${LIBS[@]}"; do IFS='|' read -r n v lic u <<< "$l"; [ "$n" = "$1" ] && file_of "$n" "$v" "$u"; done; }

echo "== zimg"
unpack "$(src zimg)"
./autogen.sh
./configure --prefix="$PREFIX" --disable-shared --enable-static
make -j"$JOBS" && make install

echo "== libvpx"
unpack "$(src libvpx)"
case "$ARCH" in arm64) VPXT=arm64-darwin20-gcc ;; x86_64) VPXT=x86_64-darwin20-gcc ;; esac
./configure --prefix="$PREFIX" --target="$VPXT" --disable-shared --enable-static --enable-pic \
  --disable-examples --disable-tools --disable-docs --disable-unit-tests --enable-vp9-highbitdepth
make -j"$JOBS" && make install

echo "== opus"
unpack "$(src opus)"
./configure --prefix="$PREFIX" --disable-shared --enable-static --disable-doc --disable-extra-programs
make -j"$JOBS" && make install

echo "== dav1d"
unpack "$(src dav1d)"
meson setup build --prefix="$PREFIX" --libdir=lib --buildtype=release --default-library=static \
  -Denable_tools=false -Denable_tests=false
ninja -C build install

echo "== lame"
unpack "$(src lame)"
newer_config_scripts
./configure --prefix="$PREFIX" --disable-shared --enable-static --disable-frontend --disable-gtktest
make -j"$JOBS" && make install

echo "== chromaprint"
unpack "$(src chromaprint)"
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" -DBUILD_SHARED_LIBS=OFF \
  -DBUILD_TOOLS=OFF -DBUILD_TESTS=OFF -DFFT_LIB=vdsp -DCMAKE_OSX_ARCHITECTURES="$ARCH" \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=11.0 -DCMAKE_POLICY_VERSION_MINIMUM=3.5
cmake --build build -j"$JOBS" && cmake --install build

echo "== openh264"
unpack "$(src openh264)"
make -j"$JOBS" OS=darwin ARCH="$ARCH" PREFIX="$PREFIX" \
  CC="clang -mmacosx-version-min=11.0" CXX="clang++ -mmacosx-version-min=11.0" install-static

echo "== freetype"
unpack "$(src freetype)"
./configure --prefix="$PREFIX" --disable-shared --enable-static \
  --with-zlib=no --with-bzip2=no --with-png=no --with-harfbuzz=no --with-brotli=no
make -j"$JOBS" && make install

echo "== fribidi"
unpack "$(src fribidi)"
meson setup build --prefix="$PREFIX" --libdir=lib --buildtype=release --default-library=static \
  -Ddocs=false -Dbin=false -Dtests=false
ninja -C build install

echo "== harfbuzz"
unpack "$(src harfbuzz)"
meson setup build --prefix="$PREFIX" --libdir=lib --buildtype=release --default-library=static \
  -Dfreetype=enabled -Dglib=disabled -Dgobject=disabled -Dcairo=disabled -Dchafa=disabled -Dicu=disabled \
  -Dgraphite2=disabled -Dcoretext=disabled -Dtests=disabled -Ddocs=disabled -Dutilities=disabled \
  -Dintrospection=disabled -Dbenchmark=disabled
ninja -C build install

echo "== libass"
unpack "$(src libass)"
./configure --prefix="$PREFIX" --disable-shared --enable-static --disable-fontconfig --disable-libunibreak \
  --disable-require-system-font-provider
make -j"$JOBS" && make install

# Static links of C++ libraries need libc++ (macOS has no libstdc++).
sed -i '' 's/-lstdc++/-lc++/g' "$PREFIX"/lib/pkgconfig/*.pc

echo "== ffmpeg"
unpack "FFmpeg-${FFMPEG_VERSION}-source.tar.gz"
echo "$FFMPEG_VERSION" > VERSION # the version it says, as the Windows and Linux builds do (the tarball has no .git)
./configure --prefix="$PREFIX/ffmpeg" --arch="$ARCH" --cc=clang --cxx=clang++ \
  --pkg-config=pkg-config --pkg-config-flags=--static \
  --extra-cflags="-mmacosx-version-min=11.0 -I$PREFIX/include" \
  --extra-ldflags="-mmacosx-version-min=11.0 -L$PREFIX/lib" \
  --extra-libs="-lc++ -framework Accelerate" \
  --disable-autodetect --disable-shared --enable-static --disable-debug --disable-doc --disable-ffplay \
  --enable-version3 --enable-pthreads \
  --enable-videotoolbox --enable-audiotoolbox --enable-zlib --enable-bzlib --enable-iconv \
  --enable-libzimg --enable-libvpx --enable-libopus --enable-libdav1d --enable-libmp3lame --enable-chromaprint \
  --enable-libopenh264 --enable-libfreetype --enable-libfribidi --enable-libharfbuzz --enable-libass
make -j"$JOBS"
cp ffmpeg ffprobe "$OUT/"
cp COPYING.LGPLv3 "$OUT/LICENSE.txt"

echo "== checks"
cd "$OUT"
strip ffmpeg ffprobe
codesign --force -s - ffmpeg ffprobe
codesign --verify --verbose ffmpeg ffprobe
for p in ffmpeg ffprobe; do
  echo "-- $p links to:"; otool -L "$p"
  if otool -L "$p" | tail -n +2 | grep -vE '^\s+(/usr/lib/|/System/Library/)'; then
    echo "$p links to something that is not part of macOS"; exit 1
  fi
  otool -l "$p" | grep -A4 LC_BUILD_VERSION | grep -E 'minos 11\.0' || { echo "$p: minimum macOS is not 11.0"; exit 1; }
  lipo -archs "$p" | grep -qx "$ARCH" || { echo "$p is not $ARCH"; exit 1; }
done
./ffmpeg -hide_banner -version
./ffmpeg -hide_banner -buildconf
if ./ffmpeg -hide_banner -buildconf | grep -E 'enable-(gpl|nonfree)'; then echo "GPL or nonfree in the build"; exit 1; fi
./ffmpeg -hide_banner -L | tr '\n' ' ' | grep -q 'GNU Lesser General Public License.*version 3' || { echo "not LGPL v3+"; exit 1; }
./ffprobe -hide_banner -version | head -1
./ffmpeg -hide_banner -encoders | grep videotoolbox

zip -X -9 ffmpeg.zip ffmpeg LICENSE.txt
zip -X -9 ffprobe.zip ffprobe LICENSE.txt
ls -l ffmpeg.zip ffprobe.zip
shasum -a 256 ffmpeg.zip ffprobe.zip
