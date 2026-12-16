#!/bin/bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
rev=$(git rev-parse HEAD)
tools=${DF_CACHE:-$(mktemp -d)}
out=$(mktemp -d)
kit="$out/DontFood"
mkdir -p "$kit/tools" "$kit/game/$rev" "$tools"
fetch() {
  if [ ! -f "$tools/$1" ]; then curl -fLsS "$2" -o "$tools/$1"; fi
  echo "$3  $tools/$1" | sha256sum -c -
}
fetch win.zip https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip 731980f9608d61333e5baf54a2ef17210acc7a538446c0cb9969f002aca1e953
fetch gh.zip https://github.com/cli/cli/releases/download/v2.107.0/gh_2.107.0_windows_amd64.zip c3614688f33174151507c695fecdcf6cb66455106a6c6bcd765d6b1ef71c2135
unzip -p "$tools/win.zip" Godot_v4.7.2-stable_win64.exe > "$kit/tools/Godot.exe"
unzip -p "$tools/gh.zip" bin/gh.exe > "$kit/tools/gh.exe"
unzip -p "$tools/gh.zip" LICENSE > "$kit/tools/gh-license.txt"
curl -fsSL https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/LICENSE.txt -o "$kit/tools/godot-license.txt"
curl -fsSL https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/COPYRIGHT.txt -o "$kit/tools/godot-copyright.txt"
cp launcher/font-license.txt "$kit/tools/"
cp launcher/README.md "$kit/README.txt"
echo "$rev" > "$kit/version.txt"
git archive "$rev" -- . ':!docs' ':!qa' ':!tests' ':!launcher' ':!.agents' ':!.github' ':!.gitignore' ':!*.md' | tar -x -C "$kit/game/$rev"
(
  cd launcher/app
  godot --headless --import
  godot --headless --export-release 'Windows Desktop' "$kit/DontFood.exe"
)
dest="$(dirname "$PWD")/DontFood-Win64-${rev:0:8}.zip"
(cd "$out" && zip -qr "$dest" DontFood)
unzip -tq "$dest"
sha256sum "$dest"
