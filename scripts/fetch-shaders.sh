#!/bin/bash
# Fetches the shader libraries into <output>/ (default build/Shaders):
#   shaders_slang/    current libretro/slang-shaders (or SLANG_SHADERS_REF)
#   rc/retro crisis/  newest release of RetroCrisis/Retro-Crisis-GDV-NTSC (or RETRO_CRISIS_TAG)
#   lola-retro/       zoran123456/lola-retro at LOLA_RETRO_REF (shaders/lola-retro, without the HDR presets)
#   extras/           presets that come with MacGlass (repo folder extras/, e.g. FakeHDR)
# Same layout as RetroArch/DeckGlass, so Retro Crisis' "../../../shaders_slang/..." paths resolve.
# Needs the GitHub CLI (gh) for the Retro Crisis release.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=${1:-$ROOT/build/Shaders}
TMP=$(mktemp -d)
rm -rf "$OUT"
mkdir -p "$OUT/rc"
OUT=$(cd "$OUT" && pwd)

# libretro slang-shaders
REF=${SLANG_SHADERS_REF:-master}
git init -q "$TMP/slang"
git -C "$TMP/slang" remote add origin https://github.com/libretro/slang-shaders.git
git -C "$TMP/slang" fetch -q --depth 1 origin "$REF"
git -C "$TMP/slang" checkout -q FETCH_HEAD
SLANG_COMMIT=$(git -C "$TMP/slang" rev-parse HEAD)
rm -rf "$TMP/slang/.git" "$TMP/slang/.github"
mv "$TMP/slang" "$OUT/shaders_slang"

# Retro Crisis GDV-NTSC (newest release)
RC_REPO=RetroCrisis/Retro-Crisis-GDV-NTSC
TAG=${RETRO_CRISIS_TAG:-$(gh release view --repo "$RC_REPO" --json tagName -q .tagName)}
mkdir -p "$TMP/rc-zip" "$TMP/rc"
gh release download "$TAG" --repo "$RC_REPO" --pattern '*.zip' --dir "$TMP/rc-zip"
for z in "$TMP"/rc-zip/*.zip; do unzip -q -o "$z" -d "$TMP/rc"; done
# the shallowest "retro crisis" folder that contains presets
RC_DIR=""
while IFS= read -r d; do
  if [ -n "$(find "$d" -name '*.slangp' -print -quit)" ]; then RC_DIR=$d; break; fi
done < <(find "$TMP/rc" -maxdepth 4 -type d -iname 'retro crisis' | awk -F/ '{print NF "\t" $0}' | sort -n | cut -f2-)
echo "Retro Crisis $TAG archive:"
find "$TMP/rc" -maxdepth 3 -type d | sed "s|$TMP/rc||" | head -n 40
if [ -z "$RC_DIR" ]; then
  echo "error: no 'retro crisis' folder in the $TAG release" >&2
  find "$TMP/rc" -maxdepth 3 | head -n 30 >&2
  exit 1
fi
mv "$RC_DIR" "$OUT/rc/retro crisis"
gh api "repos/$RC_REPO/contents/LICENSE?ref=$TAG" -H "Accept: application/vnd.github.raw" > "$OUT/rc/LICENSE" || true

# Lola Retro by Zoki (MIT). The HDR presets write HDR10 themselves; MacGlass outputs SDR, so they are left out.
LOLA_REPO=zoran123456/lola-retro
LOLA_REF=${LOLA_RETRO_REF:-f18b4190d853ca2024430f0c57d03ef74c368bb6}
git init -q "$TMP/lola"
git -C "$TMP/lola" remote add origin "https://github.com/$LOLA_REPO.git"
git -C "$TMP/lola" fetch -q --depth 1 origin "$LOLA_REF"
git -C "$TMP/lola" checkout -q FETCH_HEAD
LOLA_COMMIT=$(git -C "$TMP/lola" rev-parse HEAD)
mv "$TMP/lola/shaders/lola-retro" "$OUT/lola-retro"
rm -rf "$OUT/lola-retro/hdr"
cp "$TMP/lola/LICENSE" "$OUT/lola-retro/LICENSE"

# Extras that come with MacGlass
cp -R "$ROOT/extras" "$OUT/extras"

# CRT Vibe (slang port of Vilithos' ReShade presets), from the repo folder crt-vibe/
cp -R "$ROOT/crt-vibe" "$OUT/crt-vibe"
rm -rf "$OUT/crt-vibe/tools"

find "$OUT" \( -name '__MACOSX' -o -name '._*' -o -name '.DS_Store' \) -prune -exec rm -rf {} +
cat > "$OUT/VERSIONS.txt" <<VERS
libretro/slang-shaders $SLANG_COMMIT
$RC_REPO $TAG
$LOLA_REPO $LOLA_COMMIT
VERS
cat "$OUT/VERSIONS.txt"
echo "presets: RetroArch $(find "$OUT/shaders_slang" -name '*.slangp' | wc -l), Retro Crisis $(find "$OUT/rc" -name '*.slangp' | wc -l), Lola Retro $(find "$OUT/lola-retro" -name '*.slangp' | wc -l), CRT Vibe $(find "$OUT/crt-vibe" -name '*.slangp' | wc -l), Extras $(find "$OUT/extras" -name '*.slangp' | wc -l)"
rm -rf "$TMP"
if [ "$(find "$OUT/rc" -name '*.slangp' | wc -l)" -eq 0 ]; then
  echo "error: no Retro Crisis presets found" >&2
  exit 1
fi
