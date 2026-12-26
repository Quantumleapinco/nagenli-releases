#!/bin/bash
# Installs Nagenli on a Mac, or repairs/upgrades an existing install. Run it with:
#   curl -fsSL https://nagenli.com/install-mac.sh | bash
# It puts Nagenli in ~/Library/Nagenli, makes it start with the Mac (a LaunchAgent) and opens it.
# Nagenli updates itself from then on. Nothing here needs an administrator password.
set -euo pipefail

FEED=https://dl.nagenli.com
FEED2=https://raw.githubusercontent.com/Quantumleapinco/nagenli-releases/master  # the older home of the same files, tried when the first does not answer or what it gives does not fit
DIR="$HOME/Library/Nagenli"
LABEL=app.nagenli.server
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
URL=http://127.0.0.1:8686

case "$(uname -m)" in
  arm64) ARCH=arm64 ;;
  x86_64) ARCH=amd64 ;;
  *) echo "This Mac's processor ($(uname -m)) is not supported." >&2; exit 1 ;;
esac

# feed NAME OUT SHA256: the file from the first home that has it as expected, else from the second. 1: neither could be
# reached; 2: what came is not that file.
feed() {
  local base got=1
  for base in "$FEED" "$FEED2"; do
    curl -fsSL "$base/$1" -o "$2" || continue
    if [ "$(shasum -a 256 "$2" | cut -d' ' -f1)" = "$3" ]; then return 0; fi
    got=2
  done
  return "$got"
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# The list of files is trusted before any fingerprint in it: it must be the very manifest.json this installer was
# published with (publish.ps1 writes its fingerprint into MANIFEST_SHA; that manifest is the one signed with the release
# key, which Nagenli itself checks on every update). A Mac has no tool of its own that checks that signature (Ed25519).
MANIFEST_SHA='494b1437e9bfddf01dd83828519feb2ef4cfacd268b4606468ddf8cb8edd5d0f'
if [ "${#MANIFEST_SHA}" -ne 64 ] || case "$MANIFEST_SHA" in *[!0-9a-f]*) true ;; *) false ;; esac; then
  echo "This copy of the installer is not one from a release. Install with:  curl -fsSL https://nagenli.com/install-mac.sh | bash" >&2
  exit 1
fi

# get BASE: the list and the program from one address, checked together. They are never mixed between addresses: while a
# release is being put up, one address may hold parts of two, and the other then has a whole one. WHY says what failed.
get() {
  rm -f "$TMP/manifest.json" "$TMP/nagenli"
  if ! curl -fsSL "$1/manifest.json" -o "$TMP/manifest.json"; then
    WHY="Could not reach the releases. Check the internet connection and try again."
    return 1
  fi
  if [ "$(shasum -a 256 "$TMP/manifest.json" | cut -d' ' -f1)" != "$MANIFEST_SHA" ]; then
    WHY="This installer is from an earlier release (or the download was changed). Run the install command again:
  curl -fsSL https://nagenli.com/install-mac.sh | bash"
    return 1
  fi
  # The manifest lists each file with its sha256; take the one of our file.
  WANT="$(tr -d '\n' < "$TMP/manifest.json" \
    | grep -oE "\"nagenli-mac-$ARCH\" *: *\{[^}]*\}" \
    | grep -oE '"sha256" *: *"[0-9a-f]{64}"' \
    | grep -oE '[0-9a-f]{64}' | head -n 1 || true)"
  if [ -z "$WANT" ]; then WHY="This release has no Nagenli for this Mac yet."; return 1; fi
  if ! curl -fsSL "$1/nagenli-mac-$ARCH" -o "$TMP/nagenli"; then
    WHY="Nagenli could not be downloaded. Check the internet connection and try again."
    return 1
  fi
  if [ "$(shasum -a 256 "$TMP/nagenli" | cut -d' ' -f1)" != "$WANT" ]; then
    WHY="The download is damaged (its fingerprint does not match the release). Try again."
    return 1
  fi
}

echo "Downloading Nagenli..."
WHY=""
if ! get "$FEED"; then
  FIRST="$WHY"
  echo "Trying the second download address..."
  if ! get "$FEED2"; then
    printf '%s\n' "$FIRST" >&2
    exit 1
  fi
fi

# ffmpeg and ffprobe: use the ones already on this Mac, else fetch ours beside Nagenli: the LGPL build we host with
# its source on the releases repository (tag FFTAG, folder macos-arm64 or macos-x64), and nothing is used that does not
# match the fingerprint below. These are the very zips Nagenli pins (lgplTag and toolsPinFor in
# internal/server/tools.go); a test there (TestMacInstallerFFmpegPins) fails if the two differ. Nagenli also fetches
# that build after it starts and uses it first; this copy lets it play at once and stays as the fallback.
FFTAG=ffmpeg-9.1-lgpl-1
case "$ARCH" in
  arm64)
    FFDIR=macos-arm64
    FF_ffmpeg=1edff0cb2ffa04ca95b46ede9e44a88f2c993d3c6ea2e08b484fc5e83b731b8d
    FF_ffprobe=fb0590394c2ac728fb6503acb977dd989a9a6ee7bdf4d09604049ecbfce6136a ;;
  amd64)
    FFDIR=macos-x64
    FF_ffmpeg=da4e528e8acafc83b8a2737fae3b5cbf5379c66feb6b5fe50dc615327e439527
    FF_ffprobe=32271e142cca6c045603c22974a6f4b89aa6a92939e7188860a53e72ee9c0c87 ;;
esac
have() {
  [ -x "$DIR/$1" ] || command -v "$1" >/dev/null 2>&1 || [ -x "/opt/homebrew/bin/$1" ] || [ -x "/usr/local/bin/$1" ]
}
mkdir -p "$DIR"
for tool in ffmpeg ffprobe; do
  if have "$tool"; then continue; fi
  echo "Downloading $tool..."
  mkdir -p "$TMP/$tool.d"
  eval "WANT=\$FF_$tool"
  GOT=0
  feed "$FFTAG/$FFDIR/$tool.zip" "$TMP/$tool.zip" "$WANT" || GOT=$?
  if [ "$GOT" = 1 ]; then
    echo "Could not get $tool. Install it with:  brew install ffmpeg  and run this command again." >&2
    exit 1
  fi
  if [ "$GOT" != 0 ]; then
    echo "The download of $tool is not the build this installer expects (its fingerprint does not match). Nothing was installed. Install it with:  brew install ffmpeg  and run this command again." >&2
    exit 1
  fi
  if ! unzip -oq "$TMP/$tool.zip" -d "$TMP/$tool.d" || [ ! -f "$TMP/$tool.d/$tool" ]; then
    echo "Could not open $tool. Install it with:  brew install ffmpeg  and run this command again." >&2
    exit 1
  fi
  cp "$TMP/$tool.d/$tool" "$DIR/$tool.new"
  chmod +x "$DIR/$tool.new"
  xattr -d com.apple.quarantine "$DIR/$tool.new" 2>/dev/null || true
  mv -f "$DIR/$tool.new" "$DIR/$tool"
done

# Stop a Nagenli that is already running, then put the new program in place.
UIDN="$(id -u)"
launchctl bootout "gui/$UIDN/$LABEL" 2>/dev/null || true
# The product was called PlayMe before: a Mac that had it under that name loses its LaunchAgent,
# so two programs never start at login. (Its program and data folders are left as they are.)
OLD_LABEL=app.playme.server
launchctl bootout "gui/$UIDN/$OLD_LABEL" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$OLD_LABEL.plist"
cp "$TMP/nagenli" "$DIR/nagenli.new"
chmod +x "$DIR/nagenli.new"
xattr -d com.apple.quarantine "$DIR/nagenli.new" 2>/dev/null || true
mv -f "$DIR/nagenli.new" "$DIR/nagenli"

# Start with the Mac: quietly (no page opens at login), and again if it ever stops.
XDIR="$(printf '%s' "$DIR" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g')"
# Its stderr (a panic, which no log line carries) is kept in its data folder, beside nagenli.log.
DATA="$HOME/Library/Application Support/Nagenli"
mkdir -p "$DATA"
chmod 700 "$DATA" 2>/dev/null || true
XDATA="$(printf '%s' "$DATA" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g')"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PLISTEOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$LABEL</string>
	<key>ProgramArguments</key>
	<array>
		<string>$XDIR/nagenli</string>
		<string>-no-browser</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<dict>
		<key>SuccessfulExit</key>
		<false/>
	</dict>
	<key>StandardOutPath</key>
	<string>/dev/null</string>
	<key>StandardErrorPath</key>
	<string>$XDATA/nagenli.stderr.log</string>
</dict>
</plist>
PLISTEOF
# bootout can still be finishing: a few tries, a second apart.
for TRY in 1 2 3 4 5; do
  if launchctl bootstrap "gui/$UIDN" "$PLIST" 2>/dev/null; then break; fi
  if [ "$TRY" = 5 ]; then launchctl bootstrap "gui/$UIDN" "$PLIST"; fi
  sleep 1
done

echo "Starting Nagenli..."
for _ in $(seq 1 40); do
  if curl -s -o /dev/null "$URL"; then break; fi
  sleep 0.5
done
if ! curl -s -o /dev/null "$URL"; then
  echo "Nagenli did not start. Its log is in ~/Library/Application Support/Nagenli/nagenli.log" >&2
  exit 1
fi
open "$URL"
echo "Nagenli is running and starts with the Mac."
echo "macOS may ask to allow incoming connections and access to folders: allow them."
